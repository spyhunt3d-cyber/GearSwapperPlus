"""Builds addon/GearSwapperPlus/BiomeData.lua from WoW: Forever game data on wago.tools.

From Biomes Forever by tovox (MIT, see THIRD-PARTY-NOTICES.md), changed to write GearSwapper+'s file format and
biome names (cavern = cave, swamp = marsh, wasteland = waste).

Usage: python -I tools/gen_biomes.py [--build 1.60.1.71619] [--offline]

After a patch, run it with the new build number (the client's version and build, as the in-game biome check
prints them). It downloads four tables into tools/cache/<build>/ (git-ignored; --offline reuses them) and
rewrites BiomeData.lua. Look over the changes with git diff, then run the tests.

How the game works, as far as the data shows: a biome is a list of areas (AreaGroupMember). An item checks
whether the area you stand in, or an area it sits inside, is on the list. So every area gets the biomes of its
own list entries plus those of the areas above it (zone, then subzone, then at most one more level).

What BiomeData.lua holds, per map the game reports in GetInstanceInfo():
  zones    every top-level area of the map that has a biome (all of them when the map has a default, so a
           named area with no biome is never mistaken for the default), with its biome keys
  parts    areas inside a zone whose biomes differ from the zone's, with their full biome keys
  rooms    English indoor room names (WMOAreaTable) that point at one of those parts
  default  the zone to use when no zone name matches (instance maps only)
and NAMES, the English name of every area above.
"""

import argparse
import collections
import csv
import os
import re
import sys
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEFAULT_BUILD = "1.60.1.71619"
TABLES = ["AreaGroupMember", "AreaTable", "Map", "WMOAreaTable"]
URL = "https://wago.tools/db2/%s/csv?build=%s"

# Biome key and its area list (AreaGroup) ID. Every key but volcanic is confirmed by the text of an item effect
# that uses the list. Volcanic (9203) is a guess from the places on it.
# The keys are the biome ids in Biomes.lua.
BIOMES = [
    ("cave", 9324), ("city", 9326), ("desert", 9097), ("forest", 9161), ("haunted", 9202),
    ("mountain", 9165), ("snowy", 9164), ("marsh", 9162), ("waste", 9163), ("volcanic", 9203),
]
CONTINENTS = (0, 1)
# Developer labels in the room table, such as "1.60.0 - Zephras Isle - Windshaper Lodge", never show in game.
DEV_LABEL = re.compile(r"^\d+(\.\d+)+\s")


def fail(msg):
    sys.exit("gen_biomes: " + msg)


def fetch(build, offline):
    folder = os.path.join(ROOT, "tools", "cache", build)
    os.makedirs(folder, exist_ok=True)
    data = {}
    for table in TABLES:
        path = os.path.join(folder, table + ".csv")
        if not os.path.exists(path):
            if offline:
                fail("%s is not cached for build %s" % (table, build))
            request = urllib.request.Request(URL % (table, build), headers={"User-Agent": "GearSwapperPlus-datagen"})
            with urllib.request.urlopen(request, timeout=60) as response:
                body = response.read()
            header = body.split(b"\n", 1)[0].lstrip(b"\xef\xbb\xbf")
            if b"ID" not in header.split(b",") or header.startswith(b"<"):
                fail("%s for build %s did not come back as a table" % (table, build))
            with open(path, "wb") as f:
                f.write(body)
        with open(path, encoding="utf-8-sig", newline="") as f:
            data[table] = list(csv.DictReader(f))
        if not data[table]:
            fail("%s for build %s is empty" % (table, build))
    return data


def build_data(data):
    key_of = {group: key for key, group in BIOMES}
    areas = {}
    for r in data["AreaTable"]:
        areas[int(r["ID"])] = (r["AreaName_lang"], int(r["ContinentID"]), int(r["ParentAreaID"]))
    maps = {int(r["ID"]): (r["MapName_lang"], int(r["InstanceType"]), int(r["AreaTableID"])) for r in data["Map"]}

    own = collections.defaultdict(set)
    seen_groups = set()
    for r in data["AreaGroupMember"]:
        group = int(r["AreaGroupID"])
        if group in key_of:
            seen_groups.add(group)
            own[int(r["AreaID"])].add(key_of[group])
    missing = [key for key, group in BIOMES if group not in seen_groups and key != "volcanic"]
    if missing:
        fail("biome lists missing from AreaGroupMember: " + ", ".join(missing))
    unknown = sorted(a for a in own if a not in areas)
    if unknown:
        print("note: listed areas not in AreaTable (skipped): %s" % unknown)

    def chain(area):
        out = []
        while area and area in areas and area not in out:
            out.append(area)
            area = areas[area][2]
        return out

    eff = {a: set().union(*(own.get(x, set()) for x in chain(a))) for a in areas}
    root = {a: chain(a)[-1] for a in areas}
    descendants = collections.defaultdict(list)
    for a in areas:
        for up in chain(a)[1:]:
            descendants[up].append(a)
    has_biome = {a: bool(eff[a]) or any(eff[d] for d in descendants[a]) for a in areas}
    tops = collections.defaultdict(list)
    for a, (_name, continent, parent) in areas.items():
        if parent == 0:
            tops[continent].append(a)

    rooms_by_area = collections.defaultdict(set)
    for r in data["WMOAreaTable"]:
        area, name = int(r["AreaTableID"]), r["AreaName_lang"].strip()
        if area and name and not DEV_LABEL.match(name):
            rooms_by_area[area].add(name)

    out = {}
    for m in sorted(set(tops) | set(maps)):
        map_name, instance_type, map_area = maps.get(m, ("map %d" % m, 0, 0))
        map_area = root.get(map_area, 0) if map_area in areas else 0
        default = None
        if map_area and has_biome[map_area] and areas[map_area][1] != m:
            # An older area on another map stands for this whole instance (Blackrock Depths and Spire, Sunken
            # Temple, Onyxia's Lair). Newer areas of the same instance are not on any list.
            zone_ids = [map_area]
            default = map_area
        else:
            zone_ids = [a for a in tops.get(m, []) if has_biome[a]]
            if not zone_ids:
                continue
            if map_area and has_biome[map_area]:
                default = map_area
            elif instance_type != 0 and m not in CONTINENTS and len(zone_ids) == 1:
                default = zone_ids[0]
            if default is not None:
                zone_ids = list(tops.get(m, []))
                if default not in zone_ids:
                    zone_ids.append(default)
        zones = {}
        for z in sorted(zone_ids):
            parts = {d: eff[d] for d in descendants[z] if eff[d] != eff[z]}
            by_name = collections.defaultdict(set)
            for d, keys in parts.items():
                by_name[areas[d][0]].add(frozenset(keys))
            for name, sets in by_name.items():
                if len(sets) > 1:
                    fail("zone %d %s has parts named %r with different biomes" % (z, areas[z][0], name))
            part_names = {areas[d][0]: d for d in parts}
            rooms = {}
            for d in parts:
                for name in rooms_by_area.get(d, ()):
                    if name == areas[d][0]:
                        continue
                    if name in part_names and part_names[name] != d:
                        fail("room %r of %s has the name of another part" % (name, areas[d][0]))
                    if name in rooms and rooms[name] != d:
                        fail("room %r points at two parts of %s" % (name, areas[z][0]))
                    rooms[name] = d
            zones[z] = (eff[z], parts, rooms)
        out[m] = (map_name, default, zones)
    return areas, out


def lua_string(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def lua_keys(keys):
    return ", ".join(lua_string(k) for k in sorted(keys))


def lua_list(keys):
    return "{ %s }" % lua_keys(keys) if keys else "{}"


def write_lua(build, areas, maps, path):
    name = lambda a: areas[a][0]
    used = set()
    lines = [
        "-- BiomeData.lua: which biomes each area of the game is on, by area id.",
        "-- From Biomes Forever 1.0.0 by tovox (MIT, see THIRD-PARTY-NOTICES.md), made from",
        "-- WoW Forever's own game data, build %s. Each area's list already includes" % build,
        "-- the biomes of the areas around it. Biomes.lua does the lookup.",
        "-- Made by tools/gen_biomes.py: run it after a patch instead of editing this file.",
        "local _, IS = ...",
        "IS = IS or {}",
        "",
        "local D = {}",
        "IS.BiomeData = D",
        "",
        "D.BUILD = %s" % lua_string(build),
        "",
        "-- [map id] = { default = area id, zones = { [area id] = { biomes, parts, rooms } } }",
        "D.MAPS = {",
    ]
    for m, (map_name, default, zones) in sorted(maps.items()):
        head = "  [%d] = {" % m
        if default is not None:
            head += " default = %d," % default
            used.add(default)
        lines.append("%s -- %s" % (head, map_name))
        lines.append("    zones = {")
        for z, (keys, parts, rooms) in sorted(zones.items()):
            used.add(z)
            used.update(parts)
            if not parts:
                lines.append("      [%d] = %s, -- %s" % (z, lua_list(keys), name(z)))
                continue
            lines.append("      [%d] = { %s -- %s" % (z, lua_keys(keys) + "," if keys else "", name(z)))
            lines.append("        parts = {")
            for d, pkeys in sorted(parts.items()):
                lines.append("          [%d] = %s, -- %s" % (d, lua_list(pkeys), name(d)))
            lines.append("        },")
            if rooms:
                lines.append("        rooms = {")
                for room, d in sorted(rooms.items()):
                    lines.append("          [%s] = %d, -- %s" % (lua_string(room), d, name(d)))
                lines.append("        },")
            lines.append("      },")
        lines.append("    },")
        lines.append("  },")
    lines.append("}")
    lines.append("")
    lines.append("-- English names, for when the client can't name an area (it normally does, in its own language).")
    lines.append("D.NAMES = {")
    for a in sorted(used):
        lines.append("  [%d] = %s," % (a, lua_string(name(a))))
    lines.append("}")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")


def main():
    parser = argparse.ArgumentParser(description="Rebuild BiomeData.lua from wago.tools game data.")
    parser.add_argument("--build", default=DEFAULT_BUILD, help="client version and build, e.g. 1.60.1.71619")
    parser.add_argument("--offline", action="store_true", help="use only the cached tables")
    args = parser.parse_args()
    if not re.match(r"^\d+\.\d+\.\d+\.\d+$", args.build):
        fail("--build looks like 1.60.1.71619")

    areas, maps = build_data(fetch(args.build, args.offline))
    path = os.path.join(ROOT, "addon", "GearSwapperPlus", "BiomeData.lua")
    write_lua(args.build, areas, maps, path)
    zones = sum(len(z) for _n, _d, z in maps.values())
    with_biome = sum(1 for _n, _d, z in maps.values() for keys, _p, _r in z.values() if keys)
    parts = sum(len(p) for _n, _d, z in maps.values() for _k, p, _r in z.values())
    rooms = sum(len(r) for _n, _d, z in maps.values() for _k, _p, r in z.values())
    print("build %s: %d maps, %d zones (%d with a biome), %d parts, %d room names" % (
        args.build, len(maps), zones, with_biome, parts, rooms))
    print("wrote " + os.path.relpath(path, os.getcwd()))


if __name__ == "__main__":
    main()
