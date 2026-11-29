local _, ns = ...

local E = {}
ns.Eye = E

local FRAME_NAME = "EbonToolbeltEyeFrame"
local WIDTH, HEIGHT = 460, 400
local COL_W, ROW_H, LABEL_W = 56, 23, 176
local ROW_Y0 = -106
local MEDIA = "Interface\\AddOns\\EbonAPI-Toolbelt\\media\\"
local TYPES = { 2, 4, 0, 7, 3, 9, 16, 1, 6, 11, 5, 15 }
local frame
local subscribed = false

local function Has(mask, id)
    return ns.VendorRules.Has(mask, id)
end

function E.Values()
    local l = ns.Loot()
    if not l then return nil end
    return {
        on = l.on,
        minQuality = l.minQuality,
        classMask = l.classMask,
        destroy = l.destroy,
        destroyMaxQuality = l.destroyMaxQuality,
        destroyClassMask = l.destroyClassMask,
    }
end

local function Change(field, value)
    ns.Send({ [field] = value })
    local P = ns.Presets
    if P and P.Active and P.Active("eye") then
        P.Write("eye", field, value)
    end
end

local function Pick(a, b)
    if a == nil then return b end
    return a
end

local function Activate(r)
    r = r or {}
    local l = ns.Loot() or {}
    ns.Send({
        on = Pick(r.on, l.on),
        minQuality = Pick(r.minQuality, l.minQuality),
        classMask = Pick(r.classMask, l.classMask),
        destroy = Pick(r.destroy, l.destroy),
        destroyMaxQuality = Pick(r.destroyMaxQuality, l.destroyMaxQuality),
        destroyClassMask = Pick(r.destroyClassMask, l.destroyClassMask),
    })
end

local function Cell(parent, x, y)
    local b = CreateFrame("Frame", nil, parent)
    b:SetSize(34, 18)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(b)
    bg:SetTexCoord(0, 0.53125, 0, 0.6875)
    local mark = b:CreateTexture(nil, "ARTWORK")
    mark:SetSize(14, 14)
    mark:SetPoint("CENTER", b, "CENTER", 0, 0)
    mark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    function b:SetState(state)
        bg:SetTexture(MEDIA .. (state == "keep" and "cellule-vendu" or "cellule-vide"))
        if state == "destroy" then
            bg:SetVertexColor(0.55, 0.12, 0.12)
        else
            bg:SetVertexColor(1, 1, 1)
        end
        if state == "keep" then mark:Show() else mark:Hide() end
    end
    b:SetState("none")
    return b
end

local function BuildTable(parent)
    local C = ns.PresetColumn
    local t = CreateFrame("Frame", nil, parent)
    t:SetAllPoints(parent)
    t.head = {}
    t.cells = {}
    t.rows = {}
    t.icons = {}
    t.hit = {}
    for q = 0, 4 do
        local x = LABEL_W + q * COL_W
        C.QualityHeader(t, q, x, -74)
        local h = C.Check(t, x + 7, -84, function() end)
        h:SetSize(20, 20)
        h:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        h:SetScript("OnClick", function(self, button)
            if button == "RightButton" then
                if q <= 1 then Change("destroyMaxQuality", q) end
            else
                Change("minQuality", q)
            end
            E.Refresh()
        end)
        h:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_NONE")
            GameTooltip:SetPoint("TOPLEFT", parent, "TOPRIGHT", 4, -70)
            GameTooltip:SetText(ns.L.TB_EYE_HEAD_MIN)
            GameTooltip:AddLine(ns.L.TB_EYE_HEAD_DESTROY, 1, 1, 1)
            GameTooltip:Show()
        end)
        h:SetScript("OnLeave", function() GameTooltip:Hide() end)
        t.head[q] = h
    end
    for i, id in ipairs(TYPES) do
        local y = ROW_Y0 - (i - 1) * ROW_H
        local hit = CreateFrame("Button", nil, t)
        hit:SetSize(LABEL_W + 4 * COL_W + 34 - 62, ROW_H)
        hit:SetPoint("TOPLEFT", t, "TOPLEFT", 62, y)
        hit:SetScript("OnClick", function()
            local l = ns.Loot()
            local mask = (l and l.classMask) or 0
            Change("classMask", mask + (Has(mask, id) and -(2 ^ id) or (2 ^ id)))
            E.Refresh()
        end)
        t.hit[id] = hit
        t.icons[id], t.rows[id] = C.TypeRow(t, id, y, ROW_H, 20, ns.L["TB_C" .. id])
        t.cells[id] = {}
        for q = 0, 4 do
            t.cells[id][q] = Cell(t, LABEL_W + q * COL_W, y - (ROW_H - 18) / 2)
        end
    end
    return t
end

local function Build()
    local C = ns.PresetColumn
    local f = C.Window(FRAME_NAME, WIDTH, HEIGHT, ns.L.TB_EYE_TITLE, "Interface\\Icons\\INV_Misc_Eye_01")
    f.col = C.Create(f, { family = "eye", getValues = E.Values, onActivate = Activate })
    C.Place(f.col, f)

    f.swLoot = C.Switch(f, 68, -34, function()
        local l = ns.Loot()
        Change("on", not (l and l.on))
    end)
    C.SwitchLabel(f.swLoot, ns.L.TB_EYE_SW_LOOT)
    f.swDestroy = C.Switch(f, 157, -34, function(v) Change("destroy", v) end)
    C.SwitchLabel(f.swDestroy, ns.L.TB_EYE_SW_DESTROY, f.swLoot)

    f.tbl = BuildTable(f)
    return f
end

local function Enable(b, on)
    if on then b:Enable() else b:Disable() end
end

local function Refresh()
    if not frame then return end
    local l = ns.Loot()
    local has = l ~= nil
    frame.swLoot:SetChecked(has and l.on and true or false)
    Enable(frame.swLoot, has)
    frame.swDestroy:SetChecked(has and l.destroy and true or false)
    Enable(frame.swDestroy, has)
    local minQ = has and l.minQuality
    local dMax = has and l.destroy and l.destroyMaxQuality
    local t = frame.tbl
    for q = 0, 4 do
        Enable(t.head[q], has)
        t.head[q]:SetChecked(minQ and q >= minQ and true or false)
    end
    for _, id in ipairs(TYPES) do
        local on = has and Has(l.classMask, id)
        Enable(t.hit[id], has)
        t.icons[id]:SetDesaturated(not on)
        if on then
            t.rows[id]:SetFontObject(GameFontHighlightSmall)
        else
            t.rows[id]:SetFontObject(GameFontDisableSmall)
        end
        for q = 0, 4 do
            local state = "none"
            if on then
                if dMax and q <= dMax then
                    state = "destroy"
                elseif minQ and q >= minQ then
                    state = "keep"
                end
            end
            t.cells[id][q]:SetState(state)
        end
    end
    frame.col:Refresh()
end
E.Refresh = Refresh

local pendingOpen = false

local function OwnedLoot()
    local tb = EbonAPI and EbonAPI.Toolbelt
    if not (tb and tb.Owned) then return false end
    return tb.Owned("loot")
end

local function ShowFrame()
    if not frame then frame = Build() end
    Refresh()
    ns.PresetColumn.Show(frame)
end

local function OnToolbeltState()
    if frame and frame:IsShown() then Refresh() end
    if not pendingOpen then return end
    local owned = OwnedLoot()
    if owned == nil then return end
    pendingOpen = false
    if owned then
        ShowFrame()
    else
        DEFAULT_CHAT_FRAME:AddMessage(ns.L.TB_ERR_NOT_OWNED)
    end
end

function E.Open()
    if not ns.Present() then
        DEFAULT_CHAT_FRAME:AddMessage(ns.L.TB_ERR_NO_PE)
        return
    end
    local owned = OwnedLoot()
    if owned == false then
        pendingOpen = false
        DEFAULT_CHAT_FRAME:AddMessage(ns.L.TB_ERR_NOT_OWNED)
        return
    end
    if EbonAPI and EbonAPI.Actions and EbonAPI.Actions.RequestToolbeltState then
        EbonAPI.Actions.RequestToolbeltState()
    end
    if not subscribed and EbonAPI and EbonAPI.Decoders and EbonAPI.Decoders.subscribe then
        subscribed = true
        EbonAPI.Decoders.subscribe(1270, OnToolbeltState)
    end
    if owned == nil then
        pendingOpen = true
        return
    end
    pendingOpen = false
    ShowFrame()
end

function E.Close()
    if frame then HideUIPanel(frame) end
end

function E.IsShown()
    return frame ~= nil and frame:IsShown() and true or false
end
