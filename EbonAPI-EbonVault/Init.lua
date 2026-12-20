local _, ns = ...

ns.NAME = "EbonVault"
ns.api = EbonAPI:NewAddon("EbonVault", 2, 1, { icon = "INV_Misc_Bag_10_Black" })

function ns.SkinValue(key, fallback)
    local skins = EbonAPI and EbonAPI.Skins
    local v = skins and skins.value and skins.value(key)
    return type(v) == "number" and v or fallback
end

function ns.CellSize()
    return ns.SkinValue("kit.icon.size", 32)
end

function ns.Gap()
    return ns.SkinValue("kit.spacing", 6)
end

function ns.SizeOf(frame, width, height)
    if width then
        frame.spec.width = width
        frame:SetWidth(width)
    end
    if height then
        frame.spec.height = height
        frame:SetHeight(height)
    end
end

function ns.HangUnder(frame, window, under, drop, right)
    local side = right and "RIGHT" or "LEFT"
    frame:SetFrameStrata(window:GetFrameStrata())
    frame:SetFrameLevel(window:GetFrameLevel() + 1)
    frame:ClearAllPoints()
    frame:SetPoint("TOP" .. side, under or window, "BOTTOM" .. side, 0, -(drop or ns.SkinValue("kit.inset", 0)))
end

function ns.AddFoot(f, win)
    f.footer = win:Add("bar", { layout = "NONE", width = 1, height = 12 })
    f.freeText = f.footer:Add("text", { text = function() return f.freeStr or "" end, width = 80 })
    f.freeText:SetPoint("TOPLEFT", f.footer, "TOPLEFT", 0, 0)
    f.moneyText = f.footer:Add("text", { text = function() return f.moneyStr or "" end, width = 80 })
    f.moneyText:SetPoint("TOPRIGHT", f.footer, "TOPRIGHT", 0, 0)
    f.moneyText.text:SetJustifyH("RIGHT")
end

function ns.ClientSort(kind, label, tip)
    return {
        icon = EbonAPI.BagSort.Icon(),
        text = function() return ns.L[label] end,
        tip = tip or function() return nil end,
        hidden = function() return not EbonAPI.BagSort.Available(kind) end,
        onClick = function() EbonAPI.BagSort.Run(kind) end,
    }
end

function ns.SettingsButton()
    return {
        icon = "INV_Misc_Gear_01",
        text = function() return ns.L.EV_TIP_SETTINGS end,
        tip = function() return nil end,
        onClick = function() ns.api:OpenOptions("EbonVault") end,
    }
end

function ns.BagsButton(id)
    return {
        kind = "medal",
        icon = "Interface\\Buttons\\Button-Backpack-Up",
        text = function() return ns.L.EV_TIP_BAGS end,
        tip = function() return nil end,
        checked = function() return ns.Get(id, "showBags") end,
        hidden = function() return not EbonAPI.BagPieces.Available() end,
        onClick = function()
            ns.Set(id, "showBags", not ns.Get(id, "showBags"))
            ns.api:RefreshOptions()
        end,
    }
end

ns.L = ns.api:Locale({})

local function frameDefaults(columns, point, x, money)
    return {
        enabled = true,
        columns = columns,
        spacing = 2,
        scale = 1,
        alpha = 1,
        reverseSlots = false,
        bagBreak = false,
        showBags = false,
        showMoney = money,
        hiddenBags = {},
        point = point,
        x = x,
        y = 150,
    }
end

local DEFAULTS = {
    account = {
        inventory = frameDefaults(8, "BOTTOMRIGHT", 0, true),
        bank = frameDefaults(10, "BOTTOMLEFT", 0, true),
        guildbank = frameDefaults(14, "BOTTOMLEFT", 0, true),
        global = {
            locked = false,
            passThrough = false,
            blizzard = false,
            autoBank = true,
            autoAh = false,
            autoVendor = true,
            autoMail = true,
            autoGuildbank = true,
            autoTrade = false,
            autoCraft = false,
            autoPlayer = false,
            qualityBorder = true,
            questBorder = true,
            borderAlpha = 0.5,
            groundAlpha = 0.9,
            emptyTexture = true,
            colorSlots = true,
            ammoColor = { 0.7, 0.7, 1 },
            tradeColor = { 0.5, 1, 0.5 },
            shardColor = { 0.9, 0.7, 1 },
            keyringColor = { 1, 0.8, 0 },
        },
        guildTabs = {},
    },
    character = {},
}

DEFAULTS.account.guildbank.layout = "horizontal"
DEFAULTS.account.guildbank.allTabs = false

DEFAULTS.account.guildbank.showFilters = true

local EXTENDED = { "extbank", "warband" }
for _, id in ipairs(EXTENDED) do
    local set = frameDefaults(10, "BOTTOMLEFT", 0, true)
    set.bagBreak = true
    set.byFamily = false
    set.showFilters = true
    DEFAULTS.account[id] = set
end

DEFAULTS.account.inventory.showKeyring = false
DEFAULTS.account.inventory.byFamily = false
DEFAULTS.account.bank.byFamily = false
DEFAULTS.account.inventory.showFilters = true
DEFAULTS.account.bank.showFilters = true

ns.AUTO_KEYS = {
    bank = "autoBank", ah = "autoAh", vendor = "autoVendor", mail = "autoMail",
    guildbank = "autoGuildbank", trade = "autoTrade", craft = "autoCraft", player = "autoPlayer",
}

ns.DEFAULTS = DEFAULTS
ns.db = ns.api:DB(DEFAULTS)

ns.db:MigrateOnce("extbankFromBank", nil, function(store)
    for _, id in ipairs(EXTENDED) do
        for _, key in ipairs({ "columns", "spacing", "showBags", "showMoney" }) do
            store.account[id][key] = store.account.bank[key]
        end
    end
end)

function ns.Store()
    return ns.db
end

function ns.OwnsTool(name)
    local decoders = EbonAPI and EbonAPI.Decoders
    local state = decoders and decoders.get and decoders.get(1270)
    return state and type(state.owned) == "table" and state.owned[name] and true or false
end

local listeners = {}

function ns.OnChange(fn)
    listeners[#listeners + 1] = fn
end

function ns.Changed(frameId, key)
    for i = 1, #listeners do
        listeners[i](frameId, key)
    end
end

function ns.Get(frameId, key)
    local account = ns.db.account
    local set = account and account[frameId]
    local value = set and set[key]
    if value == nil then
        local default = DEFAULTS.account[frameId]
        value = default and default[key]
    end
    return value
end

function ns.Put(frameId, key, value)
    local account = ns.db.account
    local set = account[frameId]
    if not set then
        set = {}
        account[frameId] = set
    end
    set[key] = value
end

function ns.Set(frameId, key, value)
    ns.Put(frameId, key, value)
    ns.Changed(frameId, key)
end

local Marks = {}
ns.Marks = Marks

for _, name in ipairs({ "Attach", "Paint", "ItemLevel", "OnRefresh", "Watch", "ClearNew", "AltMoney" }) do
    Marks[name] = function(...)
        local service = EbonAPI and EbonAPI.BagMarks
        local fn = service and service[name]
        if fn then
            return fn(...)
        end
        return nil
    end
end

EbonAPI.BagWindows.Claim(ns.NAME)
