local _, ns = ...

local Draw = {}
ns.Draw = Draw

local api = ns.api

local takers = {}
local after = { Show = {}, Hide = {}, UpdateSinglePerk = {}, ResetSelection = {} }
local afterSteps = {
    Show = "Draw.After.Show",
    Hide = "Draw.After.Hide",
    UpdateSinglePerk = "Draw.After.UpdateSinglePerk",
    ResetSelection = "Draw.After.ResetSelection",
}
local nativeShow
local installed = false

local function runAfter(name, ...)
    local list, step = after[name], afterSteps[name]
    for i = 1, #list do
        api:Guard(step, list[i], ...)
    end
end

function Draw.ShowNative(...)
    api:Guard("PerkUI.Show", nativeShow, ...)
    runAfter("Show", ...)
end

function Draw.HideNative()
    local ui = EbonAPI.Ebonhold.PerkUI()
    if ui and ui.Hide then ui.Hide() end
end

local function show(original, ...)
    nativeShow = original
    local choices = ...
    for i = 1, #takers do
        if api:Guard("Draw.Take", takers[i], choices) then
            runAfter("Show", ...)
            return
        end
    end
    Draw.ShowNative(...)
end

local function wrap(name)
    local step = "PerkUI." .. name
    return function(original, ...)
        local a, b = api:Guard(step, original, ...)
        runAfter(name, ...)
        return a, b
    end
end

local wrappers = {
    Hide = wrap("Hide"),
    UpdateSinglePerk = wrap("UpdateSinglePerk"),
    ResetSelection = wrap("ResetSelection"),
}

function Draw.Install()
    if installed then return true end
    local ui = EbonAPI.Ebonhold.PerkUI()
    if not (ui and ui.Show) then return false end
    if not api:HookEbonhold("PerkUI", "Show", show) then return false end
    installed = true
    for name, wrapper in pairs(wrappers) do
        if ui[name] then api:HookEbonhold("PerkUI", name, wrapper) end
    end
    return true
end

function Draw.Take(fn)
    takers[#takers + 1] = fn
end

function Draw.After(name, fn)
    local list = after[name]
    if list then list[#list + 1] = fn end
end
