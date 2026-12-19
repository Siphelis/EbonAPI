local _, ns = ...

ns.Session = {}
local Session = ns.Session

local api = ns.api
local Frames = ns.Frames

local PENDING_TTL = 10
local WAIT_START = 1.5
local LINGER = 0.5
local FORWARD_DELAY = 0.05
local SHOPS = { [192301] = true }
local CONFIRM_POLL = 0.2
local CONFIRM_WAIT = 15

local V
local pending
local watch
local declined
local merchantOpen = false
local dialogOpen = false
local atStart = false
local bound = false
local hot = false
local listeners = {}
local gossipSeen = 0
local cache = { subs = {}, lists = {} }
local asked = 0
local gone
local owner = CreateFrame("Frame")

local function Notify()
    for i = 1, #listeners do
        listeners[i](V)
    end
end

local function NpcId(guid)
    if type(guid) ~= "string" then return nil end
    return tonumber(guid:sub(-12, -7), 16)
end

local function Clean(text)
    text = text or ""
    text = text:gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    return text:match("^%s*(.-)%s*$")
end

local function ReadMenu()
    local raw = { GetGossipOptions() }
    local opts, sig = {}, {}
    for i = 1, #raw, 2 do
        local n = (i + 1) / 2
        local text = raw[i] or ""
        opts[n] = { index = n, label = Clean(text), icon = text:match("|T([^:|]+)"), kind = raw[i + 1] }
        sig[n] = text
    end
    return opts, table.concat(sig, "\n"), GetGossipText() or ""
end

local function Conforming(opts)
    if #opts < 2 then return false end
    if (GetNumGossipAvailableQuests() or 0) > 0 or (GetNumGossipActiveQuests() or 0) > 0 then return false end
    for i = 1, #opts do
        local o = opts[i]
        if o.kind ~= "gossip" and o.kind ~= "vendor" then return false end
        if not o.icon then return false end
    end
    return true
end

local function Actions(npcId)
    local all = ns.db.account.actions
    if not all then
        all = {}
        ns.db.account.actions = all
    end
    local mine = all[npcId]
    if not mine then
        mine = {}
        all[npcId] = mine
    end
    return mine
end

local function TabsOf(npcId, opts)
    local r, acts = {}, Actions(npcId)
    for i = 1, #opts do
        r[i] = { index = opts[i].index, label = opts[i].label, icon = opts[i].icon, kind = opts[i].kind, action = acts[i] or nil }
    end
    return r
end

local function StartLine(npcId, opts)
    local acts = Actions(npcId)
    if SHOPS[npcId] or ns.db.account.known[npcId] then
        for i = 1, #opts do
            if not acts[i] then return i end
        end
        return nil
    end
    for i = 1, #opts do
        if opts[i].kind == "vendor" then return i end
    end
    return nil
end

local function HasShop(opts)
    for i = 1, #opts do
        if opts[i].kind == "vendor" then return true end
    end
    return false
end

local function SubsOf(opts)
    local all, shops = {}, {}
    for i = 1, #opts do
        local line = { index = opts[i].index, label = opts[i].label }
        all[i] = line
        if opts[i].kind == "vendor" then shops[#shops + 1] = line end
    end
    return #shops > 0 and shops or all
end

local function SubIn(list, wanted)
    for i = 1, #list do
        if list[i].index == wanted then return wanted end
    end
    return list[1] and list[1].index
end

local function UseCache(npcId)
    if cache.npc ~= npcId then cache = { npc = npcId, subs = {}, lists = {} } end
end

local function KeepSubs(left, subs, text)
    cache.subs[left] = { list = subs, text = text }
end

local function Recall(left, sub)
    local known = cache.subs[left]
    if not known or #known.list == 0 then
        V.subs = {}
        V.sub = nil
        return
    end
    V.subs = known.list
    V.sub = SubIn(known.list, sub)
    if known.text ~= "" then V.greeting = known.text end
end

local function ListKey()
    return V.left .. ":" .. (V.sub or 0)
end

local function ComputeBlock()
    if not V then return nil end
    if InCombatLockdown() then return "combat" end
    if UnitGUID("target") ~= V.guid then return "target" end
    return nil
end

local function Recalc()
    if not V then return end
    local b = ComputeBlock()
    if b ~= V.block then
        V.block = b
        Notify()
    end
end

local function Unbind(force)
    if not bound then return end
    if InCombatLockdown() and not force then return end
    ClearOverrideBindings(owner)
    bound = false
end

local function SyncBinding()
    if hot and V and not InCombatLockdown() and UnitGUID("target") == V.guid then
        if bound then return end
        bound = true
        SetOverrideBinding(owner, true, "BUTTON1", "INTERACTTARGET")
    else
        Unbind(false)
    end
end

local function Busy()
    return V ~= nil and V.phase == "loading" and GetTime() - asked < WAIT_START
end

local function Back(frame)
    if not frame or not Frames.Parked(frame) then return end
    Frames.Restore(frame)
    local _, _, relPoint, x = frame:GetPoint(1)
    if relPoint == "BOTTOMRIGHT" and x == 1000 then
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
    end
end

local function EndPending()
    api:CancelAfter("pend")
    api:CancelAfter("act")
    api:CancelAfter("wait")
    pending = nil
    Frames.UnmuteAll()
end

local function Forward()
    local seen = gossipSeen
    api:After("fwd", FORWARD_DELAY, function()
        if gossipSeen ~= seen or not GossipFrame then return end
        local fn = GossipFrame:GetScript("OnEvent")
        if fn then fn(GossipFrame, "GOSSIP_SHOW") end
    end)
end

local function Finish(forward)
    api:CancelAfter("end")
    EndPending()
    hot = false
    Unbind(false)
    if not merchantOpen and MerchantFrame:IsShown() then HideUIPanel(MerchantFrame) end
    Back(MerchantFrame)
    Back(GossipFrame)
    local had = V ~= nil
    V = nil
    watch = nil
    atStart = false
    if forward then Forward() end
    if had then Notify() end
end

local function Leave()
    local npc = V.guid
    CloseMerchant()
    CloseGossip()
    merchantOpen = false
    dialogOpen = false
    Finish(false)
    gone = npc
end

local function Guard(fn, ...)
    local waiting = pending ~= nil
    local ok, err = pcall(fn, ...)
    if not ok then
        waiting = waiting or pending ~= nil
        pcall(Frames.UnmuteAll)
        pcall(Finish, waiting)
        error(err, 0)
    end
end

local function ArmEnd()
    api:CancelAfter("end")
    if not V or pending then return end
    api:After("end", LINGER, function()
        Guard(function()
            if V and not pending and not merchantOpen and not dialogOpen then
                Finish(false)
            end
        end)
    end)
end

local function Abandon()
    if not pending then return end
    EndPending()
    if not merchantOpen then HideUIPanel(MerchantFrame) end
    if V then
        V.phase = "blocked"
        V.timeout = true
        Notify()
        ArmEnd()
    end
end

local function Original(forward)
    if not V then return end
    local guid = V.guid
    Finish(forward)
    declined = guid
end

local function Takeover(guid, npcId, opts, text, start)
    local left = (pending and pending.left) or (V and V.left) or start
    if not opts[left] then left = start end
    if not V then
        V = { guid = guid, npcId = npcId, name = UnitName("npc"), subs = {} }
    end
    UseCache(npcId)
    V.greeting = text
    V.tabs = TabsOf(npcId, opts)
    V.left = left
    Recall(left, pending and pending.sub)
    V.phase = "loading"
    V.timeout = nil
    V.block = ComputeBlock()
    api:CancelAfter("wait")
    Frames.Park(GossipFrame)
    atStart = false
    if pending and pending.act then
        pending.step = "page"
        SelectGossipOption(pending.act)
    else
        SelectGossipOption(left)
    end
    Notify()
end

local function ArmPending()
    api:After("pend", PENDING_TTL, function() Guard(Abandon) end)
end

local function GoBack(count)
    pending.step = "back"
    ArmPending()
    SelectGossipOption(count)
end

local function WatchConfirm(waited)
    api:After("act", CONFIRM_POLL, function()
        Guard(function()
            if not (pending and pending.step == "confirm") then return end
            if StaticPopup_Visible("GOSSIP_CONFIRM") then
                pending.seen = true
                WatchConfirm(0)
            elseif pending.accepted then
                pending.step = "sold"
                ArmPending()
            elseif pending.seen or waited >= CONFIRM_WAIT then
                GoBack(pending.page)
            else
                WatchConfirm(waited + CONFIRM_POLL)
            end
        end)
    end)
end

local function ActPage(opts)
    api:CancelAfter("pend")
    pending.page = #opts
    pending.step = "confirm"
    pending.seen, pending.accepted = nil, nil
    SelectGossipOption(1)
    WatchConfirm(0)
end

local function ActShow(opts, sig)
    if sig == watch.sig then
        pending.act, pending.step = nil, nil
        watch.depth, watch.selected = 1, false
        return false
    end
    if pending.step == "page" then
        ActPage(opts)
    elseif pending.step == "sold" then
        GoBack(#opts)
    else
        Original(true)
    end
    return true
end

local function BecomeAction(opts)
    local left = V.left
    Actions(V.npcId)[left] = true
    V.tabs[left].action = true
    local from = pending.from or {}
    local back = from.left
    if not back or not V.tabs[back] or V.tabs[back].action then
        back = nil
        for i = 1, #V.tabs do
            if not V.tabs[i].action then
                back = i
                break
            end
        end
    end
    if not back then
        Original(true)
        return
    end
    pending.act, pending.left, pending.sub = left, back, from.sub
    V.left = back
    Recall(back, from.sub)
    ActPage(opts)
    Notify()
end

local function OnGossipShow()
    local guid = UnitGUID("npc")
    if not guid then return end
    if gone == guid then
        CloseGossip()
        return
    end
    local npcId = NpcId(guid)
    dialogOpen = true
    api:CancelAfter("end")
    if V and V.guid ~= guid then
        Finish(pending ~= nil)
    end
    if declined and declined ~= guid then declined = nil end
    if declined == guid then return end
    local opts, sig, text = ReadMenu()
    if pending and pending.act and pending.step and watch and watch.guid == guid and V and V.guid == guid then
        if ActShow(opts, sig) then return end
    end
    if watch and watch.guid == guid and watch.selected and watch.sig ~= sig then
        watch.selected = false
        watch.depth = watch.depth + 1
        atStart = false
        if watch.depth == 2 and pending and V and V.guid == guid and not HasShop(opts) then
            BecomeAction(opts)
        elseif watch.depth == 2 then
            watch.subs = SubsOf(opts)
            watch.subGreeting = text
            if V and V.guid == guid then
                V.subs = watch.subs
                KeepSubs(V.left, V.subs, text)
                if text ~= "" then V.greeting = text end
                local s = SubIn(V.subs, pending and pending.sub)
                if s then
                    V.sub = s
                    SelectGossipOption(s)
                end
                Notify()
            end
        elseif V and V.guid == guid then
            Original(pending ~= nil)
        end
        return
    end
    local conforming = Conforming(opts)
    local start = conforming and StartLine(npcId, opts)
    if V and not start then
        Finish(pending ~= nil)
    end
    watch = { guid = guid, npcId = npcId, ok = conforming, sig = sig, greeting = text, tabs = TabsOf(npcId, opts), depth = 1, picks = {}, selected = false }
    atStart = true
    if start then
        Takeover(guid, npcId, opts, text, start)
    end
end

local function Learn(guid)
    if not (watch and guid and watch.guid == guid and watch.ok and watch.picks[1]) then return end
    local known = ns.db.account.known
    if known[watch.npcId] then return end
    known[watch.npcId] = true
    local subs = watch.subs or {}
    local greeting = watch.greeting
    if watch.subGreeting and watch.subGreeting ~= "" then greeting = watch.subGreeting end
    V = {
        guid = guid,
        npcId = watch.npcId,
        name = UnitName("npc"),
        greeting = greeting,
        tabs = watch.tabs,
        left = watch.picks[1],
        subs = subs,
        sub = (#subs > 0) and watch.picks[2] or nil,
        phase = "ready",
    }
    V.block = ComputeBlock()
    UseCache(V.npcId)
    KeepSubs(V.left, subs, watch.subGreeting or "")
    Frames.Park(MerchantFrame)
    Notify()
end

local function OnMerchantShow()
    local guid = UnitGUID("npc")
    if guid and gone == guid then
        CloseMerchant()
        return
    end
    merchantOpen = true
    dialogOpen = false
    atStart = false
    api:CancelAfter("end")
    if watch then watch.selected = false end
    if declined and guid and declined ~= guid then declined = nil end
    if V then
        if guid and guid ~= V.guid then
            Finish(false)
            return
        end
        EndPending()
        local tab = V.tabs[V.left]
        if tab and tab.kind == "gossip" then ns.db.account.known[V.npcId] = true end
        V.phase = "ready"
        V.timeout = nil
        Frames.Park(MerchantFrame)
        V.block = ComputeBlock()
        Notify()
        return
    end
    if declined then return end
    Learn(guid)
end

local function OnMerchantClosed()
    merchantOpen = false
    declined = nil
    ArmEnd()
end

local function OnGossipClosed()
    if pending and pending.act then Abandon() end
    dialogOpen = false
    atStart = false
    declined = nil
    ArmEnd()
end

api:OnEvent("GOSSIP_SHOW", function() Guard(OnGossipShow) end)
api:OnEvent("MERCHANT_SHOW", function() Guard(OnMerchantShow) end)
api:OnEvent("MERCHANT_CLOSED", function() Guard(OnMerchantClosed) end)
api:OnEvent("GOSSIP_CLOSED", function() Guard(OnGossipClosed) end)
api:OnEvent("PLAYER_TARGET_CHANGED", function()
    Guard(function()
        gone = nil
        if V and V.block ~= "target" and UnitGUID("target") ~= V.guid then
            Leave()
            return
        end
        SyncBinding()
        Recalc()
    end)
end)
api:OnEvent("PLAYER_REGEN_DISABLED", function()
    Guard(function()
        Unbind(true)
        Recalc()
    end)
end)
api:OnEvent("PLAYER_REGEN_ENABLED", function()
    Guard(function()
        if not V then Unbind(false) end
        ClearOverrideBindings(owner)
        bound = false
        SyncBinding()
        Recalc()
    end)
end)

local function Release()
    if not (hot and bound and V) or Busy() then return end
    if merchantOpen then
        watch = nil
        Frames.Mute(MerchantFrame, "MERCHANT_CLOSED")
        CloseMerchant()
    elseif dialogOpen and not atStart then
        watch = nil
        CloseGossip()
    end
end

WorldFrame:HookScript("OnMouseDown", function(_, button)
    if button == "LeftButton" then Guard(Release) end
end)

hooksecurefunc("SelectGossipOption", function(index)
    asked = GetTime()
    if not watch then return end
    watch.picks[watch.depth] = index
    watch.selected = true
    atStart = false
end)

hooksecurefunc(StaticPopupDialogs.GOSSIP_CONFIRM, "OnAccept", function()
    if pending and pending.step == "confirm" then pending.accepted = true end
end)

if GossipFrame then
    GossipFrame:HookScript("OnEvent", function(_, event)
        if event == "GOSSIP_SHOW" then gossipSeen = gossipSeen + 1 end
    end)
end

function Session.Get()
    return V
end

function Session.Keep(list)
    if V then cache.lists[ListKey()] = list end
end

function Session.Kept()
    return V and cache.lists[ListKey()] or nil
end

function Session.OnChange(fn)
    if type(fn) == "function" then listeners[#listeners + 1] = fn end
end

function Session.Go(left, sub)
    Guard(function()
        if not V or not left or not V.tabs[left] then return end
        if Busy() then
            Notify()
            return
        end
        asked = GetTime()
        api:CancelAfter("end")
        api:CancelAfter("wait")
        local act = V.tabs[left].action and left or nil
        local from = { left = V.left, sub = V.sub }
        if act then left, sub = V.left, V.sub end
        V.left = left
        Recall(left, sub)
        V.phase = "loading"
        V.timeout = nil
        pending = { left = left, sub = sub, act = act, from = from }
        Frames.Mute(MerchantFrame, "MERCHANT_CLOSED")
        Frames.Mute(GossipFrame, "GOSSIP_SHOW")
        ArmPending()
        if atStart and (GetNumGossipOptions() or 0) > 0 then
            if act then pending.step = "page" end
            SelectGossipOption(act or left)
        else
            api:After("wait", WAIT_START, function()
                Guard(function()
                    if pending and V then
                        V.timeout = true
                        V.phase = "blocked"
                        Notify()
                    end
                end)
            end)
        end
        Notify()
    end)
end

function Session.Hot(isHot)
    hot = isHot and true or false
    SyncBinding()
end

function Session.Original()
    Guard(Original, false)
end

function Session.Close()
    Guard(function()
        EndPending()
        CloseMerchant()
        CloseGossip()
        ArmEnd()
    end)
end
