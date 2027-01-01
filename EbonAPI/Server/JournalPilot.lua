EbonAPI = EbonAPI or {}
EbonAPI.JournalPilot = {}

local JournalPilot = EbonAPI.JournalPilot
local Problems = EbonAPI.Problems

local type, pcall, tonumber, pairs, ipairs = type, pcall, tonumber, pairs, ipairs
local find, match, gmatch = string.find, string.match, string.gmatch
local min = math.min

Problems.declare("EbonAPI", "EBONAPI", {
  ["JOURNAL.FILTER_ERROR"] = { class = "echec", key = "spellId" },
})

local preview, filter, originalDesign, originalGranted, originalLocked, originalAvailable, buildLine, slotsLine, previewBuild
local previewWrapped, filterWrapped, buildWrapped, orbWrapped = false, false, false, false
local CURRENT_LINE = "echo_journal%.lua:%d+: in "
local DEFINED_AT = "in function <[^>]-echo_journal%.lua:(%d+)>"
local BUILD_DEFINED_AT = CURRENT_LINE .. "function <[^>]-echo_journal%.lua:(%d+)>"

local function perkService()
  local root = ProjectEbonhold
  if type(root) ~= "table" or type(root.PerkService) ~= "table" then return nil end
  return root.PerkService
end

function JournalPilot.Available()
  local root = ProjectEbonhold
  if type(root) ~= "table" then return false end
  local service = perkService()
  if not service or type(service.GetServerActiveDesign) ~= "function" then return false end
  if type(root.IsPerkAvailableForClass) ~= "function" then return false end
  if type(root.EchoJournal) ~= "table" or type(root.EchoJournal.OnDataChanged) ~= "function" then return false end
  return true
end

local function callerIsJournal()
  if type(debugstack) ~= "function" then return false end
  local trace = debugstack(3, 1, 0)
  return type(trace) == "string" and find(trace, CURRENT_LINE) ~= nil
end

local function wrapDesign()
  if previewWrapped then return end
  local service = perkService()
  originalDesign = service.GetServerActiveDesign
  previewWrapped = true
  service.GetServerActiveDesign = function(...)
    if preview ~= nil then return preview end
    if previewBuild ~= nil and callerIsJournal() then return 0 end
    return originalDesign(...)
  end
end

local function wrapAvailable()
  if filterWrapped then return end
  originalAvailable = ProjectEbonhold.IsPerkAvailableForClass
  filterWrapped = true
  ProjectEbonhold.IsPerkAvailableForClass = function(spellId, ...)
    if filter == nil then return originalAvailable(spellId, ...) end
    local ok, value = pcall(filter, spellId)
    if not ok then
      Problems.report(Problems.new("EbonAPI", "JOURNAL.FILTER_ERROR", { spellId = spellId }, value))
      return false
    end
    return value
  end
end

local function foreignPreview()
  return previewBuild ~= nil or preview ~= nil
end

local function ownedForReal(spellId)
  if type(originalGranted) == "function" then
    local granted = originalGranted()
    if type(granted) == "table" then
      for _, instances in pairs(granted) do
        for _, instance in ipairs(instances) do
          if instance.spellId == spellId and (instance.stack or 1) > 0 then return true end
        end
      end
    end
  end
  if type(originalLocked) == "function" then
    local locked = originalLocked()
    if type(locked) == "table" then
      for _, item in ipairs(locked) do
        if item.spellId == spellId then return true end
      end
    end
  end
  return false
end

local function blocksSpend(spellId)
  if spellId == nil or (preview == nil and previewBuild == nil) then return false end
  return not ownedForReal(spellId)
end

EbonAPI.Ebonhold.SetSpendBlocker(blocksSpend)

local function orbService()
  local root = ProjectEbonhold
  if type(root) ~= "table" or type(root.OrbService) ~= "table" then return nil end
  return root.OrbService
end

local function currentBuild()
  local service = perkService()
  if not service or type(service.GetServerBuildSlots) ~= "function" then return nil end
  local ok, slots = pcall(service.GetServerBuildSlots)
  if not ok or type(slots) ~= "table" then return nil end
  if previewBuild ~= nil then
    if type(previewBuild.echoes) ~= "table" then return nil end
    return previewBuild
  end
  local build = slots[preview]
  if type(build) ~= "table" or type(build.echoes) ~= "table" then return nil end
  return build
end

local function fromLine(trace, wanted)
  if wanted == nil or type(trace) ~= "string" then return false end
  if not find(trace, CURRENT_LINE) then return false end
  for line in gmatch(trace, DEFINED_AT) do
    if tonumber(line) == wanted then return true end
  end
  return false
end

local function isPlayed()
  if not foreignPreview() then return true end
  local service = perkService()
  if previewBuild ~= nil or not service or type(service.GetServerActiveSlot) ~= "function" then return false end
  local ok, active = pcall(service.GetServerActiveSlot)
  return ok and tonumber(active) == tonumber(preview)
end

local function buildLocked(build)
  if originalLocked and isPlayed() then return originalLocked() end
  local locked = {}
  for _, echo in ipairs(build.echoes) do
    if type(echo) == "table" and echo.spellId ~= nil and echo.locked and not echo.avoid then locked[#locked + 1] = { spellId = echo.spellId, quality = echo.quality, stack = echo.stacks or 1 } end
  end
  return locked
end

local function buildEchoes(build)
  if not originalGranted or not isPlayed() then return build.echoes end
  local echoes = {}
  for _, instances in pairs(originalGranted()) do
    for _, echo in ipairs(instances) do
      echoes[#echoes + 1] = { spellId = echo.spellId, quality = echo.quality, stacks = echo.stack }
    end
  end
  for _, echo in ipairs(buildLocked(build)) do
    echoes[#echoes + 1] = { spellId = echo.spellId, quality = echo.quality, stacks = echo.stack }
  end
  return echoes
end

local function buildGranted(build)
  local granted, kept = {}, {}
  for _, echo in ipairs(buildLocked(build)) do
    kept[echo.spellId] = (kept[echo.spellId] or 0) + (echo.stack or 1)
  end
  for _, echo in ipairs(buildEchoes(build)) do
    if type(echo) == "table" and echo.spellId ~= nil and not echo.avoid then
      local spellId, stack = echo.spellId, echo.stacks or 1
      local held = min(stack, kept[spellId] or 0)
      kept[spellId] = (kept[spellId] or 0) - held
      if stack > held then
        local list = granted[spellId] or {}
        list[#list + 1] = { spellId = spellId, quality = echo.quality, stack = stack - held }
        granted[spellId] = list
      end
    end
  end
  if previewBuild == nil and type(build.memory) == "table" then
    for _, echo in ipairs(build.memory) do
      if type(echo) == "table" and echo.spellId ~= nil and kept[echo.spellId] == nil then
        kept[echo.spellId] = 0
        granted[echo.spellId] = { { spellId = echo.spellId, quality = echo.quality, stack = echo.stacks or 1 } }
      end
    end
  end
  return granted
end

local function wrapPerkGetter(original, fromBuild)
  return function(...)
    if not foreignPreview() or type(debugstack) ~= "function" then return original(...) end
    local trace = debugstack(2, 1, 0)
    local items = fromLine(trace, buildLine)
    if not items and not fromLine(trace, slotsLine) then return original(...) end
    local built = fromBuild(items)
    if built == nil then return original(...) end
    return built
  end
end

local function wrapDiscovered(original)
  local function finish(learned, ...)
    if learned and (preview ~= nil or previewBuild ~= nil) and foreignPreview() then JournalPilot.Refresh() end
    return ...
  end
  return function(...)
    local learned = false
    if buildLine == nil and type(debugstack) == "function" then
      local trace = debugstack(2, 1, 0)
      if type(trace) == "string" then
        local line = match(trace, BUILD_DEFINED_AT)
        if line ~= nil then
          buildLine = tonumber(line)
          learned = true
        end
      end
    end
    return finish(learned, original(...))
  end
end

local function wrapSlotsLearner(original)
  return function(...)
    if slotsLine == nil and type(debugstack) == "function" then
      local trace = debugstack(2, 1, 0)
      if type(trace) == "string" then
        local line = match(trace, DEFINED_AT)
        if line ~= nil then slotsLine = tonumber(line) end
      end
    end
    return original(...)
  end
end

local function wrapLocking(service, name)
  local original = service[name]
  if type(original) ~= "function" then return end
  service[name] = function(...)
    if isPlayed() or not callerIsJournal() then return original(...) end
    EbonAPI.Lib.errorLine(EbonAPI.L.JOURNAL_LOCK_INACTIVE)
    return false
  end
end

local function wrapBuild()
  if buildWrapped then return end
  local service = perkService()
  if not service then return end
  buildWrapped = true
  originalGranted = service.GetGrantedPerks
  originalLocked = service.GetLockedPerks
  if type(service.GetGrantedPerks) == "function" then
    service.GetGrantedPerks = wrapPerkGetter(service.GetGrantedPerks, function(items)
      if not items then return nil end
      local build = currentBuild()
      if build == nil then return nil end
      return buildGranted(build)
    end)
  end
  if type(service.GetLockedPerks) == "function" then
    service.GetLockedPerks = wrapPerkGetter(service.GetLockedPerks, function()
      local build = currentBuild()
      return build and buildLocked(build)
    end)
  end
  wrapLocking(service, "LockPerk")
  wrapLocking(service, "UnlockPerk")
  if type(service.GetDiscoveredEchoes) == "function" then service.GetDiscoveredEchoes = wrapDiscovered(service.GetDiscoveredEchoes) end
  if type(service.GetMaximumPermanentEchoes) == "function" then service.GetMaximumPermanentEchoes = wrapSlotsLearner(service.GetMaximumPermanentEchoes) end
  if type(service.GetActiveEchoLoadout) == "function" then
    local loadout = service.GetActiveEchoLoadout
    service.GetActiveEchoLoadout = function(...)
      if previewBuild ~= nil and callerIsJournal() then return nil end
      return loadout(...)
    end
  end
end

local function wrapOrbMethod(orb, name)
  local original = orb[name]
  if type(original) ~= "function" then return end
  orb[name] = function(...)
    if blocksSpend((...)) then return nil end
    return original(...)
  end
end

local function wrapOrb()
  if orbWrapped then return end
  local orb = orbService()
  if not orb then return end
  orbWrapped = true
  wrapOrbMethod(orb, "SpendOn")
end

local SWIRL_SCROLLS = { "ProjectEbonholdEchoJournalScroll", "ProjectEbonholdEchoJournalMyRunScroll" }
local swirlSet = nil
local swirlButtons = setmetatable({}, { __mode = "k" })
local swirlSeen = setmetatable({}, { __mode = "k" })
local swirlScrolls = {}
local swirlWrapped = false

local function shownBuild()
  local build = currentBuild()
  if build ~= nil or preview ~= nil or previewBuild ~= nil then return build end
  local service = perkService()
  if not service or type(service.GetServerBuildSlots) ~= "function" or type(service.GetServerActiveSlot) ~= "function" then return nil end
  local okSlots, slots = pcall(service.GetServerBuildSlots)
  local okActive, active = pcall(service.GetServerActiveSlot)
  if not okSlots or not okActive or type(slots) ~= "table" then return nil end
  build = slots[active]
  if type(build) ~= "table" or type(build.echoes) ~= "table" then return nil end
  return build
end

local function swirlMembers()
  if swirlSet ~= nil then return swirlSet end
  swirlSet = {}
  local build = shownBuild()
  if build == nil then return swirlSet end
  for _, echo in ipairs(buildEchoes(build)) do
    if type(echo) == "table" and echo.spellId ~= nil and not echo.avoid then swirlSet[echo.spellId] = true end
  end
  if type(build.memory) == "table" then
    for _, echo in ipairs(build.memory) do
      if type(echo) == "table" and echo.spellId ~= nil then swirlSet[echo.spellId] = true end
    end
  end
  return swirlSet
end

local function paintSwirl(button)
  if button.tomeSwirl then button.tomeSwirl:Hide() end
  local swirl = button.ebonSwirl
  local spellId = button.spellId
  if spellId == nil or not swirlMembers()[spellId] then
    if swirl then swirl:Hide() end
    return
  end
  local data = button.perkData
  local quality = EbonAPI.ClientData.Quality(type(data) == "table" and tonumber(data.quality) or 0)
  if type(quality) ~= "table" then
    if swirl then swirl:Hide() end
    return
  end
  if not swirl then
    swirl = EbonAPI.EchoSwirl.new(button, button.iconBase, button.iconBase:GetWidth() or 0)
    button.ebonSwirl = swirl
  end
  EbonAPI.EchoSwirl.show(swirl, quality)
end

local function adoptButton(button)
  if type(button) ~= "table" or swirlButtons[button] or type(button.iconBase) ~= "table" then return end
  swirlButtons[button] = true
  hooksecurefunc(button, "SetPoint", paintSwirl)
  paintSwirl(button)
end

local function scanSwirls()
  for index = 1, #SWIRL_SCROLLS do
    local scroll = _G[SWIRL_SCROLLS[index]]
    local child = type(scroll) == "table" and scroll.GetScrollChild and scroll:GetScrollChild() or nil
    if child then
      if not swirlScrolls[scroll] then
        swirlScrolls[scroll] = true
        scroll:HookScript("OnVerticalScroll", scanSwirls)
      end
      local count = child:GetNumChildren()
      if swirlSeen[child] ~= count then
        swirlSeen[child] = count
        local buttons = { child:GetChildren() }
        for position = 1, count do
          adoptButton(buttons[position])
        end
      end
    end
  end
end

local function wrapSwirl()
  if swirlWrapped then return end
  local journal = ProjectEbonhold.EchoJournal
  local original = journal.OnDataChanged
  swirlWrapped = true
  journal.OnDataChanged = function(...)
    swirlSet = nil
    original(...)
    scanSwirls()
    for button in pairs(swirlButtons) do
      paintSwirl(button)
    end
  end
end

function JournalPilot.Refresh()
  local root = ProjectEbonhold
  if type(root) ~= "table" or type(root.EchoJournal) ~= "table" then return end
  if type(root.EchoJournal.OnDataChanged) == "function" then root.EchoJournal.OnDataChanged() end
end

function JournalPilot.SetPreview(slot)
  if not JournalPilot.Available() then return end
  wrapDesign()
  wrapSwirl()
  if slot ~= nil then
    wrapBuild()
    wrapOrb()
  end
  previewBuild = nil
  preview = slot
  JournalPilot.Refresh()
end

function JournalPilot.SetPreviewBuild(build)
  if not JournalPilot.Available() then return end
  wrapDesign()
  wrapSwirl()
  if build ~= nil then
    wrapBuild()
    wrapOrb()
  end
  preview = nil
  previewBuild = build
  JournalPilot.Refresh()
end

function JournalPilot.GetPreviewBuild()
  return previewBuild
end

function JournalPilot.GetPreview()
  return preview
end

function JournalPilot.SetFilter(fn)
  if not JournalPilot.Available() then return end
  wrapBuild()
  wrapAvailable()
  filter = fn
  JournalPilot.Refresh()
end
