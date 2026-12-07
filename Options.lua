local _, Addon = ...
local panel = CreateFrame("Frame", "RangeColorPlusOptionsPanel")
panel.name = "RangeColorPlus"

local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 16, -16)
title:SetText("RangeColorPlus")

local subtitle = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
subtitle:SetText("Customize out-of-range action button colors.")

local color = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
color:SetSize(150, 24)
color:SetPoint("TOPLEFT", 16, -72)
color:SetText("Choose Color")

local swatch = panel:CreateTexture(nil, "ARTWORK")
swatch:SetSize(24, 24)
swatch:SetPoint("LEFT", color, "RIGHT", 12, 0)
local hex = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
hex:SetPoint("LEFT", swatch, "RIGHT", 8, 0)

local slider = CreateFrame("Slider", nil, panel, "OptionsSliderTemplate")
slider:SetPoint("TOPLEFT", 16, -142)
slider:SetSize(220, 16)
slider:SetMinMaxValues(0, 100)
slider:SetValueStep(1)
slider:SetObeyStepOnDrag(true)

local opacity = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
opacity:SetPoint("BOTTOMLEFT", slider, "TOPLEFT", 0, 6)

local previewLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
previewLabel:SetPoint("TOPLEFT", 16, -190)
previewLabel:SetText("Color preview")
local preview = panel:CreateTexture(nil, "ARTWORK")
preview:SetSize(40, 40)
preview:SetPoint("TOPLEFT", previewLabel, "BOTTOMLEFT", 0, -8)
preview:SetTexture("Interface\\Icons\\Ability_Warrior_Charge")

local refreshing = false
function Addon.RefreshOptions()
    local db = RANGECOLORPLUS
    if not db then
        return
    end
    refreshing = true
    slider:SetValue(db.a * 100)
    opacity:SetText(string.format("Opacity: %d%%", math.floor(db.a * 100 + 0.5)))
    swatch:SetColorTexture(db.r, db.g, db.b, 1)
    hex:SetText(string.format("#%02X%02X%02X", math.floor(db.r * 255 + 0.5), math.floor(db.g * 255 + 0.5), math.floor(db.b * 255 + 0.5)))
    preview:SetVertexColor(db.r, db.g, db.b, db.a)
    refreshing = false
end

slider:SetScript("OnValueChanged", function(_, value)
    if not refreshing and RANGECOLORPLUS then
        local db = RANGECOLORPLUS
        Addon.SetColor(db.r, db.g, db.b, value / 100)
    end
end)

color:SetScript("OnClick", function()
    local db = RANGECOLORPLUS
    local old = { r = db.r, g = db.g, b = db.b, a = db.a }
    local function Changed()
        local r, g, b = ColorPickerFrame:GetColorRGB()
        Addon.SetColor(r, g, b, db.a)
    end
    local function Cancelled()
        Addon.SetColor(old.r, old.g, old.b, old.a)
    end
    if ColorPickerFrame.SetupColorPickerAndShow then
        ColorPickerFrame:SetupColorPickerAndShow({
            r = old.r,
            g = old.g,
            b = old.b,
            hasOpacity = false,
            swatchFunc = Changed,
            cancelFunc = Cancelled,
        })
    else
        ColorPickerFrame.hasOpacity = false
        ColorPickerFrame.previousValues = old
        ColorPickerFrame.func = Changed
        ColorPickerFrame.cancelFunc = Cancelled
        ColorPickerFrame:SetColorRGB(old.r, old.g, old.b)
        ColorPickerFrame:Show()
    end
end)

local defaults = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
defaults:SetSize(96, 24)
defaults:SetPoint("BOTTOMLEFT", 16, 8)
defaults:SetText("Defaults")
defaults:SetScript("OnClick", Addon.ResetColor)
panel:SetScript("OnShow", Addon.RefreshOptions)

local category
if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
    category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
    Settings.RegisterAddOnCategory(category)
elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
end

function Addon.OpenOptions()
    if category and Settings.OpenToCategory then
        Settings.OpenToCategory(category:GetID())
    elseif InterfaceOptionsFrame_OpenToCategory then
        InterfaceOptionsFrame_OpenToCategory(panel)
        InterfaceOptionsFrame_OpenToCategory(panel)
    end
end
