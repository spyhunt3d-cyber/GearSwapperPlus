# tools/release.ps1: build ItemSwapper-v<version>.zip and publish a GitHub release.
#   powershell -File tools/release.ps1 -Notes "What changed"
# The version comes from addon/ItemSwapper/ItemSwapper.toc (## Version). Bump it first.
param([Parameter(Mandatory = $true)][string]$Notes)
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root
$env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")

$version = (Select-String -Path addon\ItemSwapper\ItemSwapper.toc -Pattern '^## Version:\s*(\S+)').Matches[0].Groups[1].Value
$tag = "v$version"
if (git tag --list $tag) { throw "$tag already exists: bump ## Version in the TOC." }
if (git status --porcelain) { throw "Uncommitted changes: commit them first." }

Push-Location tools
$out = lua test.lua | Select-Object -Last 1
Pop-Location
if ($out -notmatch ', 0 failed') { throw "Tests failed: $out" }

New-Item -ItemType Directory -Force dist | Out-Null
$zip = "dist\ItemSwapper-$tag.zip"
if (Test-Path $zip) { Remove-Item $zip }
Compress-Archive -Path addon\ItemSwapper -DestinationPath $zip   # zip root: ItemSwapper\

git tag -a $tag -m "ItemSwapper $tag"
git push origin $tag
gh release create $tag $zip --title "ItemSwapper $tag" --notes $Notes
