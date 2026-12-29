local _, ns = ...

local P, C, T = ns.Presets, ns.PresetColumn, ns.Table
local E = ns.Shell.New({
    family = "eye",
    tool = "loot",
    name = "EbonToolbeltEyeFrame",
    title = "TB_EYE_TITLE",
    icon = "Interface\\Icons\\INV_Misc_Eye_01",
})
ns.Eye = E

local TYPES = { 2, 4, 0, 7, 3, 9, 16, 1, 6, 11, 5, 15 }
local GEAR = { [2] = true, [4] = true }
local RARE, LAST, LATE = 3, 4, 5
local floor = math.floor
local Has, SetBit = ns.VendorRules.Has, ns.VendorRules.SetBit
local menu, sent
local pending = {}

local function Action(qa, q)
    return floor((qa or 0) / 16 ^ q) % 16
end

local function WithAction(qa, q, a)
    return (qa or 0) + (a - Action(qa, q)) * 16 ^ q
end

local function Pick(a, b)
    if a == nil then return b end
    return a
end

local function Current()
    local l = ns.Loot()
    if not l then return nil end
    if sent and GetTime() - sent > LATE then
        wipe(pending)
        sent = nil
    end
    return {
        on = Pick(pending.on, l.on),
        qualityActions = Pick(pending.qualityActions, l.qualityActions),
        classMask = Pick(pending.classMask, l.classMask),
        destroyClassMask = Pick(pending.destroyClassMask, l.destroyClassMask),
    }
end
E.values = Current

local function Migrate(r)
    if r.minQuality == nil then return end
    if r.qualityActions == nil then
        local destroyMax = r.destroy and (r.destroyMaxQuality or 0) or -1
        local qa = 0
        for q = 0, 7 do
            local a = (q <= destroyMax and T.DESTROY) or (q >= r.minQuality and T.LOOT) or T.LEAVE
            qa = qa + a * 16 ^ q
        end
        r.qualityActions = qa
    end
    r.minQuality, r.destroy, r.destroyMaxQuality = nil, nil, nil
end

function E.start()
    for _, r in ipairs(P.List("eye")) do
        Migrate(r)
    end
end

function E.received()
    local l = ns.Loot()
    for k, v in pairs(pending) do
        if l and l[k] == v then pending[k] = nil end
    end
end

local function Send(fields)
    for k, v in pairs(fields) do pending[k] = v end
    sent = GetTime()
    ns.Send(fields)
end

local function Write(fields)
    Send(fields)
    for k, v in pairs(fields) do P.Write("eye", k, v) end
    E:Refresh()
end

function E.activate(r)
    local c = Current() or {}
    Send({
        on = Pick(r.on, c.on),
        qualityActions = Pick(r.qualityActions, c.qualityActions),
        classMask = Pick(r.classMask, c.classMask),
        destroyClassMask = Pick(r.destroyClassMask, c.destroyClassMask),
    })
end

local function Takes(a)
    return a == T.LOOT or a == T.DISENCHANT
end

local function Replace(qa, from, a)
    for q = 0, LAST do
        if from(Action(qa, q)) then qa = WithAction(qa, q, a) end
    end
    return qa
end

local function Shown(c, id, q)
    local a = Action(c.qualityActions, q)
    if a == T.DESTROY then return a end
    if not Has(c.classMask, id) then return T.LEAVE end
    if a == T.DISENCHANT and not GEAR[id] then return T.LOOT end
    return a
end

local function Melts(c, q)
    return c and c.on and (Shown(c, 2, q) == T.DISENCHANT or Shown(c, 4, q) == T.DISENCHANT)
end

local function Colored(q)
    return ITEM_QUALITY_COLORS[q].hex .. T.QualityName(q) .. "|r"
end

local function Melted(c, before)
    local names = {}
    for q = RARE, LAST do
        if Melts(c, q) and not Melts(before, q) then names[#names + 1] = Colored(q) end
    end
    return names[2] and string.format(ns.L.TB_AND, names[1], names[2]) or names[1]
end

function E.Keeps()
    local c = Current()
    return not (ns.Db().sellUnlearned or Melts(c, RARE) and Melts(c, LAST))
end

function E.Collect(onAccept)
    local melted = Melted(Current())
    if not melted then return onAccept() end
    C.Confirm(string.format(ns.L.TB_KEEP_ASK, melted), function()
        local c = Current()
        local qa = c.qualityActions
        for q = RARE, LAST do
            if Melts(c, q) then qa = WithAction(qa, q, T.LOOT) end
        end
        Write({ qualityActions = qa })
        onAccept()
    end)
end

local function Change(read)
    local c = Current()
    if not c then return end
    local melted = E.Keeps() and Melted(setmetatable(read(c), { __index = c }), c)
    if not melted then return Write(read(c)) end
    E:Refresh()
    C.Confirm(string.format(ns.L.TB_MELT_ASK, melted), function() Write(read(Current())) end)
end

local function FirstType(mask)
    for _, id in ipairs(TYPES) do
        if Has(mask, id) then return id end
    end
end

local function Chosen(c)
    local mask = c.classMask
    if Replace(c.qualityActions, Takes, T.LEAVE) ~= c.qualityActions then return mask end
    for _, id in ipairs(TYPES) do
        mask = SetBit(mask, id, false)
    end
    return mask
end

local function NextRow(c, id)
    local qa, mask = c.qualityActions, Chosen(c)
    local on = not Has(mask, id)
    if on and Replace(qa, Takes, T.LEAVE) == qa then
        qa = Replace(qa, function(a) return a == T.LEAVE end, T.LOOT)
    end
    return { qualityActions = qa, classMask = SetBit(mask, id, on) }
end

local function NextColumn(c, q, a)
    local qa, mask = c.qualityActions, c.classMask
    local first = FirstType(mask)
    a = a or (first and Shown(c, first, q) == T.LOOT and T.LEAVE) or T.LOOT
    if Takes(a) and not first then
        qa = Replace(qa, Takes, T.LEAVE)
        for _, id in ipairs(TYPES) do
            mask = SetBit(mask, id, true)
        end
    end
    return { qualityActions = WithAction(qa, q, a), classMask = mask }
end

local function RowIsSmaller(c, id, q)
    local row, column = 0, 0
    for other = 0, LAST do
        if other ~= q and Takes(Action(c.qualityActions, other)) then row = row + 1 end
    end
    for _, other in ipairs(TYPES) do
        if other ~= id and Has(c.classMask, other) then column = column + 1 end
    end
    return row <= column
end

local function NextCell(c, id, q, a)
    local qa, mask = c.qualityActions, Chosen(c)
    local on, first, action = Has(mask, id), FirstType(mask), Action(qa, q)
    local shown = Shown({ qualityActions = qa, classMask = mask }, id, q)
    if not a then
        a = shown == T.LOOT and T.LEAVE or T.LOOT
        if first and not on and Takes(action) then a = action end
    end
    if a == shown then return c end
    if a == T.LEAVE and Takes(shown) and RowIsSmaller(c, id, q) then
        return { qualityActions = qa, classMask = SetBit(mask, id, false) }
    end
    if not Takes(a) then
        mask = c.classMask
    elseif not on then
        if not first then qa = Replace(qa, Takes, T.LEAVE) end
        mask = SetBit(mask, id, true)
    end
    return { qualityActions = WithAction(qa, q, a), classMask = mask }
end

local function Next(c, id, q, a)
    if not q then return NextRow(c, id) end
    if not id then return NextColumn(c, q, a) end
    return NextCell(c, id, q, a)
end

local function Click(id, q, a)
    Change(function(c)
        local after = Next(c, id, q, a)
        return { qualityActions = after.qualityActions, classMask = after.classMask }
    end)
end

local function OpenMenu(id, q)
    local c = Current()
    if not c then return end
    menu = menu or CreateFrame("Frame", "EbonToolbeltEyeActionMenu", E.frame, "UIDropDownMenuTemplate")
    local current = id and Shown(c, id, q) or Action(c.qualityActions, q)
    local list = { { text = Colored(q), isTitle = 1, notCheckable = 1 } }
    for a = T.LEAVE, T.DESTROY do
        list[#list + 1] = { text = ns.L["TB_EYE_A" .. a], checked = a == current, func = function() Click(id, q, a) end }
    end
    EasyMenu(list, menu, "cursor", 0, 0, "MENU")
end

local function ClickText(takes)
    return takes and ns.L.TB_EYE_LOOT or ns.L.TB_EYE_LEAVE
end

local function RowTip(id)
    local c = Current()
    return c and ClickText(Has(NextRow(c, id).classMask, id))
end

local function HeadTip(q)
    local c = Current()
    if not c then return end
    local a = Action(c.qualityActions, q)
    local clicks = ClickText(Takes(Action(Next(c, nil, q).qualityActions, q))) .. "\n" .. ns.L.TB_EYE_MENU
    if a < T.DISENCHANT then return clicks end
    return clicks, ns.L["TB_EYE_A" .. a], ns.L["TB_EYE_A" .. a .. "_TIP"]
end

local function CellTip(id, q)
    local title = EbonAPI.Toolbelt.ClassName(id) .. " - " .. T.QualityName(q)
    local c = Current()
    if not c then return title, ITEM_QUALITY_COLORS[q] end
    local after, a, changes = Next(c, id, q), Shown(c, id, q), 0
    for _, class in ipairs(TYPES) do
        for quality = 0, LAST do
            if Shown(after, class, quality) ~= Shown(c, class, quality) then changes = changes + 1 end
        end
    end
    return title, ITEM_QUALITY_COLORS[q], ClickText(Takes(Shown(after, id, q))) .. "\n" .. ns.L.TB_EYE_MENU,
        a > T.LOOT and ns.L["TB_EYE_A" .. a] or nil, changes > 1 and ns.L.TB_EYE_SHARED or nil
end

function E.build(f)
    f.loot = C.Switch(f, ns.L.TB_EYE_SW_LOOT, nil, function(on)
        Change(function() return { on = on } end)
    end)
    f.table = T.Create(f, {
        ids = TYPES, rowY = 106, rowH = 23, icon = 20, headY = 80, headH = 24, cellH = 18, check = 14, dimNames = true,
        rowTip = RowTip, headTip = HeadTip, cellTip = CellTip,
        onRow = Click, onCell = Click, menu = OpenMenu,
        onHead = function(q) Click(nil, q) end,
        onOver = function() E.refresh(f) end,
    })
end

function E.refresh(f)
    local c = Current()
    f.loot:SetChecked(c and c.on)
    if c then f.loot:Enable() else f.loot:Disable() end
    f.table:SetEnabled(c ~= nil)
    c = c or { qualityActions = 0, classMask = 0 }
    local over = f.table.over
    local after = over and Next(c, over.id, over.q) or c
    for q = 0, LAST do
        f.table:SetHead(q, Action(c.qualityActions, q) == T.LEAVE)
    end
    for _, id in ipairs(TYPES) do
        f.table:SetRow(id, Has(c.classMask, id))
        for q = 0, LAST do
            local a = Shown(c, id, q)
            f.table:SetCell(id, q, a, Shown(after, id, q) ~= a)
        end
    end
end
