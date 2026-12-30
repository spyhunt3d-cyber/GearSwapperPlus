-- UI/Window.lua: the editor window (/gsw).
--   Left: the normal set of each talent spec, then the rules, in priority order (top wins a slot).
--   Right: the selected rule's conditions (WHEN) and slots (WEAR).
--   Slot buttons: click = pick from items that fit, drop an item on it,
--   shift-click = what you wear there now, right-click = stop managing the slot.
local _, IS = ...
IS = IS or {}

local UI = {}
IS.UI = UI

local Rl, S, I, Cond = IS.Rules, IS.Slots, IS.Items, IS.Conditions

local W, H = 940, 560
local TITLE_H = 26
local LEFT_W = 200
local LIST_ROW = 22
local LIST_ROWS = 19
local COND_ROWS = 8
local MENU_ROWS = 18

local C = {
  bg     = { 0.06, 0.07, 0.09, 0.97 },
  panel  = { 0.10, 0.11, 0.14, 1 },
  line   = { 0.22, 0.24, 0.29, 1 },
  accent = { 0.31, 0.76, 0.97, 1 },
  text   = { 0.92, 0.92, 0.92, 1 },
  muted  = { 0.58, 0.60, 0.65, 1 },
  btn    = { 0.15, 0.16, 0.20, 1 },
  btnHi  = { 0.22, 0.25, 0.31, 1 },
  sel    = { 0.16, 0.28, 0.38, 1 },
  green  = { 0.40, 0.85, 0.45, 1 },
  red    = { 0.95, 0.40, 0.40, 1 },
  gold   = { 1.00, 0.82, 0.20, 1 },
}
UI.C = C

----------------------------------------------------------------------
-- Style helpers
----------------------------------------------------------------------
local function setColor(t, c)
  if t.SetColorTexture then t:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
  else t:SetTexture(c[1], c[2], c[3], c[4] or 1) end
end

local function fill(f, c, layer)
  local t = f:CreateTexture(nil, layer or "BACKGROUND")
  t:SetAllPoints()
  setColor(t, c)
  return t
end

local function border(f, c)
  local edges = {}
  local function edge(a, b, w, h)
    local t = f:CreateTexture(nil, "BORDER")
    setColor(t, c)
    t:SetPoint(a)
    t:SetPoint(b)
    if w then t:SetWidth(w) end
    if h then t:SetHeight(h) end
    edges[#edges + 1] = t
  end
  edge("TOPLEFT", "TOPRIGHT", nil, 1)
  edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
  edge("TOPLEFT", "BOTTOMLEFT", 1, nil)
  edge("TOPRIGHT", "BOTTOMRIGHT", 1, nil)
  return edges
end

local function recolor(edges, c)
  for _, t in ipairs(edges) do setColor(t, c) end
end

local function label(parent, size, c, justify)
  local fs = parent:CreateFontString(nil, "OVERLAY")
  fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size or 12, "")
  c = c or C.text
  fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
  fs:SetJustifyH(justify or "LEFT")
  if fs.SetWordWrap then fs:SetWordWrap(false) end
  return fs
end

local function textColor(fs, c) fs:SetTextColor(c[1], c[2], c[3], c[4] or 1) end

local function button(parent, w, h, text, onClick)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, h)
  b.bg = fill(b, C.btn)
  b.edges = border(b, C.line)
  b.text = label(b, 11, C.text, "CENTER")
  b.text:SetPoint("LEFT", 4, 0)
  b.text:SetPoint("RIGHT", -4, 0)
  b.text:SetText(text or "")
  b.color = C.text
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:SetScript("OnEnter", function(self) if self:IsEnabled() then setColor(self.bg, C.btnHi) end end)
  b:SetScript("OnLeave", function(self) setColor(self.bg, C.btn) end)
  if onClick then b:SetScript("OnClick", onClick) end
  function b:SetActive(on)
    if on then self:Enable() textColor(self.text, self.color or C.text)
    else self:Disable() textColor(self.text, C.muted) end
  end
  return b
end

local function editBox(parent, w, h, onCommit)
  local e = CreateFrame("EditBox", nil, parent)
  e:SetSize(w, h)
  e:SetAutoFocus(false)
  e:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 12, "")
  e:SetTextColor(C.text[1], C.text[2], C.text[3])
  e:SetTextInsets(6, 6, 0, 0)
  e:SetMaxLetters(60)
  e.cancel = false
  fill(e, C.panel)
  e.edges = border(e, C.line)
  e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  e:SetScript("OnEscapePressed", function(self) self.cancel = true self:ClearFocus() end)
  e:SetScript("OnEditFocusGained", function(self) recolor(self.edges, C.accent) end)
  e:SetScript("OnEditFocusLost", function(self)
    recolor(self.edges, C.line)
    if self.cancel then self.cancel = false UI.typing = nil UI:Refresh() return end
    onCommit(self:GetText())
  end)
  return e
end

----------------------------------------------------------------------
-- Dropdown menu (shared). options: { text, value, checked, box, title, disabled }
-- box: draw an empty tick box when unchecked (multi-choice lists)
----------------------------------------------------------------------
local menu

local function drawMenu()
  local opts = menu.options
  local n = math.min(#opts, MENU_ROWS)
  menu:SetHeight(n * 20 + 8 + (#opts > MENU_ROWS and 16 or 0))
  for i = 1, MENU_ROWS do
    local r = menu.rows[i]
    local o = opts[i + menu.offset]
    if i <= n and o then
      r:Show()
      r.text:SetText(o.text or "")
      textColor(r.text, o.title and C.gold or (o.disabled and C.muted) or C.text)
      r.check:SetShown(o.checked and true or false)
      r.box:SetShown(o.box and not o.title and true or false)
      r.text:SetPoint("LEFT", o.title and 8 or 22, 0)
      if o.title or o.disabled then r:Disable() else r:Enable() end
      r.opt = o
    else
      r:Hide()
    end
  end
  if #opts > MENU_ROWS then
    menu.more:Show()
    menu.more:SetText(string.format("%d-%d of %d, scroll for more", menu.offset + 1, menu.offset + n, #opts))
  else
    menu.more:Hide()
  end
end

local function buildMenu()
  local f = CreateFrame("Frame", "GearSwapperPlusMenu", UIParent)
  f:SetFrameStrata("FULLSCREEN_DIALOG")
  f:SetWidth(340)
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  fill(f, C.bg)
  border(f, C.accent)
  f.rows = {}
  for i = 1, MENU_ROWS do
    local r = CreateFrame("Button", nil, f)
    r:SetHeight(20)
    r:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 20)
    r:SetPoint("TOPRIGHT", -4, -4 - (i - 1) * 20)
    r.hl = fill(r, C.btnHi)
    r.hl:Hide()
    r.check = r:CreateTexture(nil, "OVERLAY")
    r.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    r.check:SetSize(16, 16)
    r.check:SetPoint("LEFT", 3, 0)
    r.box = r:CreateTexture(nil, "ARTWORK")
    r.box:SetSize(12, 12)
    r.box:SetPoint("LEFT", 5, 0)
    setColor(r.box, C.line)
    r.text = label(r, 11, C.text)
    r.text:SetPoint("LEFT", 22, 0)
    r.text:SetPoint("RIGHT", -4, 0)
    r:SetScript("OnEnter", function(self)
      if self:IsEnabled() then self.hl:Show() end
      -- item rows: the item's own tooltip beside the menu, to compare
      local o = self.opt
      if o and o.link then
        GameTooltip:SetOwner(menu, "ANCHOR_NONE")
        GameTooltip:SetPoint("TOPLEFT", menu, "TOPRIGHT", 4, 0)
        GameTooltip:SetHyperlink(o.link)
        GameTooltip:Show()
      end
    end)
    r:SetScript("OnLeave", function(self) self.hl:Hide() GameTooltip:Hide() end)
    r:SetScript("OnClick", function(self)
      local pick, o, offset = menu.onPick, self.opt, menu.offset
      UI.closeMenu()
      if pick and o then pick(o.value, o, offset) end
    end)
    f.rows[i] = r
  end
  f.more = label(f, 10, C.muted, "CENTER")
  f.more:SetPoint("BOTTOM", 0, 6)
  f:EnableMouseWheel(true)
  f:SetScript("OnMouseWheel", function(self, d)
    local max = math.max(0, #self.options - MENU_ROWS)
    self.offset = math.min(max, math.max(0, self.offset - d * 3))
    drawMenu()
  end)
  local cat = CreateFrame("Button", nil, UIParent)
  cat:SetAllPoints(UIParent)
  cat:SetFrameStrata("FULLSCREEN")
  cat:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  cat:SetScript("OnClick", function() UI.closeMenu() end)
  cat:Hide()
  f.catcher = cat
  f:SetScript("OnHide", function(self)
    self.catcher:Hide()
    -- onClose runs only if the menu stays shut (a tick reopens it at once)
    local cb = self.onClose
    self.onClose = nil
    if cb then C_Timer.After(0, function() if not self:IsShown() then cb() end end) end
  end)
  f:Hide()
  if UISpecialFrames then table.insert(UISpecialFrames, "GearSwapperPlusMenu") end
  return f
end

-- offset: scroll position to open at (a menu reopened after a tick keeps its place)
-- onClose: called once the menu is closed for good
function UI.openMenu(anchor, options, onPick, offset, onClose)
  menu = menu or buildMenu()
  menu.onClose = nil
  if menu:IsShown() then menu:Hide() end
  menu.options, menu.onPick, menu.onClose = options, onPick, onClose
  menu.offset = math.max(0, math.min(tonumber(offset) or 0, #options - MENU_ROWS))
  menu:ClearAllPoints()
  menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
  drawMenu()
  menu.catcher:Show()
  menu:Show()
end

function UI.closeMenu()
  if menu then menu:Hide() end
end

----------------------------------------------------------------------
-- Selection
----------------------------------------------------------------------
-- UI.sel is a rule id, "base:<spec>" for a spec's set, or "outfit:<id>".
UI.sel = nil

local function isSet(x) return type(x) == "string" and x:find("^base:") ~= nil end
local function isOutfit(x) return Rl.outfitId(x) ~= nil end
local function outfitOf(key) return (Rl.getOutfit(Rl.outfitId(key))) end

local function activeSetKey() return "base:" .. IS.Specs.active() end

local function selRule()
  if UI.sel == nil or type(UI.sel) == "string" then return nil end
  return (Rl.get(UI.sel))
end

local function target()
  if type(UI.sel) == "string" then return UI.sel end
  return selRule()
end

local function setOf(key) return IS:Set(Rl.setGroup(key)) end

-- Name of any list entry (set key, outfit key or rule).
local function nameOf(e)
  if isSet(e) then return setOf(e).name end
  if isOutfit(e) then local o = outfitOf(e) return o and o.name or "?" end
  return e.name
end

local function isActive(rule)
  for _, r in ipairs(IS.Engine.active or {}) do
    if r == rule then return true end
  end
  return false
end

----------------------------------------------------------------------
-- Left: rule list
----------------------------------------------------------------------
-- Three sections: each talent spec's set, the outfits, then the rules. Header and note rows
-- are tables with .header / .note and can't be selected.
local function isLabelRow(e) return type(e) == "table" and (e.header or e.note) ~= nil end

local function listEntries()
  local out = { { header = "TALENT SETS" } }
  for g = 1, IS.Specs.count() do out[#out + 1] = "base:" .. g end
  out[#out + 1] = { header = "OUTFITS", gap = true }
  for _, o in ipairs(Rl.outfits()) do out[#out + 1] = "outfit:" .. o.id end
  if #Rl.outfits() == 0 then out[#out + 1] = { note = "No outfits yet." } end
  out[#out + 1] = { header = "RULES", gap = true }
  for _, r in ipairs(IS.char.rules) do out[#out + 1] = r end
  if #IS.char.rules == 0 then out[#out + 1] = { note = "No rules yet." } end
  return out
end

local function countSlots(slots)
  local n = 0
  for _ in pairs(slots or {}) do n = n + 1 end
  return n
end

local function drawList()
  local f = UI.frame
  local entries = listEntries()
  local max = math.max(0, #entries - LIST_ROWS)
  if f.listOffset > max then f.listOffset = max end
  for i = 1, LIST_ROWS do
    local row = f.listRows[i]
    local e = entries[i + f.listOffset]
    if e and isLabelRow(e) then
      row:Show()
      row.entry = e
      row.name:SetText(e.header or e.note)
      textColor(row.name, e.header and C.accent or C.muted)
      row.name:SetPoint("LEFT", e.header and 4 or 20, e.gap and -4 or 0)
      row.count:SetText("")
      setColor(row.dot, C.bg)
      setColor(row.bg, C.bg)
      row.icon:Hide()
    elseif e then
      row:Show()
      row.entry = e
      row.name:SetPoint("LEFT", 36, 0)
      local icon = Rl.iconOf(e)
      row.icon:SetTexture(icon or "Interface\\PaperDoll\\UI-Backpack-EmptySlot")
      row.icon:SetAlpha(icon and 1 or 0.35)
      row.icon:Show()
      local selected
      if isOutfit(e) then
        local o = outfitOf(e)
        local worn = o and IS.char.wearing == o.id
        row.name:SetText(o and o.name or "?")
        textColor(row.name, worn and C.gold or C.text)
        row.count:SetText(countSlots(o and o.slots))
        setColor(row.dot, worn and C.gold or C.line)
        selected = UI.sel == e
      elseif isSet(e) then
        local set, worn = setOf(e), e == activeSetKey()
        row.name:SetText(set.name)
        textColor(row.name, worn and C.gold or C.muted)
        row.count:SetText(countSlots(set.slots))
        setColor(row.dot, worn and C.gold or C.line)
        selected = UI.sel == e
      else
        row.name:SetText(e.name)
        textColor(row.name, e.enabled == false and C.muted or C.text)
        row.count:SetText(countSlots(e.slots))
        if e.enabled == false then setColor(row.dot, C.line)
        elseif isActive(e) then setColor(row.dot, C.green)
        else setColor(row.dot, C.muted) end
        selected = UI.sel == e.id
      end
      setColor(row.bg, selected and C.sel or C.panel)
    else
      row:Hide()
    end
  end
  local rule = selRule()
  local idx
  if rule then _, idx = Rl.get(rule.id) end
  f.delBtn:SetActive(rule ~= nil or isOutfit(UI.sel))
  f.upBtn:SetActive(idx ~= nil and idx > 1)
  f.downBtn:SetActive(idx ~= nil and idx < #IS.char.rules)
end

function UI.startRename(row)
  local rb = UI.frame.renameBox
  rb.rule = row.entry
  rb:ClearAllPoints()
  rb:SetPoint("LEFT", row, "LEFT", 32, 0)
  rb:SetText(nameOf(row.entry))
  rb:Show()
  rb:SetFocus()
  rb:HighlightText()
end

-- Drag a rule to a new place. A gap g (0..number of rules) is the spot just
-- above rule g+1; u is the cursor's place in list rows from the top of the list.
local function rulesStart()
  for i, e in ipairs(listEntries()) do
    if type(e) == "table" and e.header == "RULES" then return i + 1 end
  end
end

function UI.dropGap(u)
  local rs, n = rulesStart(), #IS.char.rules
  if not rs then return 0 end
  local g = math.floor(u - (rs - 1) + 0.5)
  return math.max(0, math.min(n, g))
end

function UI.dragStart(rule)
  local f = UI.frame
  UI.drag = { rule = rule }
  f.dragLabel:SetText(rule.name)
  f.dragLabel:Show()
end

function UI.dragTo(g)
  local f, d = UI.frame, UI.drag
  if not d then return end
  d.gap = g
  local rs = rulesStart()
  local y = rs and ((rs - 1 + g) - f.listOffset) * LIST_ROW
  f.dropLine:ClearAllPoints()
  if y and y >= 0 and y <= LIST_ROWS * LIST_ROW then
    f.dropLine:SetPoint("TOPLEFT", f.listPanel, "TOPLEFT", 0, -y + 1)
    f.dropLine:SetPoint("TOPRIGHT", f.listPanel, "TOPRIGHT", 0, -y + 1)
    f.dropLine:Show()
  else
    f.dropLine:Hide()
  end
end

function UI.dragStop()
  local f, d = UI.frame, UI.drag
  UI.drag = nil
  if f then f.dropLine:Hide() f.dragLabel:Hide() end
  if not d or not d.gap then return end
  local _, from = Rl.get(d.rule.id)
  if not from then return end
  local to = d.gap >= from and d.gap or d.gap + 1
  UI.sel = d.rule.id
  if not Rl.moveTo(d.rule.id, to) then UI:Refresh() end
end

local function buildList(f)
  local panel = CreateFrame("Frame", nil, f)
  panel:SetPoint("TOPLEFT", 10, -TITLE_H - 10)
  panel:SetSize(LEFT_W, LIST_ROWS * LIST_ROW + 2)
  f.listPanel = panel
  f.listOffset = 0
  f.listRows = {}
  for i = 1, LIST_ROWS do
    local row = CreateFrame("Button", nil, panel)
    row:SetHeight(LIST_ROW - 1)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * LIST_ROW)
    row:SetPoint("TOPRIGHT", 0, -(i - 1) * LIST_ROW)
    row.bg = fill(row, C.panel)
    row.dot = row:CreateTexture(nil, "ARTWORK")
    row.dot:SetSize(6, 6)
    row.dot:SetPoint("LEFT", 8, 0)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(14, 14)
    row.icon:SetPoint("LEFT", 17, 0)
    row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    row.name = label(row, 12, C.text)
    row.name:SetPoint("LEFT", 36, 0)
    row.name:SetPoint("RIGHT", -28, 0)
    row.count = label(row, 10, C.muted, "RIGHT")
    row.count:SetPoint("RIGHT", -8, 0)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", function(self, mouse)
      if isLabelRow(self.entry) then return end
      UI.sel = type(self.entry) == "string" and self.entry or self.entry.id
      UI:Refresh()
      if mouse == "RightButton" and isOutfit(self.entry) then
        local o = outfitOf(self.entry)
        if not o then return end
        local wearing = IS.char.wearing == o.id
        UI.openMenu(self, {
          { title = true, text = o.name },
          { value = "wear", text = wearing and "Take Off" or "Wear Now" },
          { value = "rename", text = "Rename" },
          { value = "icon", text = "Choose Icon" },
          { value = "capture", text = "Save Current Gear" },
          { value = "delete", text = "|cfff26666Delete|r" },
        }, function(v)
          if v == "wear" then Rl.wear(not wearing and o.id or nil)
          elseif v == "rename" then UI.startRename(self)
          elseif v == "icon" then UI.iconMenu(self, self.entry)
          elseif v == "capture" then Rl.captureWorn(self.entry)
          elseif v == "delete" then
            Rl.deleteOutfit(o.id)
            UI.sel = activeSetKey()
            UI:Refresh()
          end
        end)
      elseif mouse == "RightButton" and isSet(self.entry) then
        local key = self.entry
        local g = Rl.setGroup(key)
        local opts = {
          { title = true, text = setOf(key).name },
          { value = "rename", text = "Rename" },
          { value = "icon", text = "Choose Icon" },
          { value = "capture", text = "Save Current Gear" },
        }
        local specName = IS.Specs.name(g)
        if setOf(key).custom and specName then
          opts[#opts + 1] = { value = "specname", text = "Use Spec Name (" .. specName .. ")" }
        end
        UI.openMenu(self, opts, function(v)
          if v == "rename" then UI.startRename(self)
          elseif v == "icon" then UI.iconMenu(self, key)
          elseif v == "capture" then IS.Engine.captureBase(g)
          elseif v == "specname" then Rl.resetSetName(g) end
        end)
      elseif mouse == "RightButton" then
        local r = self.entry
        UI.openMenu(self, {
          { title = true, text = r.name },
          { value = "rename", text = "Rename" },
          { value = "icon", text = "Choose Icon" },
          { value = "toggle", text = r.enabled == false and "Enable" or "Disable" },
        }, function(v)
          if v == "rename" then UI.startRename(self)
          elseif v == "icon" then UI.iconMenu(self, r)
          elseif v == "toggle" then Rl.setEnabled(r, r.enabled == false) end
        end)
      end
    end)
    row:SetScript("OnDoubleClick", function(self)
      if not isLabelRow(self.entry) then UI.startRename(self) end
    end)
    -- drag a rule up or down the list to change its order
    row:RegisterForDrag("LeftButton")
    row:SetScript("OnDragStart", function(self)
      local r = self.entry
      if type(r) ~= "table" or isLabelRow(r) or not Rl.get(r.id) then return end
      GameTooltip:Hide()
      UI.dragStart(r)
    end)
    row:SetScript("OnDragStop", function() UI.dragStop() end)
    row:SetScript("OnEnter", function(self)
      if isLabelRow(self.entry) then return end
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      if isOutfit(self.entry) then
        local o = outfitOf(self.entry)
        GameTooltip:AddLine(o and o.name or "?")
        GameTooltip:AddLine(o and IS.char.wearing == o.id and "Worn by hand now" or "A named outfit", 1, 1, 1)
        local users = {}
        for _, r in ipairs(IS.char.rules) do if o and r.outfit == o.id then users[#users + 1] = r.name end end
        if #users > 0 then GameTooltip:AddLine("Worn by: " .. table.concat(users, ", "), 0.6, 0.62, 0.66, true) end
        GameTooltip:AddLine("Double-click to rename. Right-click for more.", 0.31, 0.76, 0.97)
        GameTooltip:Show()
        return
      end
      if isSet(self.entry) then
        local g = Rl.setGroup(self.entry)
        GameTooltip:AddLine(setOf(self.entry).name)
        GameTooltip:AddLine(IS.Specs.label(g) .. (g == IS.Specs.active() and ": your active spec, worn now"
          or ": worn when you switch to this spec"), 1, 1, 1)
        GameTooltip:AddLine("What you wear when no rule sets a slot.", 0.6, 0.62, 0.66)
        GameTooltip:AddLine("Double-click to rename. Right-click for more.", 0.31, 0.76, 0.97)
        GameTooltip:Show()
        return
      end
      GameTooltip:AddLine(self.entry.name)
      local active = isActive(self.entry)
      GameTooltip:AddLine(self.entry.enabled == false and "Disabled" or (active and "Applies now" or "Doesn't apply here"),
        1, 1, 1)
      for _, c in ipairs(self.entry.conditions) do GameTooltip:AddLine(Cond.describe(c), 0.6, 0.62, 0.66) end
      GameTooltip:AddLine("Drag to change the order. Double-click to rename. Right-click for more.", 0.31, 0.76, 0.97, true)
      GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f.listRows[i] = row
  end
  -- inline rename box, laid over the row being renamed
  local rb = editBox(panel, LEFT_W - 24, LIST_ROW - 1, function(text)
    local r = f.renameBox.rule
    if isSet(r) then Rl.renameSet(Rl.setGroup(r), text)
    elseif isOutfit(r) then Rl.renameOutfit(outfitOf(r), text)
    elseif r then Rl.rename(r, text) end
  end)
  rb:SetFrameLevel(panel:GetFrameLevel() + 10)
  rb:HookScript("OnEditFocusLost", function(self) self.rule = nil self:Hide() end)
  rb:Hide()
  f.renameBox = rb
  -- drag and drop: a line where the rule will land, and its name by the cursor
  f.dropLine = panel:CreateTexture(nil, "OVERLAY")
  setColor(f.dropLine, C.accent)
  f.dropLine:SetHeight(2)
  f.dropLine:Hide()
  f.dragLabel = label(UIParent, 12, C.accent)
  f.dragLabel:Hide()
  panel:SetScript("OnUpdate", function()
    if not UI.drag then return end
    local x, y = GetCursorPosition()
    local s = panel:GetEffectiveScale()
    local top = panel:GetTop()
    if not (x and y and s and top) then return end
    x, y = x / s, y / s
    UI.dragTo(UI.dropGap((top - y) / LIST_ROW + f.listOffset))
    local us = UIParent:GetEffectiveScale()
    f.dragLabel:ClearAllPoints()
    f.dragLabel:SetPoint("LEFT", UIParent, "BOTTOMLEFT", x * s / us + 14, y * s / us)
  end)
  panel:EnableMouseWheel(true)
  panel:SetScript("OnMouseWheel", function(_, d)
    f.listOffset = math.max(0, f.listOffset - d)
    drawList()
  end)

  local y = -TITLE_H - 10 - LIST_ROWS * LIST_ROW - 8
  -- widths sized to their words (New, Delete/Confirm, Up, Down), 200 px in all
  f.newBtn = button(f, 50, 22, "New", function(self)
    UI.openMenu(self, {
      { value = "rule", text = "New Rule" },
      { value = "outfit", text = "New Outfit (from what you wear)" },
    }, function(v)
      if v == "outfit" then
        local o = Rl.newOutfit()
        Rl.captureWorn("outfit:" .. o.id)
        UI.sel = "outfit:" .. o.id
      else
        UI.sel = Rl.new().id
      end
      UI:Refresh()
      f.nameBox:SetFocus()
      f.nameBox:HighlightText()
    end)
  end)
  f.newBtn:SetPoint("TOPLEFT", 10, y)
  f.delBtn = button(f, 60, 22, "Delete", function(self)
    local rule = selRule()
    local outfit = isOutfit(UI.sel) and outfitOf(UI.sel)
    if not rule and not outfit then return end
    if not self.armed then
      self.armed = true
      self.text:SetText("Confirm")
      textColor(self.text, C.red)
      return
    end
    self.armed = false
    self.text:SetText("Delete")
    if outfit then Rl.deleteOutfit(outfit.id) else Rl.delete(rule.id) end
    UI.sel = activeSetKey()
    UI:Refresh()
  end)
  f.delBtn.color = C.text
  f.delBtn:SetPoint("LEFT", f.newBtn, "RIGHT", 2, 0)
  f.delBtn:HookScript("OnLeave", function(self)
    self.armed = false
    self.text:SetText("Delete")
    if self:IsEnabled() then textColor(self.text, C.text) end
  end)
  f.upBtn = button(f, 40, 22, "Up", function() local r = selRule() if r then Rl.move(r.id, -1) end end)
  f.upBtn:SetPoint("LEFT", f.delBtn, "RIGHT", 2, 0)
  f.downBtn = button(f, 44, 22, "Down", function() local r = selRule() if r then Rl.move(r.id, 1) end end)
  f.downBtn:SetPoint("LEFT", f.upBtn, "RIGHT", 2, 0)

  local hint = label(f, 10, C.muted)
  hint:SetPoint("TOPLEFT", f.newBtn, "BOTTOMLEFT", 0, -8)
  hint:SetWidth(LEFT_W)
  if hint.SetWordWrap then hint:SetWordWrap(true) end
  hint:SetText("|cffffd133Top rule wins.|r Drag rules to\nreorder. Small rules (one trinket)\nabove full sets. Green dot: active.")
end

----------------------------------------------------------------------
-- Right, top: name, enabled, match
----------------------------------------------------------------------
local CX = 10 + LEFT_W + 16          -- conditions column x
local CW = 310                        -- conditions column width
local SX = CX + CW + 16               -- slots column x
local SW = W - SX - 12                -- slots column width
local TOP = -TITLE_H - 10

local function buildHeader(f)
  -- icon of the selected rule, set or outfit: click to choose another
  f.iconBtn = CreateFrame("Button", nil, f)
  f.iconBtn:SetSize(24, 24)
  f.iconBtn:SetPoint("TOPLEFT", CX, TOP)
  fill(f.iconBtn, C.panel)
  f.iconBtn.edges = border(f.iconBtn, C.line)
  f.iconBtn.tex = f.iconBtn:CreateTexture(nil, "ARTWORK")
  f.iconBtn.tex:SetPoint("TOPLEFT", 1, -1)
  f.iconBtn.tex:SetPoint("BOTTOMRIGHT", -1, 1)
  f.iconBtn.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  f.iconBtn:SetScript("OnClick", function(self) local t = target() if t then UI.iconMenu(self, t) end end)
  f.iconBtn:SetScript("OnEnter", function(self)
    recolor(self.edges, C.accent)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("Choose Icon")
    GameTooltip:Show()
  end)
  f.iconBtn:SetScript("OnLeave", function(self) recolor(self.edges, C.line) GameTooltip:Hide() end)

  f.nameBox = editBox(f, 172, 24, function(text)
    if isSet(UI.sel) then
      Rl.renameSet(Rl.setGroup(UI.sel), text)
    elseif isOutfit(UI.sel) then
      Rl.renameOutfit(outfitOf(UI.sel), text)
    else
      local r = selRule()
      if r then Rl.rename(r, text) end
    end
    UI:Refresh()
  end)
  f.nameBox:SetPoint("LEFT", f.iconBtn, "RIGHT", 4, 0)

  f.enabledBtn = button(f, 76, 24, "", function()
    local r = selRule()
    if r then Rl.setEnabled(r, r.enabled == false) end
  end)
  f.enabledBtn:SetPoint("LEFT", f.nameBox, "RIGHT", 8, 0)

  -- a rule can wear an outfit; its own slots go on top
  f.outfitBtn = button(f, 170, 24, "", function(self)
    local r = selRule()
    if not r then return end
    local opts = { { title = true, text = "Wear an Outfit" }, { value = 0, text = "No Outfit", checked = r.outfit == nil } }
    for _, o in ipairs(Rl.outfits()) do
      local icon = Rl.iconOf("outfit:" .. o.id)
      opts[#opts + 1] = { value = o.id, text = (icon and ("|T" .. icon .. ":14:14|t ") or "") .. o.name, checked = r.outfit == o.id }
    end
    if #Rl.outfits() == 0 then opts[#opts + 1] = { text = "No outfits yet: New > New Outfit.", disabled = true } end
    UI.openMenu(self, opts, function(v) Rl.setRuleOutfit(r, v ~= 0 and v or nil) end)
  end)
  f.outfitBtn:SetPoint("LEFT", f.enabledBtn, "RIGHT", 8, 0)

  -- for a spec's set: which spec it belongs to, beside the name box
  f.baseTitle = label(f, 11, C.gold)
  f.baseTitle:SetPoint("LEFT", f.nameBox, "RIGHT", 10, 0)
end

----------------------------------------------------------------------
-- Right, left column: conditions
----------------------------------------------------------------------
local MENU_NAMES = {
  instancetype = "Instance Type (Dungeon, Raid...)",
  instance = "Specific Dungeon or Raid",
  biome = "Biome",
  zone = "Zone or Subzone",
  timeofday = "Time of Day",
  mounted = "Mounted",
  taxi = "On a Flight Path",
  resting = "Resting (City or Inn)",
  swimming = "Swimming",
  pvp = "PvP Flagged",
  group = "Group Type",
  form = "Form or Stance",
  spec = "Talent Spec (Dual Spec)",
  talenttree = "Main Talent Tree",
  targettype = "Target Creature Type",
  nearbytype = "Enemy Nearby (Nameplates)",
  instmobs = "Dungeon or Raid Has Mob Type",
  gather = "Gathering Node Nearby",
  targetname = "Target Name",
}

local function conditionMenu(rule)
  local out = {}
  for _, def in ipairs(Cond.TYPES) do
    out[#out + 1] = { value = def.id, text = MENU_NAMES[def.id] or def.label }
  end
  return out
end

local function drawConditions(rule)
  local f = UI.frame
  local list = rule and rule.conditions or {}
  local ctx = rule and (IS.Engine.ctx or Cond.context())
  local applies = rule and Cond.matches(rule, ctx)
  for i = 1, COND_ROWS do
    local row = f.condRows[i]
    local c = list[i]
    if rule and c then
      row:Show()
      row.index = i
      local def = Cond.byId[c.type]
      local flag = def and def.kind == "flag"
      row.notBtn.text:SetText(flag and (c.negate and "No" or "Yes") or (c.negate and "Not" or "Is"))
      row.notBtn.color = c.negate and C.red or C.muted
      textColor(row.notBtn.text, row.notBtn.color)
      row.label:SetText(def and def.label or c.type)
      row.label:SetWidth(flag and 160 or 92)        -- a yes/no line has no value to make room for
      row.word:SetText(i == 1 and "" or (rule.match == "any" or Cond.isOr(rule, i)) and "or" or "and")
      local blank = def and Cond.isBlank(def, c.value)
      setColor(row.dot, blank and C.line or Cond.test(c, ctx) and C.green or applies and C.line or C.red)
      row.valueBtn:Hide()
      row.edit:Hide()
      row.here:Hide()
      if def and def.typed and UI.typing == c then
        row.edit:Show()       -- "Type a Name..." was picked
      elseif def and def.kind == "choice" then
        row.valueBtn:Show()
        row.valueBtn.text:SetText(Cond.valueText(def, c.value) or "Select...")
        textColor(row.valueBtn.text, Cond.isBlank(def, c.value) and C.muted or C.text)
      elseif def and def.kind == "text" then
        row.edit:Show()
        if not row.edit:HasFocus() then
          row.edit:SetText(c.value or "")
          row.edit:SetCursorPosition(0)     -- show the start of a long name
        end
        if def.here then row.here:Show() end
      end
    else
      row:Hide()
    end
  end
  f.addCondBtn:SetShown(rule ~= nil)
  if rule then
    f.addCondBtn:ClearAllPoints()
    f.addCondBtn:SetPoint("TOPLEFT", CX, TOP - 84 - math.min(#list, COND_ROWS) * 26)
    f.addCondBtn:SetActive(#list < COND_ROWS)
    f.noCond:SetShown(#list == 0)
  else
    f.noCond:Hide()
  end
end

-- A condition's value menu. Multi-choice conditions get tick boxes and the
-- menu reopens after each tick, at the same scroll position.
function UI.valueMenu(anchor, index, offset)
  local r = selRule()
  local c = r and r.conditions[index]
  local def = c and Cond.byId[c.type]
  if not def then return end
  local opts = {}
  if def.multi then opts[1] = { title = true, text = "Tick Any Number" } end
  for _, o in ipairs(def.options(c.value)) do
    local on
    if def.multi then on = Cond.has(def, c.value, o.value)
    else on = def.same and def.same(o.value, c.value) or (o.value == c.value) end
    opts[#opts + 1] = { value = o.value, text = o.text, title = o.title, box = def.multi and not o.plain,
                        checked = (not o.title) and on and true or false }
  end
  UI.openMenu(anchor, opts, function(v, _, off)
    if v == Cond.TYPE_NAME then
      UI.typing = c
      UI:Refresh()
      local e = UI.frame.condRows[index].edit
      e:SetText("")
      e:SetFocus()
    elseif def.multi then
      Rl.setCondition(r, index, Cond.toggle(def, c.value, v))
      UI.valueMenu(anchor, index, off)
    else
      Rl.setCondition(r, index, v)
    end
  end, offset)
end

-- Tracking a rule switches to, from the character's own tracking list.
function UI.trackingMenu(anchor)
  local r = selRule()
  if not r then return end
  local T = IS.Tracking
  local opts = { { title = true, text = "Switch Tracking To" }, { value = 0, text = "No Change", checked = r.tracking == nil } }
  local list = T.list()
  for _, e in ipairs(list) do
    opts[#opts + 1] = { value = e.id, text = (e.icon and ("|T" .. e.icon .. ":14:14|t ") or "") .. e.name, checked = r.tracking == e.id }
  end
  if r.tracking and not T.find(r.tracking) then
    opts[#opts + 1] = { value = r.tracking, text = T.name(r.tracking) .. " (not on this character)", checked = true }
  end
  if #list == 0 then opts[#opts + 1] = { text = "This character has no tracking to pick.", disabled = true } end
  UI.openMenu(anchor, opts, function(v) Rl.setTracking(r, v ~= 0 and v or nil) end)
end

local LABEL_W = 92
local function buildConditions(f)
  -- what else the rule does while true: tracking, and whether it asks first
  f.alsoLabel = label(f, 10, C.accent)
  f.alsoLabel:SetPoint("TOPLEFT", CX, -H + 204)
  f.alsoLabel:SetText("WHILE TRUE")
  f.trackBtn = button(f, 172, 22, "", function(self) UI.trackingMenu(self) end)
  f.trackBtn:SetPoint("TOPLEFT", CX, -H + 188)
  f.trackBtn:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Tracking")
    GameTooltip:AddLine("Switch the minimap tracking while this rule applies,", 1, 1, 1)
    GameTooltip:AddLine("such as Track Undead or Find Herbs. It isn't switched back.", 1, 1, 1)
    GameTooltip:Show()
  end)
  f.trackBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
  f.askBtn = button(f, 96, 22, "", function()
    local r = selRule()
    if r then Rl.setAsk(r, not r.ask) end
  end)
  f.askBtn:SetPoint("LEFT", f.trackBtn, "RIGHT", 4, 0)
  f.askBtn:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Ask First")
    GameTooltip:AddLine("On: when this rule applies, a floating button shows what", 1, 1, 1)
    GameTooltip:AddLine("it would change. Nothing changes until you click Swap.", 1, 1, 1)
    GameTooltip:AddLine("Off: it swaps on its own.", 1, 1, 1)
    GameTooltip:AddLine("Going back to normal gear never asks.", 0.6, 0.62, 0.66)
    GameTooltip:Show()
  end)
  f.askBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)

  f.whenLabel = label(f, 10, C.accent)
  f.whenLabel:SetPoint("TOPLEFT", CX, TOP - 40)
  f.whenLabel:SetText("GEAR GOES ON WHEN")
  f.whenHint = label(f, 10, C.muted, "RIGHT")
  f.whenHint:SetPoint("TOPRIGHT", f, "TOPLEFT", CX + CW, TOP - 40)
  f.whenHint:SetText("|cff66d973Green|r = true right now")
  -- all or any: two buttons right above the conditions, the picked one lit
  local function matchButton(mode, text, title, line1, line2)
    local b = button(f, (CW - 4) / 2, 22, text, function()
      local r = selRule()
      if r then Rl.setMatch(r, mode) end
    end)
    b:SetScript("OnEnter", function(self)
      setColor(self.bg, C.btnHi)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine(title)
      GameTooltip:AddLine(line1, 1, 1, 1)
      GameTooltip:AddLine(line2, 0.6, 0.62, 0.66)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self) setColor(self.bg, self.picked and C.btnHi or C.btn) GameTooltip:Hide() end)
    return b
  end
  f.allBtn = matchButton("all", "ALL of these are true", "Match All",
    "Every line has to be true at the same time.", "Different zones and dungeons: being in one of them is enough.")
  f.allBtn:SetPoint("TOPLEFT", CX, TOP - 55)
  f.anyBtn = matchButton("any", "ANY of these is true", "Match Any",
    "One true line is enough.", "Example: in Scholomance, or mounted.")
  f.anyBtn:SetPoint("LEFT", f.allBtn, "RIGHT", 4, 0)
  f.condRows = {}
  for i = 1, COND_ROWS do
    local row = CreateFrame("Frame", nil, f)
    row:SetSize(CW, 24)
    row:SetPoint("TOPLEFT", CX, TOP - 82 - (i - 1) * 26)
    row.dot = row:CreateTexture(nil, "ARTWORK")     -- is this line true right now?
    row.dot:SetSize(7, 7)
    row.dot:SetPoint("LEFT", 0, 0)
    row.word = label(row, 11, C.gold)               -- and / or
    row.word:SetPoint("LEFT", 12, 0)
    row.label = label(row, 11, C.text)
    row.label:SetPoint("LEFT", 38, 0)
    row.label:SetWidth(LABEL_W)
    row.notBtn = button(row, 36, 22, "Is", function(self)
      local r = selRule()
      if r then Rl.toggleNegate(r, self:GetParent().index) end
    end)
    row.notBtn:SetPoint("LEFT", row.label, "RIGHT", 4, 0)
    row.del = button(row, 22, 22, "x", function(self)
      local r = selRule()
      if r then Rl.removeCondition(r, self:GetParent().index) end
    end)
    row.del:SetPoint("RIGHT", 0, 0)
    row.del:HookScript("OnEnter", function(self) textColor(self.text, C.red) end)
    row.del:HookScript("OnLeave", function(self) textColor(self.text, C.text) end)
    row.valueBtn = button(row, CW - 38 - LABEL_W - 4 - 36 - 4 - 22 - 4, 22, "", function(self)
      UI.valueMenu(self, row.index)
    end)
    row.valueBtn:HookScript("OnEnter", function(self)
      local r = selRule()
      local c = r and r.conditions[row.index]
      local def = c and Cond.byId[c.type]
      if not (def and def.multi) then return end
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine(def.label)
      GameTooltip:AddLine(Cond.valueList(def, c.value), 1, 1, 1, true)
      GameTooltip:AddLine("Tick as many as you like.", 0.6, 0.62, 0.66)
      GameTooltip:Show()
    end)
    row.valueBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    row.valueBtn:SetPoint("LEFT", row.notBtn, "RIGHT", 4, 0)
    row.edit = editBox(row, row.valueBtn:GetWidth() - 44, 22, function(text)
      local r = selRule()
      local c = r and r.conditions[row.index]
      if not c then return end
      if UI.typing then        -- a name added to a list
        local typing, def = UI.typing, Cond.byId[c.type]
        UI.typing = nil
        text = text:gsub("^%s+", ""):gsub("%s+$", "")
        if typing == c and text ~= "" and not Cond.has(def, c.value, text) then
          Rl.setCondition(r, row.index, Cond.toggle(def, c.value, text))
        end
        UI:Refresh()
        return
      end
      Rl.setCondition(r, row.index, text)
    end)
    row.edit:SetPoint("LEFT", row.notBtn, "RIGHT", 4, 0)
    row.edit:SetScript("OnEnter", function(self)
      if (self:GetText() or "") == "" then return end
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine(self:GetText(), 1, 1, 1)
      GameTooltip:Show()
    end)
    row.edit:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row.here = button(row, 40, 22, "Here", function()
      local r = selRule()
      local c = r and r.conditions[row.index]
      local def = c and Cond.byId[c.type]
      if def and def.here then Rl.setCondition(r, row.index, def.here() or "") end
    end)
    row.here:SetPoint("LEFT", row.edit, "RIGHT", 4, 0)
    row.here:SetScript("OnEnter", function(self)
      setColor(self.bg, C.btnHi)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine("Here")
      GameTooltip:AddLine("Fill in your current target.", 1, 1, 1)
      GameTooltip:Show()
    end)
    row.here:SetScript("OnLeave", function(self) setColor(self.bg, C.btn) GameTooltip:Hide() end)
    f.condRows[i] = row
  end
  f.addCondBtn = button(f, 140, 22, "Add Condition", function(self)
    local r = selRule()
    if not r then return end
    UI.openMenu(self, conditionMenu(r), function(id) Rl.addCondition(r, id) end)
  end)
  f.addCondBtn.color = C.accent
  textColor(f.addCondBtn.text, C.accent)
  f.noCond = label(f, 10, C.muted)
  f.noCond:SetPoint("TOPLEFT", CX, TOP - 84 - 30)
  f.noCond:SetText("A rule with no conditions never applies.")

  -- Normal gear explanation (shown instead of the conditions)
  f.baseHelp = label(f, 11, C.text)
  f.baseHelp:SetPoint("TOPLEFT", CX, TOP - 56)
  f.baseHelp:SetWidth(CW)
  if f.baseHelp.SetWordWrap then f.baseHelp:SetWordWrap(true) end
  f.baseHelp:SetText("Worn when no rule sets a slot. Gear you equip yourself is saved here.")
  f.captureBtn = button(f, 180, 24, "Save Current Gear", function()
    local g = Rl.setGroup(UI.sel)
    local skipped = IS.Engine.captureBase(g)
    local name = IS:Set(g).name
    if skipped > 0 then
      IS:Print(string.format("%s saved. %d %s skipped because an active rule sets %s.", name, skipped,
        skipped == 1 and "slot" or "slots", skipped == 1 and "it" or "them"))
    else
      IS:Print(name .. " saved.")
    end
  end)
  f.captureBtn:SetPoint("TOPLEFT", f.baseHelp, "BOTTOMLEFT", 0, -10)

  -- Outfit explanation and Wear Now / Take Off
  f.outfitHelp = label(f, 11, C.text)
  f.outfitHelp:SetPoint("TOPLEFT", CX, TOP - 56)
  f.outfitHelp:SetWidth(CW)
  if f.outfitHelp.SetWordWrap then f.outfitHelp:SetWordWrap(true) end
  f.outfitHelp:SetText("A named outfit. Put it on by hand, or pick it in a rule's Outfit button so the rule wears it.")
  f.wearBtn = button(f, 180, 24, "Wear Now", function()
    local o = outfitOf(UI.sel)
    if o then Rl.wear(IS.char.wearing ~= o.id and o.id or nil) end
  end)
  f.wearBtn:SetPoint("TOPLEFT", f.outfitHelp, "BOTTOMLEFT", 0, -10)
  f.wearBtn:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(IS.char.wearing and "Take Off" or "Wear Now")
    GameTooltip:AddLine("Worn by hand, an outfit wins over every rule until you take it off.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  f.wearBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
  f.captureBtn:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Save Current Gear")
    GameTooltip:AddLine("Each talent spec has its own set; switching spec puts it on.", 1, 1, 1)
    GameTooltip:AddLine("Rules still go on top. Right-click a slot to stop managing it.", 1, 1, 1)
    GameTooltip:Show()
  end)
  f.captureBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)

  -- "Here now" box: what the conditions see
  f.hereLabel = label(f, 10, C.accent)
  f.hereLabel:SetPoint("TOPLEFT", CX, -H + 150)
  f.hereLabel:SetText("HERE NOW")
  f.biomeBtn = button(f, 96, 18, "Fix Biomes", function(self) UI.biomeMenu(self) end)
  f.biomeBtn:SetPoint("TOPRIGHT", f, "TOPLEFT", CX + CW, -H + 154)
  f.biomeBtn.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 10, "")
  f.biomeBtn:SetScript("OnEnter", function(self)
    setColor(self.bg, C.btnHi)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Fix Biomes")
    GameTooltip:AddLine("Biomes come from a zone table. If a biome item's bonus", 1, 1, 1)
    GameTooltip:AddLine("in your character panel says otherwise, tick the right ones here.", 1, 1, 1)
    GameTooltip:Show()
  end)
  f.biomeBtn:SetScript("OnLeave", function(self) setColor(self.bg, C.btn) GameTooltip:Hide() end)
  f.mobBtn = button(f, 110, 18, "Fix Mob Types", function(self) UI.mobMenu(self) end)
  f.mobBtn:SetPoint("RIGHT", f.biomeBtn, "LEFT", -6, 0)
  f.mobBtn.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 10, "")
  f.mobBtn:SetScript("OnEnter", function(self)
    setColor(self.bg, C.btnHi)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Fix Mob Types")
    GameTooltip:AddLine("The creature types in this dungeon or raid, for the", 1, 1, 1)
    GameTooltip:AddLine("Dungeon or Raid Has Mob Type condition. Types seen on", 1, 1, 1)
    GameTooltip:AddLine("enemy nameplates here are added on their own.", 1, 1, 1)
    GameTooltip:Show()
  end)
  f.mobBtn:SetScript("OnLeave", function(self) setColor(self.bg, C.btn) GameTooltip:Hide() end)
  f.mobBtn:Hide()
  f.hereText = label(f, 11, C.muted)
  f.hereText:SetPoint("TOPLEFT", f.hereLabel, "BOTTOMLEFT", 0, -6)
  f.hereText:SetWidth(CW)
  f.hereText:SetJustifyV("TOP")
  if f.hereText.SetWordWrap then f.hereText:SetWordWrap(true) end
end

-- Biome corrections: tick biomes for this spot (subzone or instance) or the
-- whole zone. The menu reopens after each click so several can be changed.
UI.biomeZoneWide = false

function UI.biomeMenu(anchor)
  local B = IS.Biomes
  local ctx = Cond.context()
  local inInstance = ctx.instanceType ~= "none"
  local zoneWide = UI.biomeZoneWide and not inInstance
  local where = zoneWide and ctx.zone or B.areaName(ctx)
  -- what applies to the chosen scope (a zone-wide view shows the zone's own biomes)
  local cur = ctx.biomes or {}
  if zoneWide then cur = B.current({ instanceType = "none", instanceID = ctx.instanceID, zone = ctx.zone, parentZone = ctx.parentZone, subzone = "" }) end
  local opts = { { title = true, text = "Biomes in " .. tostring(where) } }
  for _, b in ipairs(B.LIST) do
    opts[#opts + 1] = { value = b.id, text = b.name, checked = cur[b.id] and true or false }
  end
  if not inInstance then
    opts[#opts + 1] = { title = true, text = "Save For" }
    opts[#opts + 1] = { value = "#spot", text = "Just Here (" .. (ctx.subzone ~= "" and ctx.subzone or ctx.zone) .. ")",
                        checked = not zoneWide }
    opts[#opts + 1] = { value = "#zone", text = "Whole Zone (" .. ctx.zone .. ")", checked = zoneWide }
  end
  if B.hasOverride(ctx, zoneWide) then
    opts[#opts + 1] = { value = "#reset", text = "|cfff26666Reset to Built-in Biomes|r" }
  end
  local n = UI.fixCount()
  if n > 0 then
    opts[#opts + 1] = { value = "#send", text = "Send My Fixes to the Author (" .. n .. ")" }
  end
  UI.openMenu(anchor, opts, function(v)
    if v == "#send" then UI.biomeChanged = false UI.biomeReport() return end
    if v == "#spot" then UI.biomeZoneWide = false
    elseif v == "#zone" then UI.biomeZoneWide = true
    elseif v == "#reset" then B.edit(ctx, "reset", nil, zoneWide)
    else
      if zoneWide then ctx = { instanceType = "none", instanceID = ctx.instanceID, zone = ctx.zone, parentZone = ctx.parentZone, subzone = "" } end
      B.edit(ctx, cur[v] and "remove" or "add", v, zoneWide)
      UI.biomeChanged = true
    end
    UI.biomeMenu(anchor)
  end, nil, function()
    -- after fixing biomes, offer to send the log (unless turned off)
    if UI.biomeChanged and UI.fixCount() > 0 and IS.db.biomePrompt ~= false then UI.biomeReport() end
    UI.biomeChanged = false
  end)
end

-- Options menu in the title bar: the same settings as the game's Options page.
function UI.optionsMenu(anchor)
  local O = IS.OptionsPanel
  local opts = { { title = true, text = "Options" } }
  for _, def in ipairs(O.SETTINGS) do
    opts[#opts + 1] = { value = def.key, text = def.label, checked = def.get() and true or false }
  end
  opts[#opts + 1] = { value = "#weapon", text = "Weapon Button Setup..." }
  opts[#opts + 1] = { value = "#tour", text = "Take the Tour" }
  opts[#opts + 1] = { value = "#game", text = "More in Game Options..." }
  UI.openMenu(anchor, opts, function(v)
    if v == "#game" then O.openGame() return end
    if v == "#weapon" then IS.WeaponUI.open() return end
    if v == "#tour" then IS.Tour.start() return end
    for _, def in ipairs(O.SETTINGS) do
      if def.key == v then def.set(not def.get()) end
    end
    if O.sync and O.panel and O.panel:IsShown() then O.sync() end
    UI.optionsMenu(anchor)
  end)
end

-- Mob type corrections for the dungeon or raid you're in.
function UI.mobMenu(anchor)
  local M = IS.Mobs
  local ctx = Cond.context()
  if ctx.instanceType == "none" or not ctx.instanceName then return end
  local cur, source = M.current(ctx)
  local _, counts = M.learned(ctx)
  local opts = { { title = true, text = "Mobs in " .. ctx.instanceName } }
  for _, t in ipairs(M.TYPES) do
    local n = counts[t]
    opts[#opts + 1] = { value = t, text = t .. (n and ("  |cff777777(seen " .. n .. ")|r") or ""),
                        checked = cur[t:lower()] and true or false }
  end
  if M.hasOverride(ctx) then
    opts[#opts + 1] = { value = "#reset", text = "|cfff26666Reset to Built-in and Seen|r" }
  end
  local n = UI.fixCount()
  if n > 0 then opts[#opts + 1] = { value = "#send", text = "Send My Fixes to the Author (" .. n .. ")" } end
  UI.openMenu(anchor, opts, function(v)
    if v == "#send" then UI.biomeChanged = false UI.biomeReport() return end
    if v == "#reset" then M.edit(ctx, "reset")
    else
      M.edit(ctx, cur[v:lower()] and "remove" or "add", v)
      UI.biomeChanged = true
    end
    UI.mobMenu(anchor)
  end, nil, function()
    if UI.biomeChanged and UI.fixCount() > 0 and IS.db.biomePrompt ~= false then UI.biomeReport() end
    UI.biomeChanged = false
  end)
end

-- biome fixes + mob type findings waiting to be sent
function UI.fixCount()
  return #IS.Biomes.reports() + (IS.Mobs and #IS.Mobs.reportLines() or 0)
end

-- "Send Biome Fixes" window: the fix log as text to copy into a GitHub issue.
function UI.biomeReport()
  local B = IS.Biomes
  local p = UI.reportFrame
  if not p then
    p = CreateFrame("Frame", "GearSwapperPlusBiomeReport", UIParent)
    UI.reportFrame = p
    p:SetSize(520, 330)
    p:SetPoint("CENTER")
    p:SetFrameStrata("DIALOG")
    p:SetToplevel(true)
    p:EnableMouse(true)
    p:SetMovable(true)
    p:RegisterForDrag("LeftButton")
    p:SetScript("OnDragStart", p.StartMoving)
    p:SetScript("OnDragStop", p.StopMovingOrSizing)
    p:SetClampedToScreen(true)
    fill(p, C.bg)
    border(p, C.accent)
    local title = label(p, 13, C.accent)
    title:SetPoint("TOPLEFT", 12, -10)
    title:SetText("Send Fixes")
    local close = button(p, 22, 20, "x", function() p:Hide() end)
    close:SetPoint("TOPRIGHT", -4, -4)
    local help = label(p, 11, C.text)
    help:SetPoint("TOPLEFT", 12, -34)
    help:SetWidth(496)
    if help.SetWordWrap then help:SetWordWrap(true) end
    help:SetJustifyV("TOP")
    help:SetText("Biomes and mob types you fixed, and mob types seen that the built-in table doesn't have. Send them to the author so everyone gets them: "
      .. "click the text, press Ctrl+C, then paste it into a new issue at the address below. Addons can't send anything themselves.")

    local url = CreateFrame("EditBox", nil, p)
    url:SetSize(496, 20)
    url:SetPoint("TOPLEFT", 12, -78)
    url:SetAutoFocus(false)
    url:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 11, "")
    url:SetTextColor(C.gold[1], C.gold[2], C.gold[3])
    url:SetTextInsets(6, 6, 0, 0)
    fill(url, C.panel)
    border(url, C.line)
    url:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    url:SetScript("OnMouseUp", function(self) self:SetFocus() self:HighlightText() end)
    url:SetScript("OnTextChanged", function(self, user) if user then self:SetText(B.REPORT_URL) self:HighlightText() end end)
    url:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    p.url = url

    local box = CreateFrame("Frame", nil, p)
    box:SetPoint("TOPLEFT", 12, -106)
    box:SetPoint("BOTTOMRIGHT", -12, 44)
    fill(box, C.panel)
    border(box, C.line)
    local sf = CreateFrame("ScrollFrame", nil, box, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 6, -6)
    sf:SetPoint("BOTTOMRIGHT", -26, 6)
    local text = CreateFrame("EditBox", nil, sf)
    text:SetMultiLine(true)
    text:SetAutoFocus(false)
    text:SetWidth(460)
    text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 11, "")
    text:SetTextColor(C.text[1], C.text[2], C.text[3])
    text:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    text:SetScript("OnMouseUp", function(self) self:SetFocus() self:HighlightText() end)
    text:SetScript("OnTextChanged", function(self, user) if user then self:SetText(p.report or "") self:HighlightText() end end)
    text:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    sf:SetScrollChild(text)
    p.text = text

    local again = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
    again:SetSize(22, 22)
    again:SetPoint("BOTTOMLEFT", 8, 12)
    local againText = label(p, 11, C.muted)
    againText:SetPoint("LEFT", again, "RIGHT", 2, 0)
    againText:SetText("Show this after I fix biomes or mob types")
    again:SetScript("OnClick", function(self) IS.db.biomePrompt = self:GetChecked() and true or false end)
    p.again = again

    local clear = button(p, 90, 22, "Clear Log", function()
      B.clearReports()
      if IS.Mobs then IS.Mobs.clearReports() end
      p:Hide()
      IS:Print("fix log cleared. Your fixes still apply; only the list to send was cleared.")
    end)
    clear:SetPoint("BOTTOMRIGHT", -110, 12)
    clear:HookScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:AddLine("Clear Log")
      GameTooltip:AddLine("Use after you've sent it. Your biome fixes keep working.", 1, 1, 1)
      GameTooltip:Show()
    end)
    clear:HookScript("OnLeave", function() GameTooltip:Hide() end)
    local done = button(p, 90, 22, "Close", function() p:Hide() end)
    done:SetPoint("BOTTOMRIGHT", -12, 12)
    if UISpecialFrames then table.insert(UISpecialFrames, "GearSwapperPlusBiomeReport") end
  end
  p.report = B.reportText()
  if p.report == "" then p.report = "Nothing to send yet. Use Fix Biomes or Fix Mob Types in the GearSwapper+ window first." end
  p.url:SetText(B.REPORT_URL)
  p.url:SetCursorPosition(0)
  p.text:SetText(p.report)
  p.again:SetChecked(IS.db.biomePrompt ~= false)
  p:Show()
  if p.Raise then p:Raise() end
  p.text:SetFocus()
  p.text:HighlightText()
end

local function drawHere()
  local f = UI.frame
  local ctx = IS.Engine.ctx or Cond.context()
  local where = ctx.instanceType ~= "none" and ctx.instanceName or ctx.zone
  if ctx.subzone and ctx.subzone ~= "" and ctx.instanceType == "none" then where = where .. " / " .. ctx.subzone end
  if ctx.parentZone and ctx.parentZone ~= ctx.zone then where = where .. " (" .. ctx.parentZone .. ")" end
  local biomes = {}
  for _, b in ipairs(IS.Biomes.LIST) do
    if ctx.biomes and ctx.biomes[b.id] then biomes[#biomes + 1] = b.name end
  end
  local flags = {}
  if ctx.mounted then flags[#flags + 1] = "Mounted" end
  if ctx.mountIgnored then flags[#flags + 1] = "Mounted (ignored in battlegrounds)" end
  if ctx.taxi then flags[#flags + 1] = "On a Flight Path" end
  if ctx.resting then flags[#flags + 1] = "Resting" end
  if ctx.swimming then flags[#flags + 1] = "Swimming" end
  if ctx.fishing then flags[#flags + 1] = "Fishing Pole Equipped" end
  if ctx.pvp then flags[#flags + 1] = "PvP" end
  flags[#flags + 1] = ctx.night and "Night" or "Day"
  local near = {}
  for t in pairs(ctx.nearby or {}) do near[#near + 1] = t:sub(1, 1):upper() .. t:sub(2) end
  table.sort(near)
  if #near > 0 then flags[#flags + 1] = "Nearby: " .. table.concat(near, ", ") end
  local node = IS.Gather and IS.Gather.describe(ctx.node)
  if node then flags[#flags + 1] = "Node: " .. node end
  flags[#flags + 1] = Cond.groupName(ctx.group)
  local mobs = ""
  local inInst = ctx.instanceType ~= "none" and ctx.instanceName ~= nil
  if inInst and IS.Mobs then
    local list = IS.Mobs.ordered(ctx.instMobs or {})
    mobs = string.format("\nMobs: %s |cff777777(%s)|r", #list > 0 and table.concat(list, ", ") or "Unknown",
      tostring(ctx.instMobsSource))
  end
  f.mobBtn:SetShown(inInst)
  f.hereText:SetText(string.format("%s\nBiome: %s |cff777777(%s)|r%s\n%s",
    tostring(where), #biomes > 0 and table.concat(biomes, ", ") or "Unknown",
    tostring(ctx.biomeSource), mobs, table.concat(flags, ", ")))
end

----------------------------------------------------------------------
-- Right, right column: slots (paper doll)
----------------------------------------------------------------------
local LEFT_COL = { 1, 2, 3, 15, 5, 4, 19, 9 }
local RIGHT_COL = { 10, 6, 7, 8, 11, 12, 13, 14 }
local BOTTOM = { 16, 17, 18 }
local ICON = 40
local PITCH = 46

-- The item's quality colour (from its link or the item data), or nil.
local function qualityColor(ref)
  local r, g, b = I.color(ref)
  if r then return { r, g, b, 1 } end
end

-- Every item you carry that fits the slot, once per item + enchant.
local function fittingItems(inv)
  local out, seen = {}, {}
  for _, e in ipairs(I.scan()) do
    if not seen[e.key] and S.fits(I.equipLoc(e.link), inv) then
      seen[e.key] = true
      out[#out + 1] = e
    end
  end
  return out
end

-- Saved bank items that fit the slot and aren't carried (see Items.lua).
local function fittingBankItems(inv, carried)
  local out = {}
  for _, e in ipairs(I.bankItems()) do
    if not carried[e.key] and S.fits(I.equipLoc(e.link), inv) then out[#out + 1] = e end
  end
  return out
end

-- Is this ref among the saved bank items?
local function inBank(ref)
  if not ref or ref.empty then return false end
  for _, e in ipairs(I.bankItems()) do
    if e.key == ref.key or e.id == ref.id then return true end
  end
  return false
end

local function bankAge()
  local b = IS.char and IS.char.bank
  if not b or not b.time or not time then return nil end
  local mins = math.floor((time() - b.time) / 60)
  if mins < 60 then return mins <= 1 and "just now" or (mins .. " minutes ago") end
  local hours = math.floor(mins / 60)
  if hours < 48 then return hours == 1 and "an hour ago" or (hours .. " hours ago") end
  return math.floor(hours / 24) .. " days ago"
end

local function setFromCursor(inv)
  local kind, id, link = GetCursorInfo()
  if kind ~= "item" then return false end
  local ok, err = Rl.setSlot(target(), inv, link or id)
  if not ok then IS:Print(err) end
  ClearCursor()
  return true
end

-- " |cff1eff00Mithril Spurs|r" for an item's enchant (and a worn weapon's
-- temporary one), or "".
local function enchantSuffix(e)
  local bits = {}
  local ench = I.enchant(e.link)
  if ench then bits[#bits + 1] = ench end
  if e.inv then
    local temp = I.tempEnchant(e.inv)
    if temp then bits[#bits + 1] = temp end
  end
  if #bits == 0 then return "" end
  return " |cff1eff00" .. table.concat(bits, ", ") .. "|r"
end

local function slotMenu(btn)
  local inv = btn.inv
  local t = target()
  if not t then return end
  local cur = Rl.slotsOf(t)[inv]
  local opts = { { title = true, text = S.name(inv) } }
  -- each item with what makes it special (biome, zone, mounted, night, vs a
  -- creature type), green when that applies where you are now
  local ctx = Cond.context()
  local carried = {}
  for _, e in ipairs(fittingItems(inv)) do
    carried[e.key] = true
    opts[#opts + 1] = { value = e.link, link = e.link,
                        text = e.link .. enchantSuffix(e) .. IS.ItemTags.text(e.id, ctx),
                        checked = cur and cur.key == e.key }
  end
  if #opts == 1 then opts[#opts + 1] = { text = "Nothing in your bags fits.", disabled = true } end
  -- the bank, as last seen: pick them now, take them out before they can swap in
  local bank = fittingBankItems(inv, carried)
  if #bank > 0 then
    opts[#opts + 1] = { title = true, text = "In Your Bank (seen " .. (bankAge() or "before") .. ")" }
    for _, e in ipairs(bank) do
      opts[#opts + 1] = { value = e.link, link = e.link,
                          text = e.link .. enchantSuffix(e) .. " |cff9aa0a6(in bank)|r" .. IS.ItemTags.text(e.id, ctx),
                          checked = cur and cur.key == e.key }
    end
  elseif not (IS.char and IS.char.bank) then
    opts[#opts + 1] = { text = "|cff777777Open your bank once to list its items here.|r", disabled = true }
  end
  opts[#opts + 1] = { value = "empty", text = "Leave Empty", checked = cur and cur.empty }
  opts[#opts + 1] = { value = "none", text = isSet(t) and "Don't Manage This Slot" or "Not Part of This Rule",
                      checked = cur == nil }
  UI.openMenu(btn, opts, function(v)
    if v == "none" then v = nil end
    local ok, err = Rl.setSlot(t, inv, v)
    if not ok then IS:Print(err) end
  end)
end

local function slotTooltip(btn)
  local t = target()
  local ref = t and Rl.slotsOf(t)[btn.inv]
  GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
  if ref and not ref.empty then
    GameTooltip:SetHyperlink(ref.link or ("item:" .. ref.id))
    for _, tag in ipairs(IS.ItemTags.tags(ref.id, Cond.context())) do
      GameTooltip:AddLine("GearSwapper+: " .. tag.text .. (tag.detail and (": " .. tag.detail) or "") .. (tag.on and " (active here)" or ""),
        tag.on and 0.4 or 0.6, tag.on and 0.85 or 0.62, tag.on and 0.45 or 0.66)
    end
  else
    GameTooltip:AddLine(S.name(btn.inv))
    GameTooltip:AddLine(ref and "Left empty." or (isSet(t) and "Not managed." or "Not part of this rule."), 1, 1, 1)
  end
  if btn.missing then
    if inBank(ref) then
      GameTooltip:AddLine("In your bank: take it out so it can be worn.", 0.95, 0.75, 0.3)
    else
      GameTooltip:AddLine("Not in your bags or equipped.", 0.95, 0.4, 0.4)
    end
  end
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine("Click: Pick an item, or drop one here.", 0.6, 0.62, 0.66)
  GameTooltip:AddLine("Shift-Click: What you wear now. Right-Click: Clear.", 0.6, 0.62, 0.66)
  if IS.Trinkets.isTrinket(btn.inv) then
    GameTooltip:AddLine("Alt-Click: Show or hide its on-screen button.", 0.6, 0.62, 0.66)
  end
  GameTooltip:Show()
end

local function makeSlot(f, inv, x, y, rightSide)
  local b = CreateFrame("Button", nil, f)
  b:SetSize(ICON, ICON)
  b:SetPoint("TOPLEFT", x, y)
  b.inv = inv
  fill(b, C.panel)
  b.edges = border(b, C.line)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetPoint("TOPLEFT", 1, -1)
  b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
  b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  b.mark = label(b, 9, C.red, "CENTER")
  b.mark:SetPoint("CENTER")
  -- enchant badge: a green E in the corner (armor kits and weapon chains count)
  b.ench = label(b, 10, { 0.12, 1, 0, 1 }, "CENTER")
  b.ench:SetPoint("BOTTOMLEFT", 2, 1)
  b.slotName = label(f, 10, C.muted, rightSide and "RIGHT" or "LEFT")
  b.itemName = label(f, 12, C.text, rightSide and "RIGHT" or "LEFT")
  b.slotName:SetWidth(SW / 2 - ICON - 12)
  b.itemName:SetWidth(SW / 2 - ICON - 12)
  if rightSide then
    b.slotName:SetPoint("TOPRIGHT", b, "TOPLEFT", -6, -3)
    b.itemName:SetPoint("BOTTOMRIGHT", b, "BOTTOMLEFT", -6, 4)
  else
    b.slotName:SetPoint("TOPLEFT", b, "TOPRIGHT", 6, -3)
    b.itemName:SetPoint("BOTTOMLEFT", b, "BOTTOMRIGHT", 6, 4)
  end
  b.slotName:SetText(S.name(inv))
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  b:SetScript("OnClick", function(self, mouse)
    local t = target()
    if not t then return end
    if CursorHasItem and CursorHasItem() then setFromCursor(self.inv) return end
    if mouse == "LeftButton" and IS.Trinkets.isTrinket(self.inv) and IsAltKeyDown and IsAltKeyDown() then
      IS.TrinketUI.toggle(self.inv)
      return
    end
    if mouse == "LeftButton" and self.inv == 16 and IsAltKeyDown and IsAltKeyDown() then IS.WeaponUI.toggleSetup() return end
    if mouse == "RightButton" then
      Rl.setSlot(t, self.inv, nil)
    elseif IsShiftKeyDown() then
      Rl.setSlot(t, self.inv, I.invLink(self.inv) or "empty")
    else
      slotMenu(self)
    end
  end)
  b:SetScript("OnReceiveDrag", function(self) setFromCursor(self.inv) end)
  b:SetScript("OnEnter", function(self) recolor(self.edges, C.accent) slotTooltip(self) end)
  b:SetScript("OnLeave", function(self) recolor(self.edges, self.edgeColor or C.line) GameTooltip:Hide() end)
  f.slots[inv] = b
  return b
end

local function buildSlots(f)
  f.wearLabel = label(f, 10, C.accent)
  f.wearLabel:SetPoint("TOPLEFT", SX, TOP - 40)
  f.wearLabel:SetText("GEAR")
  f.slots = {}
  local top = TOP - 56
  for i, inv in ipairs(LEFT_COL) do makeSlot(f, inv, SX, top - (i - 1) * PITCH, false) end
  for i, inv in ipairs(RIGHT_COL) do makeSlot(f, inv, SX + SW - ICON, top - (i - 1) * PITCH, true) end
  local by = top - #LEFT_COL * PITCH - 6
  local gap = 84
  local bx = SX + (SW - (3 * ICON + 2 * gap)) / 2
  for i, inv in ipairs(BOTTOM) do
    local b = makeSlot(f, inv, bx + (i - 1) * (ICON + gap), by, false)
    -- weapons: names under the icon instead of beside it
    b.slotName:ClearAllPoints()
    b.slotName:SetPoint("TOP", b, "BOTTOM", 0, -2)
    b.slotName:SetWidth(ICON + gap - 4)
    b.slotName:SetJustifyH("CENTER")
    b.itemName:Hide()
  end

  f.fillBtn = button(f, 120, 22, "Use Current Gear", function()
    local t = target()
    if t then Rl.captureWorn(t) end
  end)
  f.fillBtn:SetPoint("TOPRIGHT", -12, TOP - 34)
  f.fillBtn:SetScript("OnEnter", function(self)
    setColor(self.bg, C.btnHi)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("Use Current Gear")
    GameTooltip:AddLine("Set every slot to what you're wearing now.", 1, 1, 1)
    GameTooltip:AddLine("Right-click slots you don't want afterwards.", 1, 1, 1)
    GameTooltip:Show()
  end)
  f.fillBtn:SetScript("OnLeave", function(self) setColor(self.bg, C.btn) GameTooltip:Hide() end)
  f.clearBtn = button(f, 60, 22, "Clear", function()
    local t = target()
    if t then Rl.clearSlots(t) end
  end)
  f.clearBtn:SetPoint("RIGHT", f.fillBtn, "LEFT", -4, 0)
end

local function drawSlots()
  local f = UI.frame
  local t = target()
  local slots = t and (type(t) == "table" and Rl.ruleSlots(t) or Rl.slotsOf(t)) or {}
  local have = {}
  for _, e in ipairs(I.scan()) do
    have[e.key] = true
    have["id:" .. e.id] = true
  end
  for inv, b in pairs(f.slots) do
    local ref = slots[inv]
    local s = S.byId[inv]
    b.missing = false
    b.mark:SetText("")
    b.ench:SetText("")
    local slotText = S.name(inv)
    if ref and not ref.empty then
      b.icon:SetTexture(I.icon(I.refItem(ref)) or "Interface\\Icons\\INV_Misc_QuestionMark")
      b.icon:SetDesaturated(false)
      b.icon:SetAlpha(1)
      b.missing = not (have[ref.key] or have["id:" .. tostring(ref.id)])
      -- an item saved by id alone keeps the link once the client knows it
      if not ref.link then ref.link = I.linkOf(ref.id) end
      b.quality = qualityColor(ref)
      local n = I.plainName(ref)
      b.itemName:SetText(n or "Loading...")
      textColor(b.itemName, b.quality or C.muted)
      -- enchant (permanent), plus a temporary one if this is the worn item
      local ench = I.enchant(ref.link)
      local worn = I.invLink(inv)
      local temp = worn and I.key(worn) == ref.key and I.tempEnchant(inv)
      local bits = {}
      if ench then bits[#bits + 1] = ench end
      if temp then bits[#bits + 1] = temp end
      if #bits > 0 then
        b.ench:SetText(temp and not ench and "T" or "E")
        slotText = slotText .. " |cff1eff00\194\183 " .. table.concat(bits, ", ") .. "|r"
      end
    else
      b.icon:SetTexture(s.emptyTexture or "Interface\\PaperDoll\\UI-Backpack-EmptySlot")
      b.icon:SetDesaturated(true)
      b.icon:SetAlpha(ref and 0.8 or 0.3)
      if ref then b.mark:SetText("Empty") end
      if b.itemName then
        b.itemName:SetText(ref and "Empty" or "-")
        textColor(b.itemName, C.muted)
      end
    end
    b.slotName:SetText(slotText)
    local filled = ref and not ref.empty
    b.edgeColor = b.missing and (inBank(ref) and C.gold or C.red) or (filled and b.quality) or (ref and C.accent) or C.line
    if not filled then b.quality = nil end
    recolor(b.edges, b.edgeColor)
  end
end

----------------------------------------------------------------------
-- Status bar
----------------------------------------------------------------------
----------------------------------------------------------------------
-- Stats flyout, right of the window: the stats of the outfit being edited
-- (a set's items, or a rule's items on top of your active set; worn items
-- fill unmanaged slots) next to what you wear now. Item stats only, so
-- biome and other conditional bonuses aren't counted.
----------------------------------------------------------------------
local STATS_W, STAT_ROWS, STAT_PITCH = 262, 27, 16
local FIRST_STATS = { "ITEM_MOD_STRENGTH_SHORT", "ITEM_MOD_AGILITY_SHORT", "ITEM_MOD_STAMINA_SHORT",
  "ITEM_MOD_INTELLECT_SHORT", "ITEM_MOD_SPIRIT_SHORT", "RESISTANCE0_NAME" }
local FIRST_RANK   -- by stat name, filled on first use (names come from game globals)
local function firstRank(name)
  if not FIRST_RANK then
    FIRST_RANK = {}
    for i, k in ipairs(FIRST_STATS) do FIRST_RANK[UI.statName(k)] = i end
  end
  return FIRST_RANK[name] or 99
end

local function itemStats(link)
  if not link then return nil end
  local fn = (C_Item and C_Item.GetItemStats) or GetItemStats
  if not fn then return nil end
  local ok, t = pcall(fn, link)
  if ok and type(t) == "table" then return t end
end

-- Short names for stats whose game names are long or shared.
local STAT_SHORT = {
  ITEM_MOD_ATTACK_POWER_SHORT = "Attack Power",
  ITEM_MOD_RANGED_ATTACK_POWER_SHORT = "Ranged Attack Power",
  ITEM_MOD_FERAL_ATTACK_POWER_SHORT = "Feral Attack Power",
  ITEM_MOD_DAMAGE_PER_SECOND_SHORT = "Weapon DPS",
  ITEM_MOD_SPELL_POWER_SHORT = "Spell Power",
  ITEM_MOD_SPELL_HEALING_DONE_SHORT = "Healing",
  ITEM_MOD_MANA_REGENERATION_SHORT = "Mana per 5 sec",
  ITEM_MOD_HEALTH_REGEN_SHORT = "Health per 5 sec",
  ITEM_MOD_CRIT_RATING_SHORT = "Critical Strike",
  ITEM_MOD_HIT_RATING_SHORT = "Hit",
  RESISTANCE0_NAME = "Armor",
  RESISTANCE1_NAME = "Holy Resistance", RESISTANCE2_NAME = "Fire Resistance",
  RESISTANCE3_NAME = "Nature Resistance", RESISTANCE4_NAME = "Frost Resistance",
  RESISTANCE5_NAME = "Shadow Resistance", RESISTANCE6_NAME = "Arcane Resistance",
  ITEM_MOD_HOLY_RESISTANCE_SHORT = "Holy Resistance", ITEM_MOD_FIRE_RESISTANCE_SHORT = "Fire Resistance",
  ITEM_MOD_NATURE_RESISTANCE_SHORT = "Nature Resistance", ITEM_MOD_FROST_RESISTANCE_SHORT = "Frost Resistance",
  ITEM_MOD_SHADOW_RESISTANCE_SHORT = "Shadow Resistance", ITEM_MOD_ARCANE_RESISTANCE_SHORT = "Arcane Resistance",
}

-- 6 -> "6", 53.8833 -> "53.9"
function UI.statNum(v)
  if v == math.floor(v) then return tostring(v) end
  return string.format("%.1f", v)
end

local statNames = {}
function UI.statName(key)
  if statNames[key] then return statNames[key] end
  local n = STAT_SHORT[key]
  if not n then
    for _, g in ipairs({ key .. "_SHORT", key }) do
      local v = _G[g]
      if type(v) == "string" and v ~= "" and not v:find("%", 1, true) then n = v break end
    end
  end
  if not n then
    n = key:gsub("^ITEM_MOD_", ""):gsub("_SHORT$", ""):gsub("_", " "):lower():gsub("(%a)(%w*)", function(a, b) return a:upper() .. b end)
  end
  statNames[key] = n
  return n
end

-- inv -> link of what the outfit wears there (nil = nothing)
function UI.outfit(t)
  local out = {}
  local slots = t and (type(t) == "table" and Rl.ruleSlots(t) or Rl.slotsOf(t)) or {}
  local base = (t and type(t) == "table") and Rl.slotsOf(activeSetKey()) or {}
  for _, s in ipairs(S.LIST) do
    local ref = slots[s.id] or base[s.id]
    if ref then
      if not ref.empty then out[s.id] = ref.link or ("item:" .. ref.id) end
    else
      out[s.id] = I.invLink(s.id)
    end
  end
  return out
end

-- Totals by stat name. The game can report one stat under two keys (Nature
-- Resistance twice), so per item, keys with the same name count once.
function UI.sumStats(links)
  local total = {}
  for _, link in pairs(links) do
    local mine = {}
    for k, v in pairs(itemStats(link) or {}) do
      if type(v) == "number" then
        local n = UI.statName(k)
        if not mine[n] or v > mine[n] then mine[n] = v end
      end
    end
    for n, v in pairs(mine) do total[n] = (total[n] or 0) + v end
  end
  return total
end

-- The character sheet's stats. "now" reads the live character (as the game's
-- own sheet does); the outfit column adds the difference between the
-- outfit's items and what you wear. Values can be secret in combat: the last
-- clean reading is shown then.
local function num(v)
  if v == nil or (issecretvalue and issecretvalue(v)) or type(v) ~= "number" then return nil end
  return v
end
local function call(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c, d = pcall(fn, ...)
  if not ok then return nil end
  return a, b, c, d
end
local function sum(...)
  local t = 0
  for i = 1, select("#", ...) do
    local v = select(i, ...)
    if v ~= nil then
      v = num(v)
      if v == nil then return nil end
      t = t + v
    end
  end
  return t
end
local function unitStat(i) return function() return num((select(2, call(UnitStat, "player", i)))) end end
local function resist(i) return function() return num((select(2, call(UnitResistance, "player", i)))) end end
local function ratingPlus(cr, modFn)
  return function()
    local r = (GetCombatRatingBonus and cr) and call(GetCombatRatingBonus, cr) or 0
    return sum(r, call(modFn) or 0)
  end
end
local function bestSchool()
  local best
  for i = 2, 7 do
    local v = num(call(GetSpellBonusDamage, i))
    if v and (not best or v > best) then best = v end
  end
  return best
end
local function bestSpellCrit()
  local best
  for i = 2, 7 do
    local v = num(call(GetSpellCritChance, i))
    if v and (not best or v > best) then best = v end
  end
  return best or num(call(GetSpellCritChance))
end

-- Speed bonuses from an item's tooltip, cached per link: run = unconditional
-- run speed %, mount = mounted speed % (Carrot on a Stick, riding gloves,
-- Mithril Spurs, whose line is just its name).
local speedCache = {}
local MOUNT_ENCHANTS = { ["mithril spurs"] = 4 }
local function itemSpeeds(link)
  if not link then return 0, 0 end
  local c = speedCache[link]
  if c then return c[1], c[2] end
  local run, mount, read = 0, 0, false
  if C_TooltipInfo and C_TooltipInfo.GetHyperlink then
    local ok, data = pcall(C_TooltipInfo.GetHyperlink, link)
    if ok and type(data) == "table" and data.lines and #data.lines > 0 then
      read = true
      for _, l in ipairs(data.lines) do
        local t = type(l.leftText) == "string" and not (issecretvalue and issecretvalue(l.leftText)) and l.leftText:lower()
        if t then
          t = t:gsub("^enchanted: ", "")
          local pct = tonumber(t:match("(%d+)%%"))
          if MOUNT_ENCHANTS[t] then
            mount = math.max(mount, MOUNT_ENCHANTS[t])
          elseif t:find("mount") and pct then
            mount = math.max(mount, pct)
          elseif not t:find("swim") and not t:find("while") and not t:find(" in ") and t:find("speed") then
            local v = pct or ((t:find("minor speed") or t:find("cat's swiftness") or t:find("boar's speed")) and 8)
            if v and v > run then run = v end
          end
        end
      end
    end
  end
  if read then speedCache[link] = { run, mount } end
  return run, mount
end

-- Run speed bonuses don't stack (the biggest counts); mount speed items do.
local function outfitSpeeds(links)
  local run, mount = 0, 0
  for _, link in pairs(links) do
    local r, m = itemSpeeds(link)
    if r > run then run = r end
    mount = mount + m
  end
  return run, mount
end

-- Item stat keys (GetItemStats) that feed a sheet stat, matched by pattern.
-- Groups and rows follow the character sheet; pct = shown as a percentage.
UI.SHEET = {
  { "ATTRIBUTES", {
    { "Strength", unitStat(1), keys = { "^ITEM_MOD_STRENGTH" } },
    { "Agility", unitStat(2), keys = { "^ITEM_MOD_AGILITY" } },
    { "Stamina", unitStat(3), keys = { "^ITEM_MOD_STAMINA" } },
    { "Intellect", unitStat(4), keys = { "^ITEM_MOD_INTELLECT" } },
    { "Spirit", unitStat(5), keys = { "^ITEM_MOD_SPIRIT" } },
  } },
  { "MELEE", {
    { "Attack Power", function() return sum(call(UnitAttackPower, "player")) end, keys = { "^ITEM_MOD_ATTACK_POWER" } },
    { "Crit Chance", function() return num(call(GetCritChance)) end, pct = true, keys = { "^ITEM_MOD_CRIT_MELEE", "^ITEM_MOD_CRIT_RATING" } },
    { "Hit Chance", ratingPlus(CR_HIT_MELEE, GetHitModifier), pct = true, keys = { "^ITEM_MOD_HIT_MELEE", "^ITEM_MOD_HIT_RATING" } },
    { "Haste", function() return num(call(GetMeleeHaste)) end, pct = true, keys = { "^ITEM_MOD_HASTE_MELEE", "^ITEM_MOD_HASTE_RATING" } },
  } },
  { "RANGED", {
    { "Ranged Attack Power", function() return sum(call(UnitRangedAttackPower, "player")) end,
      keys = { "^ITEM_MOD_RANGED_ATTACK_POWER", "^ITEM_MOD_ATTACK_POWER" } },
    { "Ranged Crit", function() return num(call(GetRangedCritChance)) end, pct = true, keys = { "^ITEM_MOD_CRIT_RANGED", "^ITEM_MOD_CRIT_RATING" } },
    { "Ranged Haste", function() return sum(call(GetRangedHaste)) end, pct = true, keys = { "^ITEM_MOD_HASTE_RANGED" } },
  } },
  { "SPELL", {
    { "Spell Power", bestSchool, keys = { "^ITEM_MOD_SPELL_POWER", "^ITEM_MOD_SPELL_DAMAGE_DONE" } },
    { "Healing", function() return num(call(GetSpellBonusHealing)) end, keys = { "^ITEM_MOD_SPELL_HEALING_DONE", "^ITEM_MOD_SPELL_POWER" } },
    { "Spell Crit", bestSpellCrit, pct = true, keys = { "^ITEM_MOD_CRIT_SPELL", "^ITEM_MOD_SPELL_CRIT" } },
    { "Spell Hit", ratingPlus(CR_HIT_SPELL, GetSpellHitModifier), pct = true, keys = { "^ITEM_MOD_HIT_SPELL", "^ITEM_MOD_SPELL_HIT" } },
    { "Spell Haste", function() return num(call(UnitSpellHaste, "player")) end, pct = true, keys = { "^ITEM_MOD_HASTE_SPELL" } },
    { "Spell Penetration", function() return num(call(GetSpellPenetration)) end, keys = { "^ITEM_MOD_SPELL_PENETRATION" } },
    { "Mana Regen (5 sec)", function() local r = num(call(GetManaRegen)) return r and math.floor(r * 5 + 0.5) end,
      keys = { "^ITEM_MOD_MANA_REGENERATION", "^ITEM_MOD_POWER_REGEN0" } },
  } },
  { "DEFENSE", {
    { "Armor", function() return num((select(2, call(UnitArmor, "player")))) end, keys = { "^RESISTANCE0_NAME$", "^ITEM_MOD_EXTRA_ARMOR" } },
    { "Defense", function() return sum(call(UnitDefense or UnitDefenseSkill, "player")) end, keys = { "^ITEM_MOD_DEFENSE_SKILL" } },
    { "Dodge", function() return num(call(GetDodgeChance)) end, pct = true, keys = { "^ITEM_MOD_DODGE" } },
    { "Parry", function() return num(call(GetParryChance)) end, pct = true, keys = { "^ITEM_MOD_PARRY" } },
    { "Block", function() return num(call(GetBlockChance)) end, pct = true, keys = { "^ITEM_MOD_BLOCK_RATING", "^ITEM_MOD_BLOCK_CHANCE" } },
    { "Block Value", function() return num(call(GetShieldBlock)) end, keys = { "^ITEM_MOD_BLOCK_VALUE" } },
    { "Health Regen (5 sec)", function() local r = num(call(GetHealthRegen)) return r and math.floor(r * 5 + 0.5) end,
      keys = { "^ITEM_MOD_HEALTH_REGEN" } },
  } },
  { "MOVEMENT", {
    { "Movement Speed", function()
        local run = num((select(2, call(GetUnitSpeed, "player"))))
        return run and math.floor(run / 7 * 100 + 0.5)
      end, pct = true, whole = true,
      -- outfit: swap the worn run speed bonus for the outfit's
      extra = function(t)
        local a = outfitSpeeds(UI.outfit(t))
        local b = outfitSpeeds(UI.outfit(nil))
        return a - b
      end },
    { "Mounted Speed", function() return select(2, outfitSpeeds(UI.outfit(nil))) end, pct = true, whole = true,
      extra = function(t) return select(2, outfitSpeeds(UI.outfit(t))) - select(2, outfitSpeeds(UI.outfit(nil))) end },
  } },
  { "RESISTANCES", {
    { "Fire Resistance", resist(2), keys = { "^RESISTANCE2_NAME$", "^ITEM_MOD_FIRE_RESISTANCE" } },
    { "Nature Resistance", resist(3), keys = { "^RESISTANCE3_NAME$", "^ITEM_MOD_NATURE_RESISTANCE" } },
    { "Frost Resistance", resist(4), keys = { "^RESISTANCE4_NAME$", "^ITEM_MOD_FROST_RESISTANCE" } },
    { "Shadow Resistance", resist(5), keys = { "^RESISTANCE5_NAME$", "^ITEM_MOD_SHADOW_RESISTANCE" } },
    { "Arcane Resistance", resist(6), keys = { "^RESISTANCE6_NAME$", "^ITEM_MOD_ARCANE_RESISTANCE" } },
  } },
}

-- Raw key totals of item stats. One stat reported under two keys on the same
-- item (same display name) counts once.
function UI.sumRaw(links)
  local total = {}
  for _, link in pairs(links) do
    local pick = {}   -- display name -> { key, v }
    for k, v in pairs(itemStats(link) or {}) do
      if type(v) == "number" then
        local n = UI.statName(k)
        if not pick[n] or v > pick[n][2] then pick[n] = { k, v } end
      end
    end
    for _, kv in pairs(pick) do total[kv[1]] = (total[kv[1]] or 0) + kv[2] end
  end
  return total
end

local function keyMatches(row, key)
  for _, p in ipairs(row.keys or {}) do
    if key:find(p) then return true end
  end
  return false
end

local lastClean = {}

-- Rows to draw: { header = "MELEE" } or { name, now, outfit, pct }.
-- Rows that are 0 now and 0 in the outfit are left out. Item stats no sheet
-- row covers (weapon DPS and such) go under OTHER ITEM STATS.
function UI.sheetRows(t)
  local worn = UI.sumRaw(UI.outfit(nil))
  local mine = UI.sumRaw(UI.outfit(t))
  local delta, used = {}, {}
  for k, v in pairs(mine) do delta[k] = v end
  for k, v in pairs(worn) do delta[k] = (delta[k] or 0) - v end
  local out = {}
  for _, g in ipairs(UI.SHEET) do
    local rows = {}
    for _, r in ipairs(g[2]) do
      local now = r[2]()
      if now == nil then now = lastClean[r[1]] else lastClean[r[1]] = now end
      local d = 0
      for k, v in pairs(delta) do
        if keyMatches(r, k) then d = d + v used[k] = true end
      end
      for k in pairs(mine) do if keyMatches(r, k) then used[k] = true end end
      for k in pairs(worn) do if keyMatches(r, k) then used[k] = true end end
      if r.extra then d = d + (r.extra(t) or 0) end
      local outfit = now and (now + d) or nil
      if (now and now ~= 0) or d ~= 0 then
        rows[#rows + 1] = { name = r[1], now = now, outfit = outfit, change = d, pct = r.pct, whole = r.whole }
      end
    end
    if #rows > 0 then
      out[#out + 1] = { header = g[1] }
      for _, r in ipairs(rows) do out[#out + 1] = r end
    end
  end
  -- everything else the items carry
  local other = {}
  for k in pairs(mine) do if not used[k] then other[k] = true end end
  for k in pairs(worn) do if not used[k] then other[k] = true end end
  local keys = {}
  for k in pairs(other) do keys[#keys + 1] = k end
  table.sort(keys, function(a, b) return UI.statName(a) < UI.statName(b) end)
  if #keys > 0 then
    out[#out + 1] = { header = "OTHER ITEM STATS" }
    for _, k in ipairs(keys) do
      local n, m = worn[k] or 0, mine[k] or 0
      out[#out + 1] = { name = UI.statName(k), now = n, outfit = m, change = m - n }
    end
  end
  return out
end

local function fmtStat(v, pct, whole)
  if v == nil then return "?" end
  if pct and whole then return string.format("%d%%", v) end
  if pct then return string.format("%.2f%%", v) end
  return UI.statNum(v)
end

local function buildStats(f)
  local p = CreateFrame("Frame", nil, f)
  p:SetSize(STATS_W, H - 40)
  p:SetPoint("TOPLEFT", f, "TOPRIGHT", 2, -TITLE_H - 4)
  fill(p, C.bg)
  border(p, C.line)
  p:EnableMouse(true)
  p.offset = 0
  p.title = label(p, 10, C.accent)
  p.title:SetPoint("TOPLEFT", 10, -10)
  p.title:SetText("STATS")
  -- close: same as the Stats button
  p.close = CreateFrame("Button", nil, p)
  p.close:SetSize(18, 18)
  p.close:SetPoint("TOPRIGHT", -4, -4)
  p.close.text = label(p.close, 14, C.muted, "CENTER")
  p.close.text:SetPoint("CENTER", 0, 1)
  p.close.text:SetText("x")
  p.close:SetScript("OnClick", function() IS.db.ui.statsHidden = true UI:Refresh() end)
  p.close:SetScript("OnEnter", function(self)
    textColor(self.text, C.text)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Hide Stats")
    GameTooltip:AddLine("The Stats button at the bottom shows them again.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  p.close:SetScript("OnLeave", function(self) textColor(self.text, C.muted) GameTooltip:Hide() end)
  -- columns: stat, now (live, what you wear), change with the outfit
  local NOW_X, CHG_X, NUM_W = -62, -8, 54
  local function head(x, text)
    local h = label(p, 9, C.muted, "RIGHT")
    h:SetPoint("TOPRIGHT", x, -30)
    h:SetWidth(NUM_W)
    h:SetText(text)
    return h
  end
  p.hNow, p.hChg = head(NOW_X, "NOW"), head(CHG_X, "CHANGE")
  p.rows = {}
  local y0 = -44
  for i = 1, STAT_ROWS do
    local r = {}
    local y = y0 - (i - 1) * STAT_PITCH
    r.name = label(p, 11, C.text)
    r.name:SetPoint("TOPLEFT", 10, y)
    r.name:SetWidth(STATS_W - 18 + NOW_X - NUM_W)
    if r.name.SetWordWrap then r.name:SetWordWrap(false) end
    r.now = label(p, 11, C.muted, "RIGHT")
    r.now:SetPoint("TOPRIGHT", NOW_X, y)
    r.now:SetWidth(NUM_W)
    r.diff = label(p, 11, C.muted, "RIGHT")
    r.diff:SetPoint("TOPRIGHT", CHG_X, y)
    r.diff:SetWidth(NUM_W)
    p.rows[i] = r
  end
  p.empty = label(p, 11, C.muted)
  p.empty:SetPoint("TOPLEFT", 10, y0)
  p.empty:SetText("No stats to show.")
  p.more = label(p, 9, C.muted, "RIGHT")
  p.more:SetPoint("BOTTOMRIGHT", -10, 34)
  p.note = label(p, 9, C.muted)
  p.note:SetPoint("BOTTOMLEFT", 10, 8)
  p.note:SetWidth(STATS_W - 20)
  if p.note.SetWordWrap then p.note:SetWordWrap(true) end
  p.note:SetText("Now: your character as you are, from the game. Change: what this outfit's items add or lose; " ..
    "talents and conversions (Agility to crit) aren't estimated.")
  p:EnableMouseWheel(true)
  p:SetScript("OnMouseWheel", function(self, d)
    self.offset = math.max(0, (self.offset or 0) - d * 3)
    UI.drawStats()
  end)
  f.stats = p

  f.statsBtn = button(f, 56, 22, "Stats", function()
    IS.db.ui.statsHidden = not IS.db.ui.statsHidden
    UI:Refresh()
  end)
  f.statsBtn:SetPoint("RIGHT", f.clearBtn, "LEFT", -4, 0)
  f.statsBtn:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(IS.db.ui.statsHidden and "Show Stats" or "Hide Stats")
    GameTooltip:AddLine("The stats panel beside the window.", 1, 1, 1)
    GameTooltip:Show()
  end)
  f.statsBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Right of the window, or left of it when the right side has no room.
local function placeStats(f)
  local p = f.stats
  local right, screen = f.GetRight and f:GetRight(), UIParent and UIParent.GetRight and UIParent:GetRight()
  local scale = (f.GetScale and f:GetScale() or 1) / (UIParent and UIParent.GetScale and UIParent:GetScale() or 1)
  p:ClearAllPoints()
  if right and screen and (right + STATS_W + 4) * scale > screen then
    p:SetPoint("TOPRIGHT", f, "TOPLEFT", -2, -TITLE_H - 4)
  else
    p:SetPoint("TOPLEFT", f, "TOPRIGHT", 2, -TITLE_H - 4)
  end
end

local function drawStats()
  local f = UI.frame
  local shown = not IS.db.ui.statsHidden
  f.stats:SetShown(shown)
  textColor(f.statsBtn.text, shown and C.accent or C.text)
  if not shown then return end
  placeStats(f)
  local p = f.stats
  local list = UI.sheetRows(target())
  local max = math.max(0, #list - STAT_ROWS)
  if p.offset > max then p.offset = max end
  p.empty:SetShown(#list == 0)
  for i, r in ipairs(p.rows) do
    local e = list[i + p.offset]
    if e and e.header then
      r.name:SetText(e.header)
      textColor(r.name, C.accent)
      r.now:SetText("") r.diff:SetText("")
    elseif e then
      r.name:SetText(e.name)
      textColor(r.name, C.text)
      r.now:SetText(fmtStat(e.now, e.pct, e.whole))
      local d = e.change or 0
      local txt = ""
      if d > 0.005 then txt = "+" .. fmtStat(d, e.pct, e.whole) elseif d < -0.005 then txt = fmtStat(d, e.pct, e.whole) end
      r.diff:SetText(txt)
      textColor(r.diff, d > 0 and C.green or C.red)
    else
      r.name:SetText("") r.now:SetText("") r.diff:SetText("")
    end
  end
  p.more:SetText(#list > STAT_ROWS and ("Scroll for more (" .. (p.offset + 1) .. "-" ..
    math.min(#list, p.offset + STAT_ROWS) .. " of " .. #list .. ")") or "")
end
UI.drawStats = drawStats

local function buildStatus(f)
  local bar = CreateFrame("Frame", nil, f)
  bar:SetPoint("BOTTOMLEFT", 1, 1)
  bar:SetPoint("BOTTOMRIGHT", -1, 1)
  bar:SetHeight(24)
  fill(bar, C.panel)
  f.statusBar = bar
  f.status = label(bar, 11, C.text)
  f.status:SetPoint("LEFT", 10, 0)
  f.status:SetPoint("RIGHT", -160, 0)
  f.statusRight = label(bar, 11, C.muted, "RIGHT")
  f.statusRight:SetPoint("RIGHT", -28, 0)   -- clear of the scale grip
  -- the selected rule applies but its gear isn't on: say why, with a fix
  f.whyBtn = button(bar, 124, 18, "", function()
    local r = selRule()
    local why, other = nil, nil
    if r then why, other = IS.Engine.blocked(r) end
    if why == "hand" then IS.Engine.clearHand(r)
    elseif why == "rule" and other.naked then Rl.setNaked(false)
    elseif why == "rule" and other.outfitWorn then Rl.wear(nil)
    elseif why == "rule" then Rl.moveAbove(r.id, other.id) end
  end)
  f.whyBtn:SetPoint("RIGHT", -28, 0)
  f.whyBtn:Hide()
end

-- "Trinket 2", "Head and Neck", "Head, Neck and 3 more"
local function slotNames(slots)
  local n = {}
  for i = 1, math.min(#slots, 2) do n[i] = S.name(slots[i]) end
  if #slots > 2 then return table.concat(n, ", ") .. " and " .. (#slots - 2) .. " more" end
  return table.concat(n, " and ")
end

-- The selected rule applies but doesn't get to dress you. Returns true if shown.
local function drawWhy()
  local f, r = UI.frame, selRule()
  local why, other, slots
  if r then why, other, slots = IS.Engine.blocked(r) end
  f.whyBtn:SetShown(why ~= nil)
  f.statusRight:SetShown(why == nil)
  if not why then return false end
  if why == "hand" then
    f.status:SetText("|cffffd133You changed " .. slotNames(slots) .. " by hand, so this rule leaves it alone.|r")
    f.whyBtn.text:SetText("Use Rule's Gear")
  elseif other.naked then
    f.status:SetText("|cffffd133Birthday Suit is on, so " .. slotNames(slots) .. " stays off.|r")
    f.whyBtn.text:SetText("Dress Up")
  elseif other.outfitWorn then
    f.status:SetText("|cffffd133The outfit you put on by hand keeps " .. slotNames(slots) .. ".|r")
    f.whyBtn.text:SetText("Take Outfit Off")
  else
    f.status:SetText("|cffffd133Active, but " .. other.name .. " is higher in the list and keeps " .. slotNames(slots) .. ".|r")
    f.whyBtn.text:SetText("Move Above It")
  end
  return true
end

local function drawStatus()
  local f = UI.frame
  local names = {}
  for _, r in ipairs(IS.Engine.active or {}) do names[#names + 1] = r.name end
  if #names > 0 then
    f.status:SetText("|cff66d973Active Rules:|r " .. table.concat(names, ", "))
  else
    f.status:SetText("|cff9999a6No rule applies here. Wearing " .. IS:Set().name .. ".|r")
  end
  local missing = 0
  for _ in pairs(IS.Engine.missing or {}) do missing = missing + 1 end
  local right = {}
  if (IS.Engine.held or 0) > 0 then right[#right + 1] = "|cffffd133" .. IS.Engine.held .. " After Combat|r" end
  if missing > 0 then right[#right + 1] = "|cfff26666" .. missing .. " Missing|r" end
  f.statusRight:SetText(table.concat(right, "  "))
  f.pauseBtn.text:SetText(IS.char.paused and "Paused" or "Running")
  f.pauseBtn.color = IS.char.paused and C.red or C.green
  textColor(f.pauseBtn.text, f.pauseBtn.color)
  local naked = Rl.isNaked()
  f.nakedBtn.text:SetText(naked and "Dress Up" or "Birthday Suit")
  f.nakedBtn.color = naked and C.gold or C.text
  textColor(f.nakedBtn.text, f.nakedBtn.color)
  drawWhy()
end

----------------------------------------------------------------------
-- Window
----------------------------------------------------------------------
function UI:Build()
  if self.frame then return self.frame end
  local f = CreateFrame("Frame", "GearSwapperPlusFrame", UIParent)
  self.frame = f
  f:SetSize(W, H)
  -- the game panels' layer (character sheet, bags, spellbook), not above it:
  -- whichever window you clicked or dragged last is on top
  f:SetFrameStrata("MEDIUM")
  if f.SetToplevel then f:SetToplevel(true) end
  f:HookScript("OnShow", function(self) if self.Raise then self:Raise() end end)
  f:HookScript("OnMouseDown", function(self) if self.Raise then self:Raise() end end)
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  fill(f, C.bg)
  border(f, C.line)
  -- scale before position: the saved position is in scaled units
  local sc = tonumber(IS.db.ui.scale)
  if sc and sc >= UI.SCALE_MIN and sc <= UI.SCALE_MAX then f:SetScale(sc) end
  local pos = IS.db.ui.pos
  if pos then f:SetPoint(pos[1], UIParent, pos[4] or pos[1], pos[2], pos[3]) else f:SetPoint("CENTER") end

  local tb = CreateFrame("Frame", nil, f)
  tb:SetPoint("TOPLEFT", 1, -1)
  tb:SetPoint("TOPRIGHT", -1, -1)
  tb:SetHeight(TITLE_H)
  fill(tb, C.panel)
  tb:EnableMouse(true)
  tb:RegisterForDrag("LeftButton")
  tb:SetScript("OnDragStart", function() if f.Raise then f:Raise() end f:StartMoving() end)
  tb:SetScript("OnMouseDown", function() if f.Raise then f:Raise() end end)
  tb:SetScript("OnDragStop", function()
    f:StopMovingOrSizing()
    local p, _, rp, x, y = f:GetPoint()
    IS.db.ui.pos = { p, x, y, rp }
    if f.stats and f.stats:IsShown() then placeStats(f) end
  end)
  local title = label(tb, 13, C.accent)
  title:SetPoint("LEFT", 10, 0)
  title:SetText("GearSwapper+")
  local ver = label(tb, 10, C.muted)
  ver:SetPoint("LEFT", title, "RIGHT", 6, -1)
  ver:SetText("v" .. IS.version)

  local close = button(tb, 22, 20, "x", function() f:Hide() end)
  close:SetPoint("RIGHT", -3, 0)
  close:HookScript("OnEnter", function(self) textColor(self.text, C.red) end)
  close:HookScript("OnLeave", function(self) textColor(self.text, C.text) end)
  f.pauseBtn = button(tb, 70, 20, "", function() IS:SetPaused(not IS.char.paused) end)
  f.pauseBtn:SetPoint("RIGHT", close, "LEFT", -6, 0)
  f.optionsBtn = button(tb, 70, 20, "Options", function(self) UI.optionsMenu(self) end)
  f.optionsBtn:SetPoint("RIGHT", f.pauseBtn, "LEFT", -6, 0)
  -- Birthday Suit: one click takes off everything that can lose durability, another puts it back
  f.nakedBtn = button(tb, 100, 20, "Birthday Suit", function() Rl.setNaked(not Rl.isNaked()) end)
  f.nakedBtn:SetPoint("RIGHT", f.optionsBtn, "LEFT", -6, 0)
  f.nakedBtn:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    if Rl.isNaked() then
      GameTooltip:AddLine("Dress Up")
      GameTooltip:AddLine("Put your gear back on: your talent set and the rules that apply.", 1, 1, 1, true)
    else
      GameTooltip:AddLine("Birthday Suit")
      GameTooltip:AddLine("Take off everything that can lose durability, so dying costs no repairs. Click again to dress up.", 1, 1, 1, true)
      GameTooltip:AddLine("Neck, rings, trinkets, shirt and tabard stay on. Needs free bag space. Armor waits until combat ends.", 0.6, 0.62, 0.66, true)
    end
    GameTooltip:Show()
  end)
  f.nakedBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)

  buildList(f)
  buildHeader(f)
  buildConditions(f)
  buildSlots(f)
  buildStatus(f)
  buildStats(f)
  UI.scaleGrip(f)

  f:SetScript("OnShow", function() UI:Refresh() end)
  f:SetScript("OnHide", function() UI.closeMenu() end)
  if UISpecialFrames then table.insert(UISpecialFrames, "GearSwapperPlusFrame") end
  f:Hide()

  -- item data the client loads later (names, quality): redraw once, shortly after
  local ev = CreateFrame("Frame")
  pcall(ev.RegisterEvent, ev, "GET_ITEM_INFO_RECEIVED")
  ev:SetScript("OnEvent", function()
    if UI.itemTimer or not f:IsShown() then return end
    UI.itemTimer = true
    C_Timer.After(0.2, function() UI.itemTimer = false UI:Refresh() end)
  end)

  IS:On("RULES", function() UI:Refresh() end)
  IS:On("BASE", function() UI:Refresh() end)
  IS:On("STATE", function() UI:Refresh() end)
  IS:On("BANK", function() if UI.frame and UI.frame:IsShown() then UI:Refresh() end end)
  return f
end

function UI:Refresh()
  local f = self.frame
  if not f or not f:IsShown() then return end
  if not isSet(UI.sel) and not isOutfit(UI.sel) and not selRule() then UI.sel = activeSetKey() end
  if isSet(UI.sel) and Rl.setGroup(UI.sel) > IS.Specs.count() then UI.sel = activeSetKey() end
  if isOutfit(UI.sel) and not outfitOf(UI.sel) then UI.sel = activeSetKey() end
  local rule = selRule()
  local outfit = isOutfit(UI.sel) and outfitOf(UI.sel)
  local isBase = rule == nil and not outfit

  local icon = Rl.iconOf(target())
  f.iconBtn.tex:SetTexture(icon or "Interface\\PaperDoll\\UI-Backpack-EmptySlot")
  f.iconBtn.tex:SetAlpha(icon and 1 or 0.4)
  f.baseTitle:SetShown(isBase)
  f.baseHelp:SetShown(isBase)
  f.captureBtn:SetShown(isBase)
  f.outfitHelp:SetShown(outfit and true or false)
  f.wearBtn:SetShown(outfit and true or false)
  f.enabledBtn:SetShown(rule ~= nil)
  f.allBtn:SetShown(rule ~= nil)
  f.anyBtn:SetShown(rule ~= nil)
  f.whenHint:SetShown(rule ~= nil)
  f.outfitBtn:SetShown(rule ~= nil)
  f.whenLabel:SetShown(rule ~= nil)
  f.alsoLabel:SetShown(rule ~= nil)
  f.trackBtn:SetShown(rule ~= nil)
  f.askBtn:SetShown(rule ~= nil)
  if outfit then
    if not f.nameBox:HasFocus() then f.nameBox:SetText(outfit.name) end
    local wearing = IS.char.wearing == outfit.id
    f.wearBtn.text:SetText(wearing and "Take Off" or "Wear Now")
    f.wearBtn.color = wearing and C.gold or C.text
    textColor(f.wearBtn.text, f.wearBtn.color)
  end
  if isBase then
    local g = Rl.setGroup(UI.sel)
    if not f.nameBox:HasFocus() then f.nameBox:SetText(setOf(UI.sel).name) end
    f.baseTitle:SetText(IS.Specs.label(g) .. (g == IS.Specs.active() and " (Active)" or ""))
  end
  if rule then
    if not f.nameBox:HasFocus() then f.nameBox:SetText(rule.name) end
    local on = rule.enabled ~= false
    f.enabledBtn.text:SetText(on and "Enabled" or "Disabled")
    f.enabledBtn.color = on and C.green or C.red
    textColor(f.enabledBtn.text, f.enabledBtn.color)
    for b, on in pairs({ [f.allBtn] = rule.match ~= "any", [f.anyBtn] = rule.match == "any" }) do
      b.picked = on
      b.color = on and C.accent or C.muted
      textColor(b.text, b.color)
      recolor(b.edges, on and C.accent or C.line)
      setColor(b.bg, on and C.btnHi or C.btn)
    end
    local o = rule.outfit and Rl.getOutfit(rule.outfit)
    f.outfitBtn.text:SetText(o and ("Outfit: " .. o.name) or "Outfit: None")
    textColor(f.outfitBtn.text, o and C.text or C.muted)
    local tr = rule.tracking
    f.trackBtn.text:SetText(tr and ("Tracking: " .. IS.Tracking.name(tr)) or "Tracking: No Change")
    textColor(f.trackBtn.text, tr and C.text or C.muted)
    f.askBtn.text:SetText(rule.ask and "Ask First: On" or "Ask First: Off")
    f.askBtn.color = rule.ask and C.gold or C.muted
    textColor(f.askBtn.text, f.askBtn.color)
  end

  drawList()
  drawConditions(rule)
  drawSlots()
  drawHere()
  drawStatus()
  drawStats()
end

function UI:Open()
  self:Build():Show()
end

----------------------------------------------------------------------
-- Icon picker: the icons of the target's own items, then a few common ones.
----------------------------------------------------------------------
-- Icon groups: the game's own icons, grouped like Raid-Helper's emote sets
-- (general, raid markers, roles, classes, specs), magic schools, and
-- Raid-Helper's General emotes (Art/RaidHelper, with permission).
UI.ICON_GROUPS = {
  { "General", {
    { "Interface\\Icons\\INV_Misc_Gear_01", "Gear" },
    { "Interface\\RaidFrame\\ReadyCheck-Ready", "Ready" },
    { "Interface\\RaidFrame\\ReadyCheck-NotReady", "Not Ready" },
    { "Interface\\RaidFrame\\ReadyCheck-Waiting", "Tentative" },
    { "Interface\\Icons\\Ability_Mount_RidingHorse", "Mount" },
    { "Interface\\Icons\\INV_Misc_Fish_02", "Fishing" },
    { "Interface\\Icons\\INV_Misc_Flower_02", "Herbs" },
    { "Interface\\Icons\\INV_Pick_02", "Mining" },
    { "Interface\\Icons\\INV_Misc_Pelt_Wolf_01", "Skinning" },
    { "Interface\\Icons\\Ability_Hunter_SniperShot", "PvP" },
  } },
  -- Raid-Helper's General emotes, used with Raid-Helper's permission
  { "Raid-Helper", {
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Accepted", "Accepted" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Maybe", "Maybe" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Declined", "Declined" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Tentative", "Tentative" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Late", "Late" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Bench", "Bench" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Absence", "Absence" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Yes", "Yes" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\No", "No" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Leader", "Leader" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\SignUps", "Sign-Ups" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Date", "Date" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Time", "Time" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Countdown", "Countdown" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Tank", "Tank" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Healer", "Healer" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Support", "Support" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Dps", "DPS" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Melee", "Melee" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Ranged", "Ranged" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Mage", "Caster" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Artillery", "Artillery" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Special", "Special" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Red", "Red Star" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Blue", "Blue Star" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Green", "Green Star" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Yellow", "Yellow Star" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Pink", "Pink Star" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\White", "White Star" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Grey", "Grey Star" },
    { "Interface\\AddOns\\GearSwapperPlus\\Art\\RaidHelper\\Black", "Black Star" },
  } },
  { "Raid Markers", {
    { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1", "Star" },
    { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_2", "Circle" },
    { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_3", "Diamond" },
    { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_4", "Triangle" },
    { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_5", "Moon" },
    { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_6", "Square" },
    { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_7", "Cross" },
    { "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8", "Skull" },
  } },
  { "Roles", {
    { "Interface\\Icons\\INV_Shield_06", "Tank" },
    { "Interface\\Icons\\Spell_Holy_FlashHeal", "Healer" },
    { "Interface\\Icons\\INV_Sword_04", "Melee" },
    { "Interface\\Icons\\INV_Weapon_Bow_07", "Ranged" },
    { "Interface\\Icons\\Spell_Fire_FlameBolt", "Caster" },
  } },
  { "Classes", {
    { "Interface\\Icons\\ClassIcon_Warrior", "Warrior" },
    { "Interface\\Icons\\ClassIcon_Paladin", "Paladin" },
    { "Interface\\Icons\\ClassIcon_Hunter", "Hunter" },
    { "Interface\\Icons\\ClassIcon_Rogue", "Rogue" },
    { "Interface\\Icons\\ClassIcon_Priest", "Priest" },
    { "Interface\\Icons\\ClassIcon_Shaman", "Shaman" },
    { "Interface\\Icons\\ClassIcon_Mage", "Mage" },
    { "Interface\\Icons\\ClassIcon_Warlock", "Warlock" },
    { "Interface\\Icons\\ClassIcon_Druid", "Druid" },
  } },
  { "Specs", {
    { "Interface\\Icons\\Ability_Warrior_SavageBlow", "Arms" },
    { "Interface\\Icons\\Ability_Warrior_InnerRage", "Fury" },
    { "Interface\\Icons\\Ability_Warrior_DefensiveStance", "Protection Warrior" },
    { "Interface\\Icons\\Spell_Holy_HolyBolt", "Holy Paladin" },
    { "Interface\\Icons\\Spell_Holy_DevotionAura", "Protection Paladin" },
    { "Interface\\Icons\\Spell_Holy_AuraOfLight", "Retribution" },
    { "Interface\\Icons\\Ability_Hunter_BeastTaming", "Beast Mastery" },
    { "Interface\\Icons\\Ability_Marksmanship", "Marksmanship" },
    { "Interface\\Icons\\Ability_Hunter_SwiftStrike", "Survival" },
    { "Interface\\Icons\\Ability_Rogue_Eviscerate", "Assassination" },
    { "Interface\\Icons\\Ability_BackStab", "Combat" },
    { "Interface\\Icons\\Ability_Stealth", "Subtlety" },
    { "Interface\\Icons\\Spell_Holy_WordFortitude", "Discipline" },
    { "Interface\\Icons\\Spell_Holy_GreaterHeal", "Holy Priest" },
    { "Interface\\Icons\\Spell_Shadow_ShadowWordPain", "Shadow" },
    { "Interface\\Icons\\Spell_Nature_Lightning", "Elemental" },
    { "Interface\\Icons\\Spell_Nature_LightningShield", "Enhancement" },
    { "Interface\\Icons\\Spell_Nature_MagicImmunity", "Restoration Shaman" },
    { "Interface\\Icons\\Spell_Holy_MagicalSentry", "Arcane" },
    { "Interface\\Icons\\Spell_Fire_FireBolt02", "Fire" },
    { "Interface\\Icons\\Spell_Frost_FrostBolt02", "Frost" },
    { "Interface\\Icons\\Spell_Shadow_DeathCoil", "Affliction" },
    { "Interface\\Icons\\Spell_Shadow_Metamorphosis", "Demonology" },
    { "Interface\\Icons\\Spell_Shadow_RainOfFire", "Destruction" },
    { "Interface\\Icons\\Spell_Nature_StarFall", "Balance" },
    { "Interface\\Icons\\Ability_Druid_CatForm", "Feral Cat" },
    { "Interface\\Icons\\Ability_Racial_BearForm", "Feral Bear" },
    { "Interface\\Icons\\Spell_Nature_HealingTouch", "Restoration Druid" },
  } },
  { "Schools", {
    { "Interface\\Icons\\Spell_Fire_Fire", "Fire" },
    { "Interface\\Icons\\Spell_Frost_FrostShock", "Frost" },
    { "Interface\\Icons\\Spell_Nature_Regeneration", "Nature" },
    { "Interface\\Icons\\Spell_Shadow_ShadowBolt", "Shadow" },
    { "Interface\\Icons\\Spell_Arcane_StarFire", "Arcane" },
  } },
}

function UI.iconMenu(anchor, t)
  local obj = Rl.objOf(t)
  if not obj then return end
  local opts = { { title = true, text = "Choose Icon" },
    { value = "#default", text = "First Item's Icon", checked = obj.icon == nil } }
  local slots = type(t) == "table" and Rl.ruleSlots(t) or Rl.slotsOf(t)
  local seen = {}
  local items = {}
  for _, sl in ipairs(S.LIST) do
    local ref = slots[sl.id]
    if ref and not ref.empty then
      local icon = I.icon(ref.link or ref.id)
      if icon and not seen[icon] then
        seen[icon] = true
        items[#items + 1] = { value = icon, text = "|T" .. icon .. ":16:16|t  " .. (I.plainName(ref) or S.name(sl.id)),
                              checked = obj.icon == icon }
      end
    end
  end
  if #items > 0 then
    opts[#opts + 1] = { title = true, text = "From Its Items" }
    for _, o in ipairs(items) do opts[#opts + 1] = o end
  end
  for _, g in ipairs(UI.ICON_GROUPS) do
    opts[#opts + 1] = { title = true, text = g[1] }
    for _, c in ipairs(g[2]) do
      opts[#opts + 1] = { value = c[1], text = "|T" .. c[1] .. ":16:16|t  " .. c[2], checked = obj.icon == c[1] }
    end
  end
  UI.openMenu(anchor, opts, function(v) Rl.setIcon(t, v ~= "#default" and v or nil) end)
end

----------------------------------------------------------------------
-- Scale grip (as in PineappleExpressLoot): drag the bottom-right corner to
-- make the whole window bigger or smaller; the layout scales with it, so
-- nothing reflows. Right-click: normal size. Saved in GearSwapperPlusDB.ui.scale.
----------------------------------------------------------------------
UI.SCALE_MIN, UI.SCALE_MAX = 0.6, 1.6

local function savePos(f)
  local left, top = tonumber(f:GetLeft()), tonumber(f:GetTop())
  if left and top then IS.db.ui.pos = { "TOPLEFT", left, top, "BOTTOMLEFT" } end
  IS.db.ui.scale = tonumber(f:GetScale()) or 1
end

function UI.scaleGrip(f)
  local g = CreateFrame("Button", nil, f)
  g:SetSize(20, 20)
  g:SetPoint("BOTTOMRIGHT", -2, 2)
  g:SetFrameLevel((tonumber(f:GetFrameLevel()) or 1) + 20)
  g.dots = {}
  for _, d in ipairs({ { 14, 4 }, { 9, 9 }, { 14, 9 }, { 4, 14 }, { 9, 14 }, { 14, 14 } }) do
    local t = g:CreateTexture(nil, "OVERLAY")
    t:SetSize(3, 3)
    t:SetPoint("TOPLEFT", d[1], -d[2])
    setColor(t, C.muted)
    g.dots[#g.dots + 1] = t
  end
  local function tint(c) for _, t in ipairs(g.dots) do setColor(t, c) end end
  g:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  g:SetScript("OnEnter", function(self)
    tint(C.gold)
    GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
    GameTooltip:AddLine("Resize")
    GameTooltip:AddLine("Drag to make the window bigger or smaller.", 1, 1, 1)
    GameTooltip:AddLine("Right-Click: Normal Size", 0.6, 0.62, 0.66)
    GameTooltip:Show()
  end)
  g:SetScript("OnLeave", function() tint(C.muted) GameTooltip:Hide() end)
  g:SetScript("OnMouseDown", function(self, btn)
    if btn ~= "LeftButton" or not GetCursorPosition then return end
    local s, left, top = tonumber(f:GetScale()) or 1, tonumber(f:GetLeft()), tonumber(f:GetTop())
    if not (left and top) then return end
    UI.closeMenu()
    -- work in the parent's units, where the frame's size is size * scale
    local pe = (tonumber(f:GetEffectiveScale()) or s) / s
    local cx = GetCursorPosition() / pe
    self.drag = { s = s, left = left * s, top = top * s, dist = math.max(cx - left * s, 40), pe = pe }
    self:SetScript("OnUpdate", function()
      local d = self.drag
      if not d then return end
      local ns = d.s * (GetCursorPosition() / d.pe - d.left) / d.dist
      ns = math.max(UI.SCALE_MIN, math.min(UI.SCALE_MAX, ns))
      f:SetScale(ns)
      f:ClearAllPoints()
      f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", d.left / ns, d.top / ns)
    end)
  end)
  g:SetScript("OnMouseUp", function(self, btn)
    self:SetScript("OnUpdate", nil)
    self.drag = nil
    if btn == "RightButton" then
      local s, left, top = tonumber(f:GetScale()) or 1, tonumber(f:GetLeft()), tonumber(f:GetTop())
      f:SetScale(1)
      if left and top then
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * s, top * s)
      end
    end
    savePos(f)
  end)
  f.scaleGrip = g
  return g
end

function UI:Toggle()
  local f = self:Build()
  if f:IsShown() then f:Hide() else f:Show() end
end
