-- UI/Options.lua: an entry in the game's Options > AddOns list with a button
-- that opens the addon's own window (/gsw).
local _, IS = ...
IS = IS or {}

local O = {}
IS.OptionsPanel = O

function O.open()
  if SettingsPanel and SettingsPanel:IsShown() then
    if HideUIPanel then HideUIPanel(SettingsPanel) else SettingsPanel:Hide() end
  elseif InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then
    if HideUIPanel then HideUIPanel(InterfaceOptionsFrame) else InterfaceOptionsFrame:Hide() end
  end
  IS.UI:Open()
end

function O.register()
  if O.registered then return end
  local f = CreateFrame("Frame", "GearSwapperPlusOptionsPanel")
  f.name = "GearSwapper+"
  local logo = f:CreateTexture(nil, "ARTWORK")
  logo:SetTexture("Interface\\AddOns\\GearSwapperPlus\\Art\\logo")
  logo:SetSize(48, 48)
  logo:SetPoint("TOPLEFT", 16, -16)
  local title = f:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, -6)
  title:SetText("GearSwapper+")
  local sub = f:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
  sub:SetText("Version " .. IS.version .. ". All settings are in the addon's own window.")
  local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  b:SetSize(180, 26)
  b:SetPoint("TOPLEFT", logo, "BOTTOMLEFT", 0, -16)
  b:SetText("Open GearSwapper+")
  b:SetScript("OnClick", O.open)
  local hint = f:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  hint:SetPoint("LEFT", b, "RIGHT", 10, 0)
  hint:SetText("Or type /gsw.")
  if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
    Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(f, f.name))
  elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(f)
  else
    return
  end
  O.registered = true
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() pcall(O.register) end)
