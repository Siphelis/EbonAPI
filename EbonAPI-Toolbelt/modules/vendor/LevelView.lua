local _, ns = ...

local L = {}

local ICON = 32
local EDIT_W = 38
local EDIT_H = 20
local UNIT_W = ICON + 4 + EDIT_W
local PITCH = 34
local COLUMN_TOP = 28
local BOTTOM_Y = 238
local BOTTOM_GAP = 12
local SLOT_PATH = "Interface\\PaperDoll\\UI-PaperDoll-Slot-"

local SLOTS = {
    head = { "Head", "HEADSLOT" },
    neck = { "Neck", "NECKSLOT" },
    shoulder = { "Shoulder", "SHOULDERSLOT" },
    back = { "Chest", "BACKSLOT" },
    chest = { "Chest", "CHESTSLOT" },
    wrist = { "Wrists", "WRISTSLOT" },
    hands = { "Hands", "HANDSSLOT" },
    waist = { "Waist", "WAISTSLOT" },
    legs = { "Legs", "LEGSSLOT" },
    feet = { "Feet", "FEETSLOT" },
    finger = { "Finger", "FINGER0SLOT" },
    trinket = { "Trinket", "TRINKET0SLOT" },
    mainhand = { "MainHand", "MAINHANDSLOT" },
    offhand = { "SecondaryHand", "SECONDARYHANDSLOT" },
    ranged = { "Ranged", "RANGEDSLOT" },
}

local LEFT = { "head", "neck", "shoulder", "back", "chest", "wrist" }
local RIGHT = { "hands", "waist", "legs", "feet", "finger", "trinket" }
local BOTTOM = { "mainhand", "offhand", "ranged" }

function L.Create(parent, opts)
    opts = opts or {}
    local view = {}
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)
    view.frame = frame

    local values = {}
    local boxes = {}

    local function commit(key, box)
        local n = tonumber(box:GetText()) or 0
        if n < 0 then n = 0 end
        if n == (values[key] or 0) then
            box:SetText(n > 0 and tostring(n) or "")
            return
        end
        if opts.setLevel then
            opts.setLevel(key, n)
        end
    end

    local function makeBox(key)
        local box = CreateFrame("EditBox", "EbonToolbeltLevel_" .. key, frame, "InputBoxTemplate")
        box:SetSize(EDIT_W, EDIT_H)
        box:SetAutoFocus(false)
        box:SetNumeric(true)
        box:SetMaxLetters(3)
        box:SetJustifyH("CENTER")
        box:SetScript("OnEnterPressed", function(self)
            self:ClearFocus()
        end)
        box:SetScript("OnEscapePressed", function(self)
            local v = values[key] or 0
            self:SetText(v > 0 and tostring(v) or "")
            self:ClearFocus()
        end)
        box:SetScript("OnEditFocusLost", function(self)
            commit(key, self)
        end)
        ns.PresetColumn.Tip(box, function()
            return ns.L.TB_LV_TIP
        end, "ANCHOR_RIGHT")
        boxes[key] = box
        return box
    end

    local function makeSlot(key, side, x, y)
        local def = SLOTS[key]
        local b = CreateFrame("Button", nil, frame)
        b:SetSize(ICON, ICON)
        b:SetPoint("TOPLEFT", frame, side, x, y)
        local tex = b:CreateTexture(nil, "ARTWORK")
        tex:SetAllPoints(b)
        tex:SetTexture(SLOT_PATH .. def[1])
        ns.PresetColumn.Tip(b, function()
            return _G[def[2]] or key
        end, "ANCHOR_RIGHT")
        makeBox(key):SetPoint("LEFT", b, "RIGHT", 4, 0)
    end

    for i, key in ipairs(LEFT) do
        makeSlot(key, "TOPLEFT", 0, -(COLUMN_TOP + (i - 1) * PITCH))
    end
    for i, key in ipairs(RIGHT) do
        makeSlot(key, "TOPRIGHT", -UNIT_W, -(COLUMN_TOP + (i - 1) * PITCH))
    end
    local startX = -(3 * UNIT_W + 2 * BOTTOM_GAP) / 2
    for i, key in ipairs(BOTTOM) do
        makeSlot(key, "TOP", startX + (i - 1) * (UNIT_W + BOTTOM_GAP), -BOTTOM_Y)
    end

    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetWidth(180)
    title:SetPoint("TOP", frame, "TOP", 0, -4)
    title:SetText(ns.L.TB_LV_ALL)
    makeBox("all"):SetPoint("TOP", frame, "TOP", 0, -22)

    function view:Refresh(_, settings)
        values = (settings or {}).levels or {}
        for key, box in pairs(boxes) do
            local v = values[key] or 0
            if not box:HasFocus() then
                box:SetText(v > 0 and tostring(v) or "")
            end
        end
    end

    return view
end

ns.VendorLevel = L
