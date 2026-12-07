local ADDON_NAME, Addon = ...
local activeButtons = setmetatable({}, { __mode = "k" })
local defaults = { r = 0.85, g = 0, b = 0, a = 1 }

-- Blizzard shares its range indicator with pet buttons. Only numeric
-- player action slots qualify; explicitly exclude pet and stance templates.
local function IsPlayerActionButton(button)
    if not button or button:IsForbidden() or not button.icon then
        return false
    end
    if button.PetActionButtonMixin_OnLoad or button.StanceButtonMixin_OnLoad then
        return false
    end
    local name = button:GetName()
    if name and (name:match("^PetActionButton") or name:match("^StanceButton") or name:match("^ShapeshiftButton")) then
        return false
    end
    local action = button.action
    if issecretvalue and issecretvalue(action) then
        return false
    end
    return type(action) == "number" and action > 0
end

local function Clamp(value, fallback)
    return math.max(0, math.min(1, tonumber(value) or fallback))
end

function Addon.SetColor(r, g, b, a)
    local db = RANGECOLORPLUS
    db.r, db.g, db.b, db.a = Clamp(r, defaults.r), Clamp(g, defaults.g), Clamp(b, defaults.b), Clamp(a, defaults.a)
    for button in pairs(activeButtons) do
        if IsPlayerActionButton(button) then
            button.icon:SetVertexColor(db.r, db.g, db.b, db.a)
        end
    end
    if Addon.RefreshOptions then
        Addon.RefreshOptions()
    end
end

function Addon.ResetColor()
    Addon.SetColor(defaults.r, defaults.g, defaults.b, defaults.a)
end

local function RestoreDefaultColor(button)
    if not button or not button.icon then
        return
    end
    local isUsable = C_ActionBar and C_ActionBar.IsUsableAction or IsUsableAction
    if not isUsable or not button.action then
        return
    end
    local usable, noMana = isUsable(button.action)
    if issecretvalue and (issecretvalue(usable) or issecretvalue(noMana)) then
        return
    end
    if usable then
        button.icon:SetVertexColor(1, 1, 1, 1)
    elseif noMana then
        button.icon:SetVertexColor(0.5, 0.5, 1, 1)
    else
        button.icon:SetVertexColor(0.4, 0.4, 0.4, 1)
    end
end

local function ApplyColor(button, outOfRange)
    if not IsPlayerActionButton(button) then
        return
    end

    if outOfRange then
        button.icon:SetVertexColor(RANGECOLORPLUS.r, RANGECOLORPLUS.g, RANGECOLORPLUS.b, RANGECOLORPLUS.a)
        button.__RangeColorPlus_OutOfRange = true
        activeButtons[button] = true
    else
        if button.__RangeColorPlus_OutOfRange then
            RestoreDefaultColor(button)
        end
        button.__RangeColorPlus_OutOfRange = false
        activeButtons[button] = nil
    end
end

local function ReapplyIfNeeded(button)
    if IsPlayerActionButton(button) and button.__RangeColorPlus_OutOfRange then
        button.icon:SetVertexColor(RANGECOLORPLUS.r, RANGECOLORPLUS.g, RANGECOLORPLUS.b, RANGECOLORPLUS.a)
    end
end

local function UpdateActionButtonRange(button)
    if not IsPlayerActionButton(button) then
        return
    end

    local checkRange = C_ActionBar and C_ActionBar.IsActionInRange or IsActionInRange
    if not checkRange then
        return
    end
    local inRange = checkRange(button.action)
    if issecretvalue and issecretvalue(inRange) then
        return
    end
    ApplyColor(button, inRange == false or inRange == 0)
end

local hookedOnce = false
local function HookRangeUpdates()
    if hookedOnce then
        return
    end

    -- Dragonflight / 2.5.5 path
    if type(_G.ActionButton_UpdateRangeIndicator) == "function" then
        hooksecurefunc("ActionButton_UpdateRangeIndicator", function(self, checksRange, inRange)
            if not IsPlayerActionButton(self) then
                return
            end
            if issecretvalue and (issecretvalue(checksRange) or issecretvalue(inRange)) then
                return
            end
            if not checksRange then
                ApplyColor(self, false)
                return
            end
            ApplyColor(self, inRange == false)
        end)
    else
        -- Classic fallback
        if type(ActionButton_OnUpdate) == "function" then
            hooksecurefunc("ActionButton_OnUpdate", UpdateActionButtonRange)
        end
    end

    if ActionBarActionButtonMixin and type(ActionBarActionButtonMixin.UpdateUsable) == "function" then
        hooksecurefunc(ActionBarActionButtonMixin, "UpdateUsable", ReapplyIfNeeded)
    end

    -- Hook mouse leave per-button (NOT a global function)
    for i = 1, 12 do
        local buttons = {
            _G["ActionButton" .. i],
            _G["MultiBarBottomLeftButton" .. i],
            _G["MultiBarBottomRightButton" .. i],
            _G["MultiBarRightButton" .. i],
            _G["MultiBarLeftButton" .. i],
        }
        for _, b in pairs(buttons) do
            if b and b.HookScript then
                b:HookScript("OnLeave", ReapplyIfNeeded)
            end
        end
    end

    hookedOnce = true
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        RANGECOLORPLUS = type(RANGECOLORPLUS) == "table" and RANGECOLORPLUS or {}
        local db = RANGECOLORPLUS
        Addon.SetColor(db.r, db.g, db.b, db.a)
        self:UnregisterEvent("ADDON_LOADED")
    elseif event == "PLAYER_LOGIN" then
        HookRangeUpdates()
        self:UnregisterEvent("PLAYER_LOGIN")
    end
end)

SLASH_RANGECOLORPLUS1 = "/rcp"
SlashCmdList.RANGECOLORPLUS = function(msg)
    if msg:match("^%s*$") then
        Addon.OpenOptions()
        return
    end
    local r, g, b, a = msg:match("^%s*(%d+)%s+(%d+)%s+(%d+)%s*([%d%.]*)%s*$")
    if r and g and b and (a == "" or tonumber(a)) then
        Addon.SetColor(tonumber(r) / 255, tonumber(g) / 255, tonumber(b) / 255, tonumber(a) or 1)
    else
        print("RangeColorPlus: /rcp R G B [A] (RGB 0-255, A 0-1)")
    end
end
