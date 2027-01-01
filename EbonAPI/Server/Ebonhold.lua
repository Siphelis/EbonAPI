EbonAPI = EbonAPI or {}
EbonAPI.Ebonhold = {}

local Ebonhold = EbonAPI.Ebonhold
local Lib = EbonAPI.Lib
local Log = EbonAPI.Log
local Handle = EbonAPI.Handle
local L = EbonAPI.L

local Problems = EbonAPI.Problems

local type, tostring, pairs, pcall, concat, next = type, tostring, pairs, pcall, table.concat, next

Problems.declare("EbonAPI", "EBONAPI", {
  ["PE.MISSING"] = { class = "panne", key = "piece" },
  ["PE.CALL_FAILED"] = { class = "echec", key = "fn" },
  ["PE.HOOK_FAILED"] = { class = "panne", key = "hook" },
  ["PE.HOOK_REPLACED"] = { class = "panne", key = "hook" },
  ["SERVER.NO_SEND"] = { class = "echec", key = "reason" },
  ["PE.PERK_BUSY"] = { class = "refus" },
  ["PE.PERK_NO_OFFER"] = { class = "echec" },
  ["PE.PERK_NOT_OFFERED"] = { class = "echec", key = "spell" },
  ["PE.PERK_REFUSED"] = { class = "echec" },
  ["PE.PERK_BAD_ID"] = { class = "echec" },
  ["PE.CHECKPOINT_INVALID"] = { class = "echec", key = "checkpoint" },
  ["PE.SPEND_INVALID"] = { class = "echec", key = "spell" },
})

local lacks = {}
local stores = { ["PE.MISSING"] = {}, ["PE.HOOK_FAILED"] = {}, ["PE.HOOK_REPLACED"] = {} }
local failures = {}

local function consumers(piece)
  local names = {}
  local all = EbonAPI:AddonNames()

  for index = 1, #all do
    local list = Problems.requires(all[index])

    for position = 1, list and #list or 0 do
      if list[position] == piece then
        names[#names + 1] = all[index]
        break
      end
    end
  end

  return #names == 0 and "EbonAPI" or concat(names, ", ")
end

local function lack(piece)
  local problem = lacks[piece]

  if not problem then
    problem = Problems.new("EbonAPI", "PE.MISSING", { piece = piece, feature = consumers(piece) })
    lacks[piece] = problem
  end

  return problem
end

local function raise(code, facts)
  local problem = Problems.new("EbonAPI", code, facts)

  Problems.degrade(problem)

  return problem
end

local function sync(code, wanted)
  local store = stores[code]
  local shrunk = false

  for id in pairs(store) do
    if not wanted[id] then
      store[id] = nil
      shrunk = true
    end
  end

  if shrunk then
    Problems.restore("EbonAPI", code)

    for id, old in pairs(store) do
      store[id] = raise(code, old.facts)
    end
  end

  for id, facts in pairs(wanted) do
    if not store[id] then
      store[id] = raise(code, facts)
    end
  end
end

local function tableOr(value, name)
  if type(value) == "table" then
    return value
  end

  return nil, lack(name)
end

local function report(code, facts)
  return Problems.report(Problems.new("EbonAPI", code, facts))
end

local function root()
  return tableOr(_G.ProjectEbonhold, "ProjectEbonhold")
end

local function service(name)
  local pe, problem = root()

  if not pe then
    return nil, problem
  end

  return tableOr(pe[name], name)
end

local function frame(name)
  return tableOr(_G[name], name)
end

local function call(name, fn, ...)
  local ok, err = pcall(fn, ...)

  if ok then
    return true
  end

  return false, report("PE.CALL_FAILED", { fn = name, text = err })
end

local function use(piece, present)
  if present then
    if stores["PE.MISSING"][piece] then
      Ebonhold.Detect()
    end

    return nil
  end

  Ebonhold.Detect()

  return lack(piece)
end

function Ebonhold.IsPresent()
  return root() ~= nil
end

function Ebonhold.Raw()
  return root()
end

function Ebonhold.Text(english)
  local pe = root()
  local texts = pe and pe.L
  local text = type(texts) == "table" and texts[english]

  return type(text) == "string" and text or english
end

function Ebonhold.Service(name)
  return service(name)
end

function Ebonhold.ServiceFunction(owner, name)
  local pe = root()
  local owned = pe and pe[owner]
  local fn = type(owned) == "table" and owned[name]

  return type(fn) == "function" and fn or nil
end

function Ebonhold.Frame(name)
  local value = rawget(_G, name)

  return type(value) == "table" and value or nil
end

local services = {
  Objectives = "ObjectivesService",
  ObjectivesUI = "ObjectivesUI",
  Checkpoints = "CheckpointService",
  Hardmode = "HardmodeService",
  Perks = "PerkService",
  PerkDatabase = "PerkDatabase",
  PlayerRun = "PlayerRunService",
  SkillTree = "SkillTree",
  WorldMapBounds = "WorldMapBounds",
  Orbs = "OrbService",
  PerkUI = "PerkUI",
  EchoJournal = "EchoJournal",
  PerkDropSources = "PerkDropSources",
  PerkDropSourceByGroup = "PerkDropSourceByGroup",
  Callboard = "Callboard",
  CallboardUI = "CallboardUI",
  CallboardStartZone = "CallboardStartZone",
}

for name, serviceName in pairs(services) do
  Ebonhold[name] = function()
    return service(serviceName)
  end
end

local SERVER_MAP_TOLERANCE = 25
local serverMapKnown = nil
local mapForced = false

EbonAPI.Bus.onCore("PLAYER_ENTERING_WORLD", function()
  serverMapKnown = nil
  mapForced = false
end)

local function worldFromMap(bounds, nx, ny)
  local north = bounds[3] + ny * (bounds[4] - bounds[3])
  local west = bounds[1] + nx * (bounds[2] - bounds[1])

  return north, west
end

local function clientPosition()
  if type(EbonholdGetPlayerPosition) ~= "function" then return nil, nil, "absent" end

  local x, y, z = EbonholdGetPlayerPosition()

  if type(x) ~= "number" or type(y) ~= "number" then return nil, nil, "no-numbers" end

  return x, y, nil, tonumber(z)
end

local function mapPlaced()
  local nx, ny = GetPlayerMapPosition("player")

  return nx ~= nil and not (nx == 0 and ny == 0)
end

local function mapForcePossible()
  return not mapForced and not IsInInstance() and WorldMapFrame ~= nil and not WorldMapFrame:IsShown() and service("WorldMapBounds") ~= nil
end

local function zoomToContinent()
  local continent = GetCurrentMapContinent()

  if type(continent) == "number" and continent > 0 then
    SetMapZoom(continent)
    return true
  end

  return false
end

local function forceSearch(read)
  mapForced = true
  SetMapToCurrentZone()

  local done, a, b, c, d = read()

  if not done and zoomToContinent() then
    done, a, b, c, d = read()
  end

  SetMapToCurrentZone()

  return done, a, b, c, d
end

local function displayedBounds()
  if not mapPlaced() then return nil, nil, nil, "no-position" end

  local nx, ny = GetPlayerMapPosition("player")
  local mapName = GetMapInfo()
  local wmb = service("WorldMapBounds")
  local bounds = mapName and wmb and wmb[mapName]

  if not bounds then return nil, nil, nil, "no-bounds" end

  return nx, ny, bounds
end

local function confirmServerMap(north, west)
  local nx, ny, bounds = displayedBounds()

  if not bounds then return nil end

  local n, w = worldFromMap(bounds, nx, ny)

  if math.abs(n - north) > SERVER_MAP_TOLERANCE or math.abs(w - west) > SERVER_MAP_TOLERANCE then return nil end

  return bounds[5]
end

local function serverMapFor(north, west)
  local confirmed = confirmServerMap(north, west)

  if confirmed then
    serverMapKnown = confirmed
    return confirmed
  end

  if serverMapKnown then
    return serverMapKnown
  end

  if mapForcePossible() then
    local found, serverMap = forceSearch(function()
      local s = confirmServerMap(north, west)

      return s ~= nil, s
    end)

    if found then
      serverMapKnown = serverMap
      return serverMap
    end
  end

  return nil
end

local function mapPosition()
  if IsInInstance() then return nil, nil, nil, "indoors" end

  local nx, ny, bounds, why = displayedBounds()

  if not bounds and mapPlaced() and mapForcePossible() then
    nx, ny, bounds, why = select(2, forceSearch(function()
      local px, py, pb, reason = displayedBounds()

      return pb ~= nil, px, py, pb, reason
    end))
  end

  if not bounds then return nil, nil, nil, why end

  local north, west = worldFromMap(bounds, nx, ny)

  return north, west, bounds[5]
end

function Ebonhold.PlayerPosition()
  local indoors = IsInInstance() and true or false
  local tried = {}
  local x, y, why, z = clientPosition()

  if x then
    return { north = x, west = y, height = z, serverMap = serverMapFor(x, y), source = "client" }
  end

  tried[#tried + 1] = "client:" .. why

  local north, west, mapID, whyMap = mapPosition()

  if north then
    return { north = north, west = west, serverMap = mapID, source = "map" }
  end

  tried[#tried + 1] = "map:" .. whyMap

  return nil, { tried = tried, indoors = indoors }
end

function Ebonhold.PlayerSpot()
  local north, west, _, height = clientPosition()

  return north, west, height
end

function Ebonhold.ToScreen(north, west, height)
  if type(EbonholdWorldToScreen) ~= "function" then return nil end

  return EbonholdWorldToScreen(north, west, height)
end

function Ebonhold.WorldPoint(file, x, y)
  local all = file and service("WorldMapBounds")
  local bounds = all and (all[file] or all[string.match(file, "^(.-)%d+$") or ""])

  if not bounds then return nil end

  local north, west = worldFromMap(bounds, x, y)

  return north, west, bounds[5]
end

local SHIFTED = {
  [0] = { from = 530, south = 4800, north = 16000, east = -10133.333, west = -2666.667, up = -2400, left = 2400 },
  [1] = { from = 530, south = -6933.333, north = 533.333, east = -16000, west = -8000, up = 10133.333, left = 17600 },
}

function Ebonhold.MapPoint(file, north, west, world)
  local all = north and file and service("WorldMapBounds")
  local bounds = all and all[file]

  if not bounds then return nil end

  if world ~= bounds[5] then
    local shift = SHIFTED[bounds[5]]

    if not shift or world ~= shift.from or north < shift.south or north > shift.north or west < shift.east
        or west > shift.west then
      return nil
    end

    north, west = north + shift.up, west + shift.left
  end

  local x = (west - bounds[1]) / (bounds[2] - bounds[1])
  local y = (north - bounds[3]) / (bounds[4] - bounds[3])

  if x < 0 or x > 1 or y < 0 or y > 1 then return nil end

  return x, y
end

function Ebonhold.CurrencyHelp(currency)
  local pe = root()
  local help = pe and pe.CurrencyHelp
  local entry = type(help) == "table" and help[currency]

  return type(entry) == "table" and type(entry.earn) == "string" and entry.earn or nil
end

function Ebonhold.OptionsService()
  return frame("ProjectEbonholdOptionsService")
end

function Ebonhold.PerkFrame()
  return frame("ProjectEbonholdPerkFrame")
end

function Ebonhold.SkillTreeImportButton()
  return frame("skillTreeImportButton")
end

function Ebonhold.CanRequestLoadout()
  local pe = root()

  return pe ~= nil and type(pe.RequestLoadoutFromServer) == "function"
end

function Ebonhold.RequestLoadout()
  local pe, problem = root()

  if not pe then return false, problem end

  local fn = pe.RequestLoadoutFromServer
  local missing = use("RequestLoadout", type(fn) == "function")

  if missing then return false, missing end

  return call("RequestLoadoutFromServer", fn)
end

local function refuse(code, facts)
  return false, report(code, facts)
end

local function entry(owner, name, piece)
  local table_, problem = service(owner)

  if not table_ then return nil, problem end

  local fn = table_[name]
  local missing = use(piece, type(fn) == "function")

  if missing then return nil, missing end

  return table_, nil, fn
end

local function selectCause(spellId)
  local ok, code = pcall(function()
    local perks = _G.ProjectEbonhold.Perks

    if perks.pendingSelectSpellId then
      return "PE.PERK_BUSY"
    end

    local choices = perks.currentChoice

    if type(choices) ~= "table" or #choices == 0 then
      return "PE.PERK_NO_OFFER"
    end

    for index = 1, #choices do
      local choice = choices[index]

      if type(choice) == "table" and choice.spellId == spellId then
        return nil
      end
    end

    return "PE.PERK_NOT_OFFERED"
  end)

  if ok and code then
    return code
  end

  return "PE.PERK_REFUSED"
end

function Ebonhold.HasMemoryCard()
  local ok, found = pcall(function()
    local choices = _G.ProjectEbonhold.Perks.currentChoice

    for index = 1, type(choices) == "table" and #choices or 0 do
      local choice = choices[index]

      if type(choice) == "table" and choice.isGuaranteed then
        return true
      end
    end

    return false
  end)

  return ok and found == true
end

function Ebonhold.SelectPerk(spellId)
  if type(spellId) ~= "number" or spellId <= 0 then
    return refuse("PE.PERK_BAD_ID")
  end

  local perks, problem, fn = entry("PerkService", "SelectPerk", "SelectPerk")

  if not perks then
    return false, problem
  end

  local ok, result = pcall(fn, spellId)

  if not ok then return false, report("PE.CALL_FAILED", { fn = "SelectPerk", text = result }) end

  if result == true then return true end

  return refuse(selectCause(spellId), { spell = tostring(spellId) })
end

function Ebonhold.UseCheckpoint(checkpointId)
  if type(checkpointId) ~= "number" or checkpointId <= 0 then
    return refuse("PE.CHECKPOINT_INVALID", { checkpoint = tostring(checkpointId) })
  end

  local checkpoints, problem, fn = entry("CheckpointService", "UseCheckpoint", "UseCheckpoint")

  if not checkpoints then
    return false, problem
  end

  return call("UseCheckpoint", fn, checkpointId)
end

function Ebonhold.ShowEchoes(shown)
  local show = rawget(_G, "SetCollectionsJournalShown")

  if not root() or type(show) ~= "function" then
    return false
  end

  return call("SetCollectionsJournalShown", show, shown and true or false, 1)
end

function Ebonhold.OpenPortals()
  return EbonAPI.Portals.Open()
end

function Ebonhold.InPortal()
  return EbonAPI.Portals.Inside()
end

function Ebonhold.RequestPortals()
  EbonAPI.Actions.RequestPortals()
end

local portalsShown = false

function Ebonhold.ShowOpenPortals(shown)
  local pins, problem, draw = entry("PortalPins", "RefreshWorldMap", "ShowOpenPortals")

  if not pins then
    return false, problem
  end

  portalsShown = shown and true or false
  EbonAPI.PortalMap.Show(portalsShown)

  return call("RefreshWorldMap", draw)
end

EbonAPI:On("SERVER_PORTALS", function()
  if portalsShown then Ebonhold.ShowOpenPortals(true) end
end)

function Ebonhold.ConfirmSpend(spellId, orbs, stay)
  if type(spellId) ~= "number" or spellId <= 0 or type(orbs) ~= "number" or orbs < 1 or orbs % 1 ~= 0 then
    return refuse("PE.SPEND_INVALID", { spell = tostring(spellId), orbs = tostring(orbs) })
  end

  local orbService, problem, fn = entry("OrbService", "ConfirmSpend", "ConfirmSpend")

  if not orbService then
    return false, problem
  end

  if not stay then
    return call("ConfirmSpend", fn, spellId, orbs)
  end

  local close = orbService.CloseJournal
  orbService.CloseJournal = function() end
  local ok, failure = call("ConfirmSpend", fn, spellId, orbs)
  orbService.CloseJournal = close

  return ok, failure
end

local spendBlocker
local spendHandlers = {}
local spendWrapped = false

local function refuseNonFunction(fn)
  if type(fn) ~= "function" then
    return refuse("PE.SPEND_INVALID", { spell = tostring(fn) })
  end
end

function Ebonhold.SetSpendBlocker(fn)
  local refused, problem = refuseNonFunction(fn)

  if refused ~= nil then
    return refused, problem
  end

  spendBlocker = fn

  return true
end

function Ebonhold.OnSpendRequest(fn)
  local refused, problem = refuseNonFunction(fn)

  if refused ~= nil then
    return refused, problem
  end

  spendHandlers[#spendHandlers + 1] = fn

  if spendWrapped then
    return true
  end

  local orbService, problem, original = entry("OrbService", "SpendOn", "SpendOn")

  if not orbService then
    return false, Problems.report(problem)
  end

  orbService.SpendOn = function(...)
    local spellId = ...

    if spendBlocker and spendBlocker(spellId) then
      return nil
    end

    for index = 1, #spendHandlers do
      local ok, result = pcall(spendHandlers[index], spellId)

      if not ok then
        report("PE.CALL_FAILED", { fn = "OnSpendRequest", text = result })
      elseif result then
        return nil
      end
    end

    return original(...)
  end

  spendWrapped = true

  return true
end

function Ebonhold.HasNoGrantedPerk()
  local fn = Ebonhold.ServiceFunction("PerkService", "GetGrantedPerks")

  if not fn then
    return nil
  end

  local ok, result = pcall(fn)

  if not ok or type(result) ~= "table" then
    return nil
  end

  return next(result) == nil
end

function Ebonhold.IsOfferPending()
  local orbService, problem, fn = entry("OrbService", "IsOfferPending", "IsOfferPending")

  if not orbService then
    return nil, problem
  end

  local ok, result = pcall(fn)

  if not ok then return nil, report("PE.CALL_FAILED", { fn = "IsOfferPending", text = result }) end

  return result == true
end

function Ebonhold.CurrentHardmodeTier()
  local pe = root()

  return pe and pe.currentHardmodeTier
end

function Ebonhold.EffectiveHardmodeTier()
  local hardmode = service("HardmodeService")
  local instance = hardmode and type(hardmode.GetInstanceDifficulty) == "function"
    and Lib.safeGet(hardmode.GetInstanceDifficulty)

  if type(instance) == "number" then
    return instance
  end

  return Ebonhold.CurrentHardmodeTier()
end

function Ebonhold.OpenHardmode()
  local window, button = rawget(_G, "HardmodeFrame"), service("HardmodeButton")

  if window and window:IsShown() then return EbonAPI.Windows.front(window) end

  if button then return call("ToggleHardmodeFrame", button:GetScript("OnClick"), button) end
end

function Ebonhold.SkillTreeFrame()
  return frame("skillTreeFrame")
end

function Ebonhold.TalentDatabase()
  local db = _G.TalentDatabase

  if type(db) == "table" and type(db[0]) == "table" and type(db[0].nodes) == "table" then return db end

  return nil, lack("TalentDatabase")
end

local RING_SLACK = 1.1
local well, lent = {}, {}

local function canvasUnit()
  local tree = service("SkillTree")
  local toCanvas = tree and tree.ToCanvas

  if type(toCanvas) ~= "function" then return nil end

  local x0, y0 = toCanvas(0, 0)
  local x1 = toCanvas(1, 0)
  local _, y1 = toCanvas(0, 1)

  if x1 == x0 or y1 == y0 then return nil end

  return x1 - x0, y1 - y0
end

local function wellTiers()
  local tree = service("SkillTree")
  local tiers = tree and tree.InfiniteTiers

  if type(tiers) == "table" and type(tiers.CENTRE) == "table" then return tiers end
end

local function wellShape()
  local body = Ebonhold.Frame("skillTreeSoulAshWell")
  local tiers, db = wellTiers(), Ebonhold.TalentDatabase()
  local unit, rise = canvasUnit()

  if not (body and tiers and db and unit) then return nil end

  if well.body == body then return well end

  local _, _, _, left, top = body:GetPoint(1)
  local ring, x, y = {}

  if not top then return nil end

  for _, node in ipairs(db[0].nodes) do
    if tiers.CENTRE[node.id] then
      local button = not x and Ebonhold.Frame("skillTreeNode" .. node.id)

      ring[#ring + 1] = node

      if button and button._cx and button._cy then
        x, y = node.x + (left - button._cx) / unit, node.y + (top - button._cy) / rise
      end
    end
  end

  if not x then return nil end

  local near, inner = math.huge, {}

  local function reach(node) return math.sqrt((node.x - x) ^ 2 + (node.y - y) ^ 2) end

  for _, node in ipairs(ring) do
    near = math.min(near, reach(node))
  end

  for _, node in ipairs(ring) do
    if reach(node) <= near * RING_SLACK then inner[#inner + 1] = node.id end
  end

  well.body, well.x, well.y, well.radius, well.inner = body, x, y, body:GetWidth() / 2 / unit, inner

  return well
end

local function descend(frame, root, list)
  for _, child in ipairs({ frame:GetChildren() }) do
    list[child] = child:GetFrameLevel() - root
    descend(child, root, list)
  end

  return list
end

local function settle(piece, base)
  piece.frame:SetFrameLevel(base)

  for child, offset in pairs(piece.children) do
    child:SetFrameLevel(base + offset)
  end
end

local function forward(piece, field)
  return function(_, button)
    if piece.out and piece[field] then piece[field](button) end
  end
end

local function hookMouse(piece, frame)
  if piece.hooked[frame] then return end

  piece.hooked[frame] = true
  frame:HookScript("OnMouseDown", piece.down)
  frame:HookScript("OnMouseUp", piece.up)
end

local function lend(frame, parent, x, y, scale, base, press, release)
  local piece = lent[frame]

  if not piece then
    piece = { frame = frame, hooked = {} }
    piece.down, piece.up = forward(piece, "press"), forward(piece, "release")
    lent[frame] = piece
  end

  if not piece.out then
    local home = frame:GetParent()
    local point, anchor, relative, left, top = frame:GetPoint(1)

    piece.children = descend(frame, frame:GetFrameLevel(), {})
    piece.home = { parent = home, point = point, anchor = anchor, relative = relative, left = left, top = top,
      rise = frame:GetFrameLevel() - home:GetFrameLevel(), strata = frame:GetFrameStrata(), scale = frame:GetScale() }
    piece.out = true
    hookMouse(piece, frame)

    for child in pairs(piece.children) do
      hookMouse(piece, child)
    end
  end

  if frame:GetParent() ~= parent then
    frame:SetParent(parent)
    frame:SetFrameStrata(parent:GetFrameStrata())
  end

  piece.press, piece.release = press, release
  frame:SetScale(scale)
  frame:ClearAllPoints()
  frame:SetPoint("CENTER", parent, "TOPLEFT", x / scale, -y / scale)
  settle(piece, base)

  return true
end

function Ebonhold.SkillTreeUnit()
  local unit = canvasUnit()

  if not unit then return nil, lack("SkillTree.ToCanvas") end

  return unit
end

function Ebonhold.SkillTreeMaximized()
  local db = rawget(_G, "ProjectEbonholdDB")

  return type(db) == "table" and db.skillTreeMaximized and true or false
end

local widened = 0

function Ebonhold.WidenSkillTree(extra)
  local tree, journal = frame("skillTreeFrame"), frame("CollectionsJournal")

  if not (tree and journal and tree.normalW) then return false end

  tree.normalW, widened = tree.normalW + extra - widened, extra

  if tree:IsShown() and not Ebonhold.SkillTreeMaximized() then
    local gained = tree.normalW - tree:GetWidth()

    tree:SetWidth(tree.normalW)
    journal:SetWidth(journal:GetWidth() + gained)
  end

  return true
end

function Ebonhold.SoulAshWell()
  local shape = wellShape()

  if not shape then return nil, lack("skillTreeSoulAshWell") end

  return shape.x, shape.y, shape.radius, shape.inner
end

function Ebonhold.SoulAshWellFull()
  local sigil = well.body and well.body.sigil

  return type(sigil) == "table" and sigil:IsShown() and true or false
end

function Ebonhold.ClassMaxed(classId)
  local tiers = wellTiers()

  return tiers and type(tiers.ClassMaxed) == "function" and tiers.ClassMaxed(classId) and true or false
end

function Ebonhold.InfiniteNodeLock(nodeId, rank, rankOf)
  local tiers = wellTiers()
  local reason = tiers and type(tiers.BlockReason) == "function" and tiers.BlockReason(nodeId, rank, rankOf)

  if not reason then return nil end

  local text = type(tiers.BlockText) == "function" and tiers.BlockText(reason, nodeId, rankOf) or nil

  if text and reason == "milestones" and type(tiers.ProgressText) == "function" then
    text = text .. "\n" .. tiers.ProgressText()
  end

  return reason, text
end

function Ebonhold.InfiniteNodeCost(nodeId, base, growth, rank)
  local tiers = wellTiers()

  return tiers and type(tiers.Cost) == "function" and tiers.Cost(nodeId, base, growth, rank) or nil
end

function Ebonhold.LendSoulAshWell(parent, x, y, scale, base, press, release)
  local shape = wellShape()

  return shape and lend(shape.body, parent, x, y, scale, base, press, release) or false
end

function Ebonhold.LendClassHub(classId, parent, x, y, scale, base, press, release)
  local hub = Ebonhold.Frame("skillTreeClassHub" .. classId)

  return hub and lend(hub, parent, x, y, scale, base, press, release) or false
end

function Ebonhold.ReturnSkillTreePieces()
  for frame, piece in pairs(lent) do
    if piece.out then
      local home = piece.home

      piece.out, piece.press, piece.release = false, nil, nil
      frame:SetParent(home.parent)
      frame:SetFrameStrata(home.strata)
      frame:SetScale(home.scale)
      frame:ClearAllPoints()
      frame:SetPoint(home.point, home.anchor, home.relative, home.left, home.top)
      settle(piece, home.parent:GetFrameLevel() + home.rise)
    end
  end
end

function Ebonhold.Utils()
  local utils = _G.utils

  if type(utils) == "table" and utils.EncodeVarInt and utils.Base64Encode then return utils end

  return nil, lack("utils")
end

function Ebonhold.PublishedRunData()
  local published = _G.EbonholdPlayerRunData

  return type(published) == "table" and next(published) ~= nil and published or nil
end

function Ebonhold.OpcodeCS(name)
  local pe = root()

  if not pe or type(pe.CS) ~= "table" then return nil end
  return pe.CS[name]
end

function Ebonhold.SendToServer(opcodeName, body)
  local pe, problem = root()

  if not pe then
    return false, problem
  end

  local send = pe.sendToServer
  local missing = use("sendToServer", type(send) == "function")

  if missing then
    return false, Problems.report(Problems.new("EbonAPI", "SERVER.NO_SEND",
      { opcode = opcodeName, reason = "ProjectEbonhold has no sendToServer function" }, missing))
  end

  local opcode = Ebonhold.OpcodeCS(opcodeName)

  if opcode == nil then
    return false, report("SERVER.NO_SEND", { opcode = opcodeName, reason = "ProjectEbonhold has no opcode of that name" })
  end

  local ok, failed = call("sendToServer", send, opcode, body)

  if not ok then return false, failed end

  Log.trace("send", "EbonAPI", "PE:" .. tostring(opcodeName))

  return true
end

local hooked = {}

local probeNote, probeClock

function Ebonhold.hookProbe(note, clock)
  if type(note) == "function" then
    probeNote = note
    probeClock = type(clock) == "function" and clock or debugprofilestop
  else
    probeNote = nil
  end
end

local function spend(cell, t0, ...)
  cell.spent = cell.spent + (probeClock() - t0)

  return ...
end

local function noted(cell, entry, owner, t0, spent0, ...)
  local note = probeNote

  if note then
    note(entry.shown, entry.key, owner, probeClock() - t0 - (cell.spent - spent0))
  end

  return ...
end

local function layer(entry, wrapper, inner, owner)
  local cell = { spent = 0 }

  local timed = function(...)
    return spend(cell, probeClock(), inner(...))
  end

  return function(...)
    if probeNote then
      local t0 = probeClock()

      return noted(cell, entry, owner, t0, cell.spent, wrapper(timed, ...))
    end

    return wrapper(inner, ...)
  end
end

local function relink(entry)
  local call = entry.original
  local wrappers = entry.wrappers

  for index = #wrappers, 1, -1 do
    local wrapper, inner = wrappers[index], call

    call = layer(entry, wrapper, inner, entry.owners[index])
  end

  entry.call = call
end

local function resolve(path)
  if path == nil then
    return (root())
  elseif type(path) == "string" then
    return (service(path))
  end

  return path
end

local REASONS = {
  no_target = "the function to hook does not exist",
  no_wrapper = "no wrapper function was given",
  already_hooked = "already hooked",
}

local function refuse(marker, path, key, reason)
  local facts = { path = tostring(path), key = tostring(key), reason = REASONS[reason], hook = marker }

  if reason == "already_hooked" then
    return false, Problems.new("EbonAPI", "PE.HOOK_FAILED", facts)
  end

  failures[marker] = facts
  sync("PE.HOOK_FAILED", failures)

  return false, stores["PE.HOOK_FAILED"][marker]
end

local function judge()
  local wanted = {}

  for marker, entry in pairs(hooked) do
    if entry.lost then
      wanted[marker] = { path = entry.shown, key = entry.key, hook = marker }
    end
  end

  sync("PE.HOOK_REPLACED", wanted)
end

local function witness(entry, target)
  local inner = target[entry.name]

  local function seen(before, ...)
    local lost = entry.calls == before

    if lost ~= entry.lost then
      entry.lost = lost
      judge()
    end

    return ...
  end

  entry.top = function(...)
    return seen(entry.calls, inner(...))
  end

  target[entry.name] = entry.top
end

function Ebonhold.Hook(path, key, wrapper, owner)
  local shown = path == nil and "ProjectEbonhold" or path
  local marker = tostring(shown) .. "." .. tostring(key)
  local target = resolve(path)

  if type(target) ~= "table" or type(target[key]) ~= "function" then
    return refuse(marker, shown, key, "no_target")
  end

  if type(wrapper) ~= "function" then
    return refuse(marker, shown, key, "no_wrapper")
  end

  if hooked[marker] then
    local stacked = hooked[marker]

    if owner == nil or Lib.indexOf(stacked.wrappers, wrapper) then
      return refuse(marker, shown, key, "already_hooked")
    end

    local count = #stacked.wrappers + 1

    stacked.wrappers[count] = wrapper
    stacked.owners[count] = owner
    relink(stacked)

    return true
  end

  local original = target[key]
  local entry = { path = path, shown = tostring(shown), key = tostring(key), name = key,
    original = original, wrappers = { wrapper }, owners = { owner or false }, calls = 0, lost = false }

  relink(entry)

  entry.fn = function(...)
    entry.calls = entry.calls + 1

    return entry.call(...)
  end

  target[key] = entry.fn
  hooked[marker] = entry

  if failures[marker] then
    failures[marker] = nil
    sync("PE.HOOK_FAILED", failures)
  end

  return true
end

function Ebonhold.Unhook(owner)
  for _, entry in pairs(hooked) do
    local wrappers, owners = entry.wrappers, entry.owners
    local changed = false

    for index = #wrappers, 1, -1 do
      if owners[index] == owner then
        table.remove(wrappers, index)
        table.remove(owners, index)
        changed = true
      end
    end

    if changed then
      relink(entry)
    end
  end
end

function Ebonhold.VerifyHooks()
  local pieces = EbonAPI.PerfPieces

  for _, entry in pairs(hooked) do
    local target = resolve(entry.path)
    local current = type(target) == "table" and target[entry.name]

    if current and pieces then
      current = pieces.original(target, entry.name, current)
    end

    if type(target) == "table" and current ~= entry.fn and current ~= entry.top then
      if type(current) == "function" then
        witness(entry, target)
      else
        entry.lost = true
      end
    end
  end

  judge()
end

function Ebonhold.IsHooked(path, key)
  if path == nil then
    path = "ProjectEbonhold"
  end

  Ebonhold.VerifyHooks()

  return hooked[tostring(path) .. "." .. tostring(key)] ~= nil
end

function Ebonhold.LinkMethod()
  if type(_G.EbonholdOpenURL) == "function" then
    return "open"
  end

  if type(_G.CopyToClipboard) == "function" then
    return "copy"
  end

  return nil
end

function Ebonhold.OpenLink(url)
  local method = Ebonhold.LinkMethod()

  if not method or not Lib.safeCall(method == "open" and _G.EbonholdOpenURL or _G.CopyToClipboard, url) then return nil end

  return method
end

function Ebonhold.LinkTip()
  local method = Ebonhold.LinkMethod()

  if method == "open" then
    return L.LINK_TIP_OPEN
  elseif method == "copy" then
    return L.LINK_TIP_COPY
  end

  return nil
end

local function checkUrl(url, who)
  local bad = url == "" and "an empty string" or type(url) ~= "string" and type(url) or nil

  if bad then
    error(who .. " expects a URL text, got " .. bad, 3)
  end
end

function EbonAPI:OpenLink(url)
  checkUrl(url, "EbonAPI:OpenLink")

  return Ebonhold.OpenLink(url)
end

function Handle:OpenLink(url)
  checkUrl(url, "EbonAPI: " .. self.addonName .. ": api:OpenLink")

  return Ebonhold.OpenLink(url)
end

for _, name in pairs({ "LinkMethod", "LinkTip" }) do
  EbonAPI[name] = function(_)
    return Ebonhold[name]()
  end

  Handle[name] = EbonAPI[name]
end

local PROBES = {
  { "ProjectEbonhold", Ebonhold.IsPresent },
  { "Objectives", Ebonhold.Objectives },
  { "Checkpoints", Ebonhold.Checkpoints },
  { "Hardmode", Ebonhold.Hardmode },
  { "Perks", Ebonhold.Perks },
  { "PerkDatabase", Ebonhold.PerkDatabase },
  { "PerkUI", Ebonhold.PerkUI },
  { "Orbs", Ebonhold.Orbs },
  { "EchoJournal", Ebonhold.EchoJournal },
  { "PlayerRun", Ebonhold.PlayerRun },
  { "SkillTree", Ebonhold.SkillTree },
  { "SkillTreeFrame", Ebonhold.SkillTreeFrame },
  { "TalentDatabase", Ebonhold.TalentDatabase },
  { "Utils", Ebonhold.Utils },
  { "RequestLoadout", Ebonhold.CanRequestLoadout },
}

function Ebonhold.Check()
  local wanted, users, needs = {}, {}, {}
  local names = EbonAPI:AddonNames()

  for index = 1, #names do
    local list = Problems.requires(names[index])

    if list then
      users[#users + 1] = names[index]

      for position = 1, #list do
        local piece = list[position]

        if not EbonAPI:HasFeature(piece) then
          local who = needs[piece] or {}

          needs[piece] = who

          who[#who + 1] = names[index]
        end
      end
    end
  end

  if next(needs) then
    if root() then
      for piece, who in pairs(needs) do
        wanted[piece] = { piece = piece, feature = concat(who, ", ") }
      end
    else
      wanted.ProjectEbonhold = { piece = "ProjectEbonhold", feature = concat(users, ", ") }
    end
  end

  sync("PE.MISSING", wanted)
  Ebonhold.VerifyHooks()
end

function Ebonhold.Detect()
  for index = 1, #PROBES do
    local probe = PROBES[index]

    EbonAPI:RegisterFeature(probe[1], Lib.safeGet(probe[2]) and true or false)
  end

  local pe = root()

  EbonAPI:RegisterFeature("sendToServer", pe ~= nil and type(pe.sendToServer) == "function")
  EbonAPI:RegisterFeature("openLink", Ebonhold.LinkMethod() ~= nil)
  Ebonhold.Check()

  return EbonAPI:Features()
end

EbonAPI:On("READY", Ebonhold.Check)

local ready = false

function Ebonhold.Settle()
  local features = Ebonhold.Detect()

  if not ready then
    ready = true
    EbonAPI:Emit("EBONHOLD_READY", features)
  end
end

EbonAPI:DeclareSticky("EBONHOLD_READY")

function Ebonhold.Summary()
  local features = EbonAPI:Features()
  local present, missing = {}, {}

  for _, name in pairs(Lib.sortedKeys(features)) do
    if features[name] then
      present[#present + 1] = name
    else
      missing[#missing + 1] = name
    end
  end

  return present, missing
end

function Handle:HookEbonhold(path, key, wrapper)
  return Ebonhold.Hook(path, key, wrapper, self.addonName)
end

EbonAPI:AddTeardown(function(handle)
  Ebonhold.Unhook(handle.addonName)
end)

function Handle:Ebonhold()
  return Ebonhold
end

do
  local hooksecurefunc, GetSpellInfo = hooksecurefunc, GetSpellInfo
  local tonumber, ipairs, format = tonumber, ipairs, string.format
  local find, sub, lower = string.find, string.sub, string.lower
  local WAIT = 0.25
  local box, missing

  local function rarity(entry, quality, hex)
    local data = EbonAPI.ClientData
    local card = data.Quality(entry and entry.quality) or data.Quality(quality)
    if card then return card end
    hex = hex and lower(hex)
    for _, each in ipairs(data.Qualities()) do
      if each.hex == hex then return each end
    end
    return data.Quality(0)
  end

  local function echoLink(spellId, quality, hex)
    local id = tonumber(spellId)
    local entry = EbonAPI.EchoCatalog.Entry(id)
    local item = entry and entry.isTome and entry.requiredSpell
    if item then
      local itemLink = EbonAPI.ClientData.ItemLink(item)
      if itemLink then return itemLink end
      if itemLink == false then
        missing = true
        return nil
      end
    end
    local name = GetSpellInfo(id)
    if not name then return nil end
    return format("|cff%s|Hspell:%d|h[%s]|h|r", rarity(entry, quality, hex).hex, id, name)
  end

  local function relink(text)
    text = text:gsub("{echo:(%d+):(%d+)}", function(id, quality) return echoLink(id, tonumber(quality)) end)
    return (text:gsub("|c%x%x(%x%x%x%x%x%x)|Hecho:(%d+)|h%[.-%]|h|r", function(hex, id) return echoLink(id, nil, hex) end))
  end

  local function convert(editBox)
    local text = editBox:GetText()
    if not text or not find(text, "echo:", 1, true) then return end
    missing = false
    local cursor = editBox:GetCursorPosition()
    local before = relink(sub(text, 1, cursor))
    local new = before .. relink(sub(text, cursor + 1))
    if new ~= text then
      editBox:SetText(new)
      editBox:SetCursorPosition(#before)
    end
    if missing then
      box = editBox
      EbonAPI.Bus.after("EbonAPI:echo.link", WAIT, function() convert(box) end)
    end
  end

  hooksecurefunc("ChatEdit_OnTextChanged", convert)
end
