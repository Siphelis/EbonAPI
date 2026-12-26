local T = EbonAPI.Talents
local Channel, Bus, Keys, Share = EbonAPI.Channel, EbonAPI.Bus, EbonAPI.Keys, EbonAPI.Share

local pairs, ipairs, select, time, tonumber = pairs, ipairs, select, time, tonumber
local match, gmatch, find, sub, format, concat = string.match, string.gmatch, string.find, string.sub, string.format, table.concat
local floor, min, max = math.floor, math.min, math.max

local ROLE_OF = { Tank = "tank", Survivability = "tank", Healer = "healer", Caster = "dps", Melee = "dps", Ranged = "dps" }
T.ROLES = { "tank", "healer", "dps" }

local ADDON, OP, CLOCK = "Talents", "T", "EbonAPI:talents"
local TREE, GLYPHS = "T", "G"
local DAY, PERIOD, KEPT = 86400, 15 * 86400, 2
local JOIN_DELAY, CHANGE_DELAY = 30, 300
local CROWD = 10000
local REF = Keys.REF
local DIGITS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
local BASE = #DIGITS
local SPELLS = {}
for index = 1, 6 do SPELLS[index] = 2 ^ 24 end

local CLASSES = {
  WARRIOR = "w", PALADIN = "p", HUNTER = "h", ROGUE = "r", PRIEST = "i",
  DEATHKNIGHT = "k", SHAMAN = "s", MAGE = "m", WARLOCK = "l", DRUID = "d",
}
local ROLES = { tank = "t", healer = "h", dps = "d", t = "tank", h = "healer", d = "dps" }
local MARK = "[wphriksmld][thd]"
local NAME = "^[" .. TREE .. GLYPHS .. "]" .. MARK .. "%w+$"
local LINE = "^(" .. MARK .. "):([%w_%-]*),([%w_%-]*)$"

local enabled, cleaned = false, nil
local held, sizes = nil, nil
local tallies, decoded = {}, {}

for _, letter in pairs(CLASSES) do Keys.setApart(ADDON .. letter) end

local function store()
  held = held or EbonAPI.DB.store("EbonAPI", { account = { voices = {} }, character = { voice = {} } })

  return held
end

local function period()
  return floor(time() / PERIOD)
end

local function ownClass()
  return CLASSES[select(2, UnitClass("player"))]
end

local function pack(values, limits)
  local digits = {}

  for index, limit in ipairs(limits) do
    local rest = values[index] or 0

    for at = 1, #digits do
      local value = digits[at] * limit + rest

      digits[at], rest = value % BASE, floor(value / BASE)
    end

    while rest > 0 do digits[#digits + 1], rest = rest % BASE, floor(rest / BASE) end
  end

  for at, digit in ipairs(digits) do digits[at] = sub(DIGITS, digit + 1, digit + 1) end

  return concat(digits)
end

local function unpackCode(code, limits)
  local digits, values = {}, {}

  for at = 1, #code do digits[at] = find(DIGITS, sub(code, at, at), 1, true) - 1 end

  for index = #limits, 1, -1 do
    local limit, rest = limits[index], 0

    for at = #digits, 1, -1 do
      local value = rest * BASE + digits[at]

      digits[at], rest = floor(value / limit), value % limit
    end

    values[index] = rest
  end

  return values
end

local function treeSizes()
  if not sizes then
    sizes = {}

    for pos, entry in ipairs(T.Layout()) do sizes[pos] = entry.max + 1 end
  end

  return sizes
end

local function readTree(code)
  local ranks = unpackCode(code, treeSizes())

  return T.Sum(ranks) == T.MAX and not T.Check(ranks, T.MAX) and ranks
end

local function readGlyphs(code)
  local spells = unpackCode(code, SPELLS)

  for _, spell in ipairs(spells) do
    if not GetSpellInfo(spell) then return false end
  end

  return spells
end

local function add(tally, voice, by)
  for ref in gmatch(match(voice, "^(.*),"), "[^,]+") do tally[ref] = (tally[ref] or 0) + by end
end

local function tallyOf(class)
  local tally = tallies[class]

  if not tally then
    tally = {}
    tallies[class] = tally

    for _, voice in pairs(store().account.voices[class] or {}) do add(tally, voice, 1) end
  end

  return tally
end

local function clean()
  local current = period()

  if cleaned == current then return end

  cleaned, tallies = current, {}

  for _, letter in pairs(CLASSES) do
    for _, name in ipairs(Keys.names(ADDON .. letter)) do
      if tonumber(Keys.get(ADDON .. letter, name)) < (current - KEPT) * CROWD then Share.remove(ADDON .. letter, name) end
    end
  end

  for _, box in pairs(store().account.voices) do
    for who, voice in pairs(box) do
      if tonumber(match(voice, "%d+$")) < current - KEPT then box[who] = nil end
    end
  end
end

local function learn(name, sender)
  local class, current = sub(name, 2, 2), period() * CROWD
  local state = tonumber(Keys.get(ADDON .. class, name) or 0)
  local heard = current + min(CROWD - 1, max(1, tallyOf(class)[Keys.ref(name)] or 0))

  if heard > state then Share.learn(ADDON .. class, name, format("%d", heard), sender) end
end

local function hear(kind, mark, item)
  if item == "" or #item == REF then return item, Keys.named(ADDON .. sub(mark, 1, 1), item) end

  local name = kind .. mark .. item

  if #name > Keys.NAME_MAX or not find(name, NAME) then return "" end

  return Keys.ref(name), name
end

local function record(sender, mark, tree, glyphs)
  local class = sub(mark, 1, 1)
  local box, tally = store().account.voices[class], tallyOf(class)
  local who = sender .. ":" .. sub(mark, 2)

  if box[who] then add(tally, box[who], -1) end

  box[who] = tree .. "," .. glyphs .. "," .. period()
  add(tally, box[who], 1)

  if class == ownClass() then EbonAPI:Emit("TALENTS_SHARED") end
end

local function onLine(sender, body)
  local mark, tree, glyphs = match(body or "", LINE)

  if not enabled or not mark or not store().account.voices[sub(mark, 1, 1)] then return end

  clean()

  local first, treeName = hear(TREE, mark, tree)
  local second, glyphName = hear(GLYPHS, mark, glyphs)

  record(sender, mark, first, second)

  if treeName then learn(treeName, sender) end
  if glyphName then learn(glyphName, sender) end
end

local function wanted(name, theirs, mine)
  local at, current = floor(tonumber(theirs) / CROWD), period()

  return find(name, NAME) ~= nil and sub(name, 2, 2) == ownClass() and at >= current - KEPT and at <= current + 1
    and (mine == nil or tonumber(theirs) > tonumber(mine))
end

function T.Role()
  local count = { tank = 0, healer = 0, dps = 0 }

  for _, part in ipairs({ EbonAPI.State.GetOwned(), EbonAPI.State.GetLocked() }) do
    for _, perk in ipairs(part and part.perks or {}) do
      for family in pairs(EbonAPI.EchoCatalog.Families(perk.spellId)) do
        local role = ROLE_OF[family]

        if role then count[role] = count[role] + 1 end
      end
    end
  end

  local best

  for _, role in ipairs(T.ROLES) do
    if count[role] > 0 and (not best or count[role] > count[best]) then best = role end
  end

  return best
end

local function send()
  if not Channel.isJoined() or UnitLevel("player") < 80 then return end

  local role, ranks, spells = T.Role(), T.Learned(), T.Glyphs()

  if not role then return end

  local mark = ownClass() .. ROLES[role]
  local tree = ranks and T.Sum(ranks) == T.MAX and TREE .. mark .. pack(ranks, treeSizes()) or nil
  local glyphs = spells and GLYPHS .. mark .. pack(spells, SPELLS) or nil

  if not tree and not glyphs then return end

  local first, second = tree and Keys.ref(tree) or "", glyphs and Keys.ref(glyphs) or ""
  local sent, voice = store().char.voice, first .. "," .. second .. "," .. floor(time() / DAY)
  local function item(name, ref) return name and not Keys.get(ADDON .. ownClass(), name) and sub(name, 4) or ref end
  local body = mark .. ":" .. item(tree, first) .. "," .. item(glyphs, second)

  record(UnitName("player"), mark, first, second)

  if tree then learn(tree) end
  if glyphs then learn(glyphs) end

  if sent[role] ~= voice and Channel.say("EbonAPI", OP, body) then sent[role] = voice end
end

local function sendSoon()
  Bus.after(CLOCK, JOIN_DELAY, send)
end

local function sendLater()
  Bus.after(CLOCK, CHANGE_DELAY, send)
end

local function dropOldKeys()
  for _, name in ipairs(Keys.names(ADDON)) do Share.remove(ADDON, name) end

  store().account.voices = { [ownClass()] = {} }

  return true
end

function T.Enable()
  if enabled then return false end

  enabled = true

  store():MigrateOnce("talents-by-class", nil, dropOldKeys)

  local voices = store().account.voices

  voices[ownClass()] = voices[ownClass()] or {}

  clean()
  Share.follow(ADDON .. ownClass(), wanted)

  EbonAPI:On("CHANNEL_JOINED", sendSoon)

  for _, event in ipairs({ "PLAYER_TALENT_UPDATE", "GLYPH_ADDED", "GLYPH_REMOVED", "GLYPH_UPDATED" }) do
    Bus.onCore(event, sendLater)
  end

  sendSoon()

  return true
end

local function shared(kind, field, read)
  clean()

  local addon, tally, out = ADDON .. ownClass(), tallyOf(ownClass()), {}

  for _, name in ipairs(Keys.names(addon)) do
    if sub(name, 1, 1) == kind then
      if decoded[name] == nil then decoded[name] = read(sub(name, 4)) or false end

      if decoded[name] then
        out[#out + 1] = {
          role = ROLES[sub(name, 3, 3)], n = max(1, tally[Keys.ref(name)] or 0, Keys.get(addon, name) % CROWD),
          [field] = decoded[name],
        }
      end
    end
  end

  return out
end

function T.Trees()
  return shared(TREE, "ranks", readTree)
end

function T.GlyphSets()
  return shared(GLYPHS, "spells", readGlyphs)
end

Channel.on("EbonAPI", OP, onLine)

EbonAPI:On("SHARE_KEY_CHANGED", function(_, addon)
  if addon == ADDON .. ownClass() then EbonAPI:Emit("TALENTS_SHARED") end
end)
