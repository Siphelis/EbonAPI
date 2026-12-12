local EbonAPI = EbonAPI

local GuildBankPages = {}
EbonAPI.GuildBankPages = GuildBankPages

local PAGE_TABS = 6

local state
local subs = EbonAPI.Listeners.new()
local hooked = false

local tonumber, type, rawget = tonumber, type, rawget

function GuildBankPages.Available()
  return type(rawget(_G, "GuildBankSetPage")) == "function"
end

function GuildBankPages.Decode(hex)
  if type(hex) ~= "string" then return nil end
  local bytes, pos = {}, 1
  for i = 1, #hex - 1, 2 do
    bytes[#bytes + 1] = tonumber(hex:sub(i, i + 1), 16)
  end
  local function u8()
    local v = bytes[pos] or 0
    pos = pos + 1
    return v
  end
  local function u16() return u8() + u8() * 256 end
  local function u32() return u16() + u16() * 65536 end

  local kind = u8()
  if kind ~= 1 then return nil end
  local page, purchased, max = u8(), u8(), u8()
  return { kind = 1, page = page, purchased = purchased, max = max, nextCost = u32() }
end

local function onPacket(hex)
  local packet = GuildBankPages.Decode(hex)
  if not packet then return end
  state = packet
  subs:fire(GuildBankPages.State())
end

function GuildBankPages.State()
  if not state then return nil end
  return { page = state.page, purchased = state.purchased, max = state.max, perPage = PAGE_TABS, nextCost = state.nextCost }
end

function GuildBankPages.Usable(page)
  if not state or type(page) ~= "number" then return false end
  local first = page * PAGE_TABS
  if state.purchased > first then return true end
  local leader = rawget(_G, "IsGuildLeader")
  return type(leader) == "function" and leader() and state.purchased == first and first < state.max and true or false
end

function GuildBankPages.Last()
  if not state then return nil end
  local last = 0
  for page = 0, math.ceil(state.max / PAGE_TABS) - 1 do
    if GuildBankPages.Usable(page) then last = page end
  end
  return last
end

function GuildBankPages.Request(page)
  if not GuildBankPages.Available() or not state then return false end
  if page == state.page or page < 0 or not GuildBankPages.Usable(page) then return false end
  rawget(_G, "GuildBankSetPage")(page)
  return true
end

function GuildBankPages.Subscribe(fn)
  if type(fn) ~= "function" then return false end
  return subs:add(fn)
end

local function hook()
  if hooked or type(rawget(_G, "GuildBank_OnPacket")) ~= "function" then return false end
  hooked = true
  hooksecurefunc("GuildBank_OnPacket", onPacket)
  return true
end

local function onAddonLoaded(name)
  if name ~= "ProjectEbonhold" then return end
  EbonAPI.Bus.offCore("ADDON_LOADED", onAddonLoaded)
  hook()
end

if not hook() then
  EbonAPI.Bus.onCore("ADDON_LOADED", onAddonLoaded)
end
