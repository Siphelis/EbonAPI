local _, ns = ...

local T = {}
T.__index = T
ns.Table = T

local C = ns.PresetColumn

T.LEAVE, T.LOOT, T.DISENCHANT, T.DESTROY = 0, 1, 2, 3

T.CLASS_ICON = {
    [2] = "Interface\\Icons\\INV_Sword_04",
    [4] = "Interface\\Icons\\INV_Chest_Chain",
    [0] = "Interface\\Icons\\INV_Potion_54",
    [7] = "Interface\\Icons\\INV_Fabric_Linen_01",
    [3] = "Interface\\Icons\\INV_Misc_Gem_Sapphire_02",
    [9] = "Interface\\Icons\\INV_Scroll_03",
    [16] = "Interface\\Icons\\INV_Inscription_Tradeskill01",
    [1] = "Interface\\Icons\\INV_Misc_Bag_08",
    [6] = "Interface\\Icons\\INV_Ammo_Arrow_02",
    [11] = "Interface\\Icons\\INV_Misc_Quiver_03",
    [5] = "Interface\\Icons\\INV_Misc_Dust_02",
    [15] = "Interface\\Icons\\INV_Misc_Gear_01",
    [100] = "Interface\\Icons\\inv_10_inscription2_book2_color3",
}

local MARK = {
    [T.LOOT] = "Interface\\Buttons\\UI-CheckBox-Check",
    [T.DISENCHANT] = select(3, GetSpellInfo(13262)),
    [T.DESTROY] = "Interface\\Buttons\\UI-GroupLoot-Pass-Up",
}
local MARK_SIZE = 12
local ARROW, ARROW_SIZE = "Interface\\Buttons\\UI-SpellbookIcon-", 26
local ICON_X, NAME_X, NAME_W, GRID_X = 62, 89, 89, 176
local COL_W, CELL_W, HEAD_X = 56, 34, -11
local ROW_X, ROW_W = 60, 376

function T.QualityName(q)
    return EbonAPI.L["ITEM_QUALITY_" .. q]
end

local function Light(self, parent, x, y, w, h, turned)
    self.glow:ClearAllPoints()
    self.glow:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    self.glow:SetSize(w, h)
    if turned then
        self.glow:SetTexCoord(0, 1, 1, 1, 0, 0, 1, 0)
    else
        self.glow:SetTexCoord(0, 1, 0, 1)
    end
    self.glow:Show()
end

local function PaintHead(self, q)
    local head = self.heads[q]
    local lit = self.over and not self.over.id and self.over.q == q
    local color = lit and HIGHLIGHT_FONT_COLOR or ITEM_QUALITY_COLORS[q]
    head.label:SetTextColor(color.r, color.g, color.b, head.faint and not lit and 0.5 or 1)
end

local function Zone(self, parent, x, y, w, h, read, click, menu)
    local zone = CreateFrame("Button", nil, parent)
    zone:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    zone:SetSize(w, h)
    zone:SetScript("OnClick", function(_, button)
        if button == "RightButton" then menu() else click() end
        EbonAPI.Tip.refresh(zone)
    end)
    if menu then zone:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
    C.Tip(zone, read, "ANCHOR_NONE", function(tip)
        tip:SetPoint("TOPLEFT", self.frame, "TOPRIGHT", 4, 4 - y)
    end)
    return zone
end

local function SetOver(self, over)
    self.over = over
    for q = 0, 4 do
        PaintHead(self, q)
    end
    if self.opts.onOver then self.opts.onOver() end
end

local function Hover(self, zone, over, light)
    local function leave()
        if self.over ~= over then return end
        self.glow:Hide()
        SetOver(self, nil)
    end
    zone:HookScript("OnEnter", function()
        if light then light() end
        SetOver(self, over)
    end)
    zone:HookScript("OnLeave", leave)
    zone:HookScript("OnHide", leave)
end

local function AddHead(self, q)
    local opts = self.opts
    local x = GRID_X + q * COL_W + HEAD_X
    local head = Zone(self, self.grid, x, opts.headY, COL_W, opts.headH, function()
        return T.QualityName(q), ITEM_QUALITY_COLORS[q], opts.headTip(q)
    end, function()
        opts.onHead(q)
    end, opts.menu and function() opts.menu(nil, q) end)
    head.label = head:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    head.label:SetPoint("CENTER", head, "CENTER", 0, 0)
    head.label:SetText(T.QualityName(q))
    C.Fit(head.label, COL_W - 2)
    self.heads[q] = head
    PaintHead(self, q)
    Hover(self, head, { q = q }, function()
        Light(self, self.grid, x, opts.headY, COL_W, opts.rowY + #opts.ids * opts.rowH - opts.headY, true)
    end)
end

local function AddCell(self, id, q, y)
    local opts = self.opts
    local cell = Zone(self, self.grid, GRID_X + q * COL_W, y + (opts.rowH - opts.cellH) / 2, CELL_W, opts.cellH, function()
        if opts.cellTip then return opts.cellTip(id, q) end
    end, function()
        opts.onCell(id, q)
    end, opts.menu and function() opts.menu(id, q) end)
    Hover(self, cell, { id = id, q = q })
    cell:SetBackdrop(C.FLAT)
    cell.mark = cell:CreateTexture(nil, "ARTWORK")
    cell.mark:SetPoint("CENTER", cell, "CENTER", 0, 0)
    return cell
end

local function AddRow(self, index, id)
    local opts, frame = self.opts, self.frame
    local y = opts.rowY + (index - 1) * opts.rowH
    local name = EbonAPI.Toolbelt.ClassName(id)
    local row = { cells = {} }
    row.icon = frame:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(opts.icon, opts.icon)
    row.icon:SetTexture(T.CLASS_ICON[id])
    row.icon:SetPoint("LEFT", frame, "TOPLEFT", ICON_X, -(y + opts.rowH / 2))
    row.label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.label:SetPoint("LEFT", frame, "TOPLEFT", NAME_X, -(y + opts.rowH / 2))
    row.label:SetWidth(NAME_W)
    row.label:SetJustifyH("LEFT")
    row.label:SetText(name)
    row.zone = Zone(self, frame, ICON_X, y, GRID_X - ICON_X, opts.rowH, function()
        return name, HIGHLIGHT_FONT_COLOR, opts.rowTip(id)
    end, function()
        opts.onRow(id)
    end)
    Hover(self, row.zone, { id = id }, function()
        Light(self, frame, ROW_X, y, ROW_W + self.shift, opts.rowH)
    end)
    for q = 0, 4 do
        row.cells[q] = AddCell(self, id, q, y)
    end
    self.rows[id] = row
end

function T.Create(parent, opts)
    local self = setmetatable({ opts = opts, heads = {}, rows = {}, shift = 0 }, T)
    self.frame = CreateFrame("Frame", nil, parent)
    self.frame:SetAllPoints(parent)
    self.grid = CreateFrame("Frame", nil, self.frame)
    self.grid:SetSize(1, 1)
    self.glow = self.frame:CreateTexture(nil, "BACKGROUND")
    self.glow:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    self.glow:SetBlendMode("ADD")
    self.glow:Hide()
    for q = 0, 4 do
        AddHead(self, q)
    end
    for index, id in ipairs(opts.ids) do
        AddRow(self, index, id)
    end
    self.arrow = Zone(self, self.frame, ICON_X + (opts.icon - ARROW_SIZE) / 2,
        opts.headY + (opts.headH - ARROW_SIZE) / 2, ARROW_SIZE, ARROW_SIZE, function()
            return ns.L.TB_NAMES, HIGHLIGHT_FONT_COLOR, ns.Db().hideNames and ns.L.TB_NAMES_SHOW or ns.L.TB_NAMES_HIDE
        end, ns.Shell.ToggleNames)
    self.arrow:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    return self
end

function T:Layout(shift)
    local side = shift == 0 and "PrevPage" or "NextPage"
    self.shift = shift
    self.grid:SetPoint("TOPLEFT", self.frame, "TOPLEFT", shift, 0)
    self.arrow:SetNormalTexture(ARROW .. side .. "-Up")
    self.arrow:SetPushedTexture(ARROW .. side .. "-Down")
    for _, row in pairs(self.rows) do
        row.zone:SetWidth(GRID_X - ICON_X + shift)
        if shift == 0 then row.label:Show() else row.label:Hide() end
    end
end

function T:SetEnabled(on)
    local set = on and "Enable" or "Disable"
    for _, head in pairs(self.heads) do
        head[set](head)
    end
    for _, row in pairs(self.rows) do
        row.zone[set](row.zone)
        for _, cell in pairs(row.cells) do
            cell[set](cell)
        end
    end
end

function T:SetHead(q, faint)
    self.heads[q].faint = faint
    PaintHead(self, q)
end

function T:SetRow(id, on)
    local row = self.rows[id]
    row.icon:SetDesaturated(not on)
    if self.opts.dimNames then
        row.label:SetFontObject(on and GameFontHighlightSmall or GameFontDisableSmall)
    end
end

function T:SetCell(id, q, action, changes)
    local cell = self.rows[id].cells[q]
    local path = MARK[action]
    if changes then
        cell:SetBackdropColor(1, 0.82, 0, action == T.LOOT and 0.42 or 0.14)
    elseif action == T.LOOT then
        cell:SetBackdropColor(0.788, 0.635, 0.153, 0.298)
    else
        cell:SetBackdropColor(0, 0, 0, 0.349)
    end
    if changes then
        cell:SetBackdropBorderColor(1, 0.82, 0, 1)
    elseif action == T.DESTROY then
        cell:SetBackdropBorderColor(0.125, 0.024, 0.016, 1)
    else
        cell:SetBackdropBorderColor(0.227, 0.2, 0.141, 1)
    end
    if not path then
        cell.mark:Hide()
        return
    end
    local size = action == T.LOOT and self.opts.check or MARK_SIZE
    cell.mark:SetSize(size, size)
    cell.mark:SetTexture(path)
    if action == T.DISENCHANT then
        cell.mark:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    else
        cell.mark:SetTexCoord(0, 1, 0, 1)
    end
    cell.mark:Show()
end
