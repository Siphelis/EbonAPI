EbonAPI = EbonAPI or {}
EbonAPI.Settings = {}

local Settings = EbonAPI.Settings
local DB = EbonAPI.DB
local Version = EbonAPI.Version
local Options = EbonAPI.Options
local Parameters = EbonAPI.Parameters
local Palette = EbonAPI.Palette
local Skins = EbonAPI.Skins
local Buttons = EbonAPI.MinimapButtons
local Modules = EbonAPI.ModuleLoader
local Kit = EbonAPI.Kit
local Window = EbonAPI.Window
local L = EbonAPI.L

local ipairs = ipairs
local format, concat = string.format, table.concat

local NAME = EbonAPI.name

local debugTarget = NAME

local function T(key)
  return function()
    return L[key]
  end
end

function Settings.addons()
  local names = EbonAPI:AddonNames()

  if #names == 0 then
    return L.UI_ADDONS_NONE
  end

  local lines = {}

  for _, name in ipairs(names) do
    -- A module follows EbonAPI's version: no number of its own, no update line.
    local own = Modules.owns(name)
    local version = not own and GetAddOnMetadata and GetAddOnMetadata(name, "Version")
    local latest = not own and Version.available(name)
    local line = name

    if version and latest then
      line = format(L.VERSION_UPDATE, name, version, latest)
    elseif version then
      line = name .. " " .. version
    end

    if Options.has(name) then
      line = line .. "  " .. Palette.code("muted") .. L.UI_ADDONS_IN_WINDOW .. "|r"
    end

    lines[#lines + 1] = line
  end

  return concat(lines, "\n")
end

function Settings.setDebugTarget(name)
  debugTarget = name or NAME
end

local function range(order, key, name, desc)
  local entry = Parameters.entry(name)

  return {
    type = "range", order = order, name = T(key), desc = desc and T(desc) or nil,
    min = entry.min, max = entry.max, step = entry.step, isPercent = entry.isPercent,
  }
end

local function notPending()
  return not Modules.pending()
end

local MODULE_STATES = {
  off = "UI_MODULE_OFF",
  error = "UI_MODULE_ERROR",
  legacy = "UI_MODULE_LEGACY",
  not_loaded = "UI_MODULE_NOT_LOADED",
}

function Settings.moduleState(name)
  local state = Modules.state(name)
  local reason = state.reason

  if state.loaded then
    return L.UI_MODULE_LOADED
  elseif MODULE_STATES[reason] then
    return L[MODULE_STATES[reason]]
  end

  return format(L.UI_MODULE_FAILED, _G["ADDON_" .. reason] or reason)
end

local function moduleCard(module, order)
  local name = module.name

  return {
    type = "group", inline = true, order = order,
    -- The card carries the module's own name, not the `.toc` title (a fixed color and the "EbonAPI - " prefix
    -- that groups the addon list): the window's colors follow the interface color.
    name = module.key,
    args = {
      enabled = {
        type = "toggle", order = 1, name = T("UI_MODULE_ENABLE"), desc = T("UI_MODULES_DESC"),
        get = function()
          return EbonAPI:IsModuleEnabled(name)
        end,
        set = function(_, value)
          EbonAPI:SetModuleEnabled(name, value)
        end,
      },
      about = {
        type = "description", order = 2, fontSize = "medium",
        name = function()
          local state = Palette.code("muted") .. Settings.moduleState(name) .. "|r"

          return module.notes and (module.notes .. "\n" .. state) or state
        end,
      },
    },
  }
end

local function modulesPage()
  local args = {
    pending = {
      type = "description", order = 1, fontSize = "medium", name = T("UI_MODULES_PENDING"), hidden = notPending,
    },
    reload = {
      type = "execute", order = 2, name = T("UI_RELOAD"), hidden = notPending,
      func = function()
        ReloadUI()
      end,
    },
  }
  local modules = Modules.list()

  if #modules == 0 then
    args.none = { type = "description", order = 3, fontSize = "medium", name = T("UI_MODULES_NONE") }
  end

  for index, module in ipairs(modules) do
    args["module_" .. module.name] = moduleCard(module, 2 + index)
  end

  return args
end

local function noAddons()
  return { type = "description", order = 1, fontSize = "medium", name = T("UI_ADDONS_NONE") }
end

Settings.tree = {
  type = "group",
  name = T("UI_NAME"),
  args = {
    general = {
      type = "group", order = 1, name = T("UI_GENERAL"),
      args = {
        minimap = {
          type = "group", inline = true, order = 2, name = T("UI_MINIMAP"),
          args = {
            always = {
              type = "toggle", order = 1, name = T("UI_MINIMAP_ALWAYS"), desc = T("UI_MINIMAP_ALWAYS_DESC"),
              get = function()
                return Buttons.alwaysShown()
              end,
              set = function(_, value)
                Buttons.setAlwaysShown(value)
              end,
            },
            lock = {
              type = "toggle", order = 2, name = T("UI_MINIMAP_LOCK"),
              get = function()
                return Buttons.isLocked(NAME)
              end,
              set = function(_, value)
                Buttons.setLocked(NAME, value)
              end,
            },
            reset = {
              type = "execute", order = 3, name = T("UI_MINIMAP_RESET"),
              func = function()
                Buttons.reset(NAME)
              end,
            },
          },
        },
        journal = {
          type = "group", inline = true, order = 3, name = T("UI_JOURNAL"),
          args = {
            prestigeAlert = {
              type = "toggle", order = 1, name = T("UI_PRESTIGE_ALERT"), desc = T("UI_PRESTIGE_ALERT_DESC"),
              get = function()
                return EbonAPI.PrestigeAlert.isHidden()
              end,
              set = function(_, value)
                EbonAPI.PrestigeAlert.setHidden(value)
              end,
            },
            tormentSlider = {
              type = "toggle", order = 2, name = T("UI_TORMENT_RANGE"), desc = T("UI_TORMENT_RANGE_DESC"),
              get = function()
                return EbonAPI.TormentSlider.isOn()
              end,
              set = function(_, value)
                EbonAPI.TormentSlider.setOn(value)
              end,
            },
            tormentArabic = {
              type = "toggle", order = 3, name = T("UI_TORMENT_ARABIC"), desc = T("UI_TORMENT_ARABIC_DESC"),
              get = function()
                return EbonAPI.Numerals.isArabic()
              end,
              set = function(_, value)
                EbonAPI.Numerals.setArabic(value)
              end,
            },
          },
        },
        statusLine = {
          type = "group", inline = true, order = 4, name = T("UI_STATUS_LINE"),
          args = {
            showSpeed = {
              type = "toggle", order = 1, name = T("UI_SHOW_SPEED"), desc = T("UI_SHOW_SPEED_DESC"),
              get = function()
                return Parameters.statusShown("showSpeed")
              end,
              set = function(_, value)
                Parameters.setStatusShown("showSpeed", value)
              end,
            },
            showFps = {
              type = "toggle", order = 2, name = T("UI_SHOW_FPS"), desc = T("UI_SHOW_FPS_DESC"),
              get = function()
                return Parameters.statusShown("showFps")
              end,
              set = function(_, value)
                Parameters.setStatusShown("showFps", value)
              end,
            },
          },
        },
      },
    },
    appearance = {
      type = "group", order = 2, name = T("UI_APPEARANCE"),
      get = function(info)
        return Parameters.value(nil, info[#info])
      end,
      set = function(info, value)
        Parameters.setPlayer(info[#info], value)
      end,
      args = {
        skin = {
          type = "group", inline = true, order = 0, name = T("UI_SKIN"),
          args = {
            choice = {
              type = "select", order = 1, name = T("UI_SKIN_ACTIVE"), desc = T("UI_SKIN_DESC"),
              values = function()
                local values = {}

                for _, name in ipairs(Skins.list()) do
                  values[name] = name
                end

                return values
              end,
              sorting = function()
                return Skins.list()
              end,
              get = function()
                return Skins.chosen()
              end,
              set = function(_, name)
                Skins.choose(name)
              end,
            },
            huntAnimation = {
              type = "toggle", order = 2, name = T("UI_SKIN_HUNT_ANIMATION"), desc = T("UI_SKIN_HUNT_ANIMATION_DESC"),
              get = function()
                return Parameters.huntAnimation()
              end,
              set = function(_, value)
                Parameters.setHuntAnimation(value)
              end,
            },
            prestigeAnimation = {
              type = "toggle", order = 3, name = T("UI_SKIN_PRESTIGE_ANIMATION"), desc = T("UI_SKIN_PRESTIGE_ANIMATION_DESC"),
              get = function()
                return Parameters.prestigeAnimation()
              end,
              set = function(_, value)
                Parameters.setPrestigeAnimation(value)
              end,
            },
            backgroundAnimations = {
              type = "toggle", order = 4, name = T("UI_SKIN_ANIMATIONS"), desc = T("UI_SKIN_ANIMATIONS_DESC"),
              get = function()
                return Parameters.backgroundAnimations()
              end,
              set = function(_, value)
                Parameters.setBackgroundAnimations(value)
              end,
            },
            pending = {
              type = "description", order = 5, fontSize = "medium",
              name = function()
                return format(L.UI_SKIN_PENDING, Skins.chosen())
              end,
              hidden = function()
                return not Skins.pending()
              end,
            },
            reload = {
              type = "execute", order = 6, name = T("UI_RELOAD"),
              hidden = function()
                return not Skins.pending()
              end,
              func = function()
                ReloadUI()
              end,
            },
          },
        },
        colors = {
          type = "group", inline = true, order = 1, name = T("UI_COLORS"),
          get = function(info)
            return Palette.unpackColor(Parameters.value(nil, info[#info]))
          end,
          set = function(info, r, g, b)
            Parameters.setPlayer(info[#info], Palette.packColor(r, g, b))
          end,
          args = {
            background = { type = "color", order = 1, name = T("UI_BACKGROUND") },
            accent = { type = "color", order = 2, name = T("UI_ACCENT") },
          },
        },
        windows = {
          type = "group", inline = true, order = 2, name = T("UI_WINDOWS"),
          args = {
            scale = range(1, "UI_SCALE", "scale"),
            opacity = range(2, "UI_OPACITY", "opacity"),
            shadow = range(3, "UI_SHADOW", "shadow"),
            corners = range(4, "UI_CORNERS", "corners", "UI_CORNERS_DESC"),
          },
        },
        layout = {
          type = "group", inline = true, order = 3, name = T("UI_LAYOUT"),
          args = {
            tabs = {
              type = "select", order = 1, name = T("UI_TABS"),
              values = function()
                return { LEFT = L.UI_TABS_LEFT, RIGHT = L.UI_TABS_RIGHT }
              end,
              sorting = { "LEFT", "RIGHT" },
            },
            locked = { type = "toggle", order = 2, name = T("UI_LOCK") },
          },
        },
        windowsReset = {
          type = "execute", order = 4, name = T("UI_WINDOWS_RESET"), desc = T("UI_WINDOWS_RESET_DESC"),
          func = function()
            EbonAPI.Windows.reset()
          end,
        },
        defaults = {
          type = "execute", order = 5, name = T("UI_DEFAULTS"), desc = T("UI_DEFAULTS_DESC"),
          func = function()
            Parameters.resetPlayer()
          end,
        },
      },
    },
    perfpage = {
      type = "group", order = 4, name = T("UI_PERF"),
      args = {
        page = {
          type = "description", order = 1, fontSize = "medium", view = "kit",
          name = T("UI_PERF"),
          build = function(parent, width, height)
            return EbonAPI.PerfPage.build(parent, width, height)
          end,
        },
      },
    },
    sendqueue = {
      type = "group", order = 5, name = T("UI_SENDQUEUE"), desc = T("UI_SENDQUEUE_DESC"),
      args = {},
      opens = function()
        EbonAPI.QueueView.open()
      end,
    },
    modules = {
      type = "group", order = 7, name = T("UI_MODULES"),
      args = modulesPage(),
    },
    addons = {
      type = "group", order = 3, name = T("UI_ADDONS"),
      args = { none = noAddons() },
    },
    problems = {
      type = "group", order = 6, name = T("CENTER_TITLE"),
      hidden = function()
        local Center = EbonAPI.Center

        if Center then
          Center.ensure()
        end

        return false
      end,
      args = {},
    },
  },
}

local function metadata(name, field)
  local value = GetAddOnMetadata and GetAddOnMetadata(name, field)

  return type(value) == "string" and value ~= "" and value or nil
end

function Settings.addonTitle(name)
  -- A module has no version of its own: the name alone.
  local version = not Modules.owns(name) and metadata(name, "Version")

  return version and (name .. " " .. version) or name
end

function Settings.addonAbout(name)
  local lines = {}
  local notes, author = metadata(name, "Notes"), metadata(name, "Author")
  local latest = Version.available(name)
  local link = EbonAPI:AddonLink(name)

  if notes then
    lines[#lines + 1] = notes
  end

  if author then
    lines[#lines + 1] = Palette.code("muted") .. format(L.UI_ADDON_AUTHOR, author) .. "|r"
  end

  if latest then
    lines[#lines + 1] = Palette.code("heading") .. format(L.UI_ADDON_UPDATE, latest) .. "|r"
  end

  if link and not EbonAPI:LinkMethod() then
    lines[#lines + 1] = link
  end

  return concat(lines, "\n")
end

local function noMinimap(name)
  return function()
    return not Buttons.has(name)
  end
end

local function notOnMinimap(name)
  return function()
    return Buttons.display(name) ~= "BUTTON"
  end
end

local function cardTitle(name)
  return function()
    local icon = EbonAPI:AddonIcon(name)
    local title = Settings.addonTitle(name)

    return icon and format("|T%s:0|t %s", icon, title) or title
  end
end

local function minimapControls(args, name, order)
  args.minimap = {
    type = "select", order = order, name = T("UI_MINIMAP"), desc = T("UI_MINIMAP_DESC"),
    values = function()
      return { BUTTON = L.UI_MINIMAP_BUTTON, GROUP = L.UI_MINIMAP_GROUP, HIDDEN = L.UI_MINIMAP_HIDDEN }
    end,
    sorting = { "BUTTON", "GROUP", "HIDDEN" },
    hidden = noMinimap(name),
    get = function()
      return Buttons.display(name)
    end,
    set = function(_, value)
      Buttons.setDisplay(name, value)
    end,
  }
  args.minimapLock = {
    type = "toggle", order = order + 1, name = T("UI_MINIMAP_LOCK"),
    hidden = noMinimap(name),
    disabled = notOnMinimap(name),
    get = function()
      return Buttons.isLocked(name)
    end,
    set = function(_, value)
      Buttons.setLocked(name, value)
    end,
  }
  args.minimapReset = {
    type = "execute", order = order + 2, name = T("UI_MINIMAP_RESET"),
    hidden = noMinimap(name),
    disabled = notOnMinimap(name),
    func = function()
      Buttons.reset(name)
    end,
  }

  return args
end

local function addonCard(name, order)
  return {
    type = "group", inline = true, order = order,
    name = cardTitle(name),
    args = minimapControls({
      about = {
        type = "description", order = 1, fontSize = "medium",
        name = function()
          return Settings.addonAbout(name)
        end,
        hidden = function()
          return Settings.addonAbout(name) == ""
        end,
      },
      settings = {
        type = "execute", order = 2, name = T("UI_ADDON_SETTINGS"),
        hidden = function()
          return not Options.has(name)
        end,
        func = function()
          EbonAPI:OpenOptions(name)
        end,
      },
      link = {
        type = "execute", order = 3,
        name = function()
          local latest = Version.available(name)

          return latest and format(L.UI_ADDON_DOWNLOAD, latest) or L.UI_ADDON_LINK
        end,
        desc = function()
          return EbonAPI:LinkTip()
        end,
        hidden = function()
          return not (EbonAPI:AddonLink(name) and EbonAPI:LinkMethod())
        end,
        func = function()
          EbonAPI:OpenLink(EbonAPI:AddonLink(name))
        end,
      },
    }, name, 4),
  }
end

function Settings.rebuildAddons()
  local args = Settings.tree.args.addons.args

  for key in pairs(args) do
    args[key] = nil
  end

  if Skins.value("page.addons") == "LIST" then
    args.list = {
      type = "description", order = 1, fontSize = "medium",
      name = function()
        return Settings.addons()
      end,
    }

    for index, name in ipairs(EbonAPI:AddonNames()) do
      args["minimap_" .. name] = {
        type = "group", inline = true, order = 1 + index, name = cardTitle(name), hidden = noMinimap(name),
        args = minimapControls({}, name, 1),
      }
    end

    return
  end

  local names = EbonAPI:AddonNames()

  if #names == 0 then
    args.none = noAddons()
  end

  for index, name in ipairs(names) do
    args["addon_" .. name] = addonCard(name, index)
  end
end

local function addonsChanged()
  Settings.rebuildAddons()

  if EbonAPI.Window then
    EbonAPI.Window.refresh()
  end
end

EbonAPI:On("ADDON_CONNECTED", addonsChanged)
EbonAPI:On("READY", addonsChanged)
EbonAPI:On("UPDATE_AVAILABLE", addonsChanged)

local problem = Options.register(NAME, Settings.tree)

if problem then
  error("EbonAPI: its own options are invalid: " .. problem)
end

-- The notice comes back each session while an installed module is off, until the player opens
-- the Modules page once.
local hint = nil
local openModules

local function markSeen()
  DB.shared().account.modulesSeen = true

  if hint and hint.onClick == openModules then
    Kit.dismiss(hint)
  end

  hint = nil
end

openModules = function()
  Window.open(NAME, "modules")
  markSeen()
end

local function hintModules()
  if DB.shared().account.modulesSeen or not Modules.anyDisabled() then
    return
  end

  hint = Kit.notify(NAME, L.UI_MODULES_HINT, { onClick = openModules })
end

local function pageShown(_, owner, key)
  if owner == NAME and key == "modules" then
    markSeen()
  end
end

local worldEntered = false
local queue = {}

local function openUpdate(item)
  local name, latest, own, url = item[1], item[2], item[3], item[4]
  local text = format(L.UPDATE_DIALOG_TEXT, name, latest, own)
  local spec = { addon = name, title = L.UPDATE_DIALOG_TITLE }

  local function answered()
    EbonAPI.Version.acknowledge(name, latest)
  end

  spec.onClose = answered

  if url and EbonAPI:LinkMethod() then
    spec.action = format(L.UI_ADDON_DOWNLOAD, latest)
    spec.onAction = function()
      answered()
      EbonAPI:OpenLink(url)
    end
  elseif url then
    text = text .. "\n\n" .. url
  end

  spec.text = text
  EbonAPI.Alerts.notice(spec)
end

local function flushQueue()
  while #queue > 0 do
    openUpdate(table.remove(queue, 1))
  end
end

local function updateAvailable(_, name, latest, own, url)
  queue[#queue + 1] = { name, latest, own, url }

  if worldEntered then
    flushQueue()
  end
end

local function worldReady()
  worldEntered = true
  EbonAPI.Bus.off("PLAYER_ENTERING_WORLD", worldReady, Settings)
  flushQueue()
end

EbonAPI.Bus.on("PLAYER_ENTERING_WORLD", worldReady, Settings)
EbonAPI:On("UPDATE_AVAILABLE", updateAvailable)
EbonAPI:On("READY", hintModules)
EbonAPI:On("WINDOW_PAGE", pageShown)
