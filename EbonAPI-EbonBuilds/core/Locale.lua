local _, ns = ...

local C = {
    GOLD  = "|cffFFD100",
    RED   = "|cffff5555",
    GREEN = "|cff19ff19",
    GREY  = "|cff888888",
    R     = "|r",
}
ns.C = C
local GOLD, RED, GREEN, GREY, R = C.GOLD, C.RED, C.GREEN, C.GREY, C.R

local L = {}

L.YES    = YES    or "Yes"
L.NO     = NO     or "No"
L.CANCEL = CANCEL or "Cancel"
L.DELETE = DELETE or "Delete"

function ns.ClassName(token)
    local card = token and EbonAPI.ClientData.Class(token)
    return card and card.name or token or ns.L.UNKNOWN
end

L.PLURAL             = "s"

L.REROLL             = "Reroll (Orb: %s)"
L.REROLL_BUSY        = "Rerolling..."
L.REROLL_TITLE       = "Reroll with an Orb"
L.REROLL_BODY        = "Takes %s and forgets it again for a fresh draw."
L.REROLL_COST        = "Cost: " .. GOLD .. "%s Orb%s" .. R .. "   Held: " .. GOLD .. "%s" .. R

L.TOGGLE             = "Hunt"
L.HUNT               = "Hunt (%d)"
L.HUNT_MULT          = "Hunt (%d) x%d"
L.HUNT_FLOOR_HINT   = "Right-click: minimum rarity"
L.HUNT_STOP          = "Stop (%d/%d)"
L.HUNT_TITLE         = "Hunt for Echoes"
L.HUNT_RUNNING       = "Hunt in progress"
L.HUNT_PROGRESS      = "%s of %s orbs spent, %s per draw."
L.HUNT_CLICK_STOP    = "Click to stop."
L.HUNT_BODY          = "Rerolls until one of your %d armed Echo(es) is dealt."
L.HUNT_BODY_COST     = "Cost: " .. GOLD .. "%s orb(s)" .. R .. " per draw - %d draw(s) for "
                       .. GOLD .. "%s orb(s)" .. R .. "."
L.HUNT_BODY_MANUAL   = "The Echo it finds is never taken for you."
L.HUNT_BODY_HINT     = "The cost follows the game's own quality slider, read from your last orb spend."

L.RARITY_TITLE       = "Rarity sought"
L.RARITY_BODY        = "For each armed Echo, the lowest rarity the hunt will stop on."
L.RARITY_HINT        = "Most Echoes exist in several rarities. A hunt accepts them all unless "
                       .. "you say otherwise here."
L.RARITY_ANY         = "Any rarity"
L.RARITY_MIN         = "%s and better"

L.BUSY               = "A reroll is already in progress."
L.NO_CHOICE          = "No Echo choice on the table."
L.PICK_IN_FLIGHT     = "A pick is already in flight."
L.NONE_FORGETTABLE   = "None of these cards can be forgotten again."
L.CHARGES_UNKNOWN    = "Still waiting on your Orb count."
L.NOT_ENOUGH_ORBS    = "A draw costs %s orbs and you hold %s."
L.HUNT_RUNNING_ALREADY = "A hunt is already running."
L.NOTHING_ARMED      = "No Echo armed. Ctrl+click one in the Echoes journal."
L.HUNT_MARK          = "Ctrl+click: hunt this Echo"
L.HUNT_UNMARK        = "Ctrl+click: stop hunting"
L.BAN_MARK           = "Alt+click: ban this Echo"
L.BAN_UNMARK         = "Alt+click: stop banning"
L.AUTO_ACCEPT_ON     = "Turn Ebonhold's \"auto-accept loadout echoes\" off before hunting."
L.BUDGET_TOO_LOW     = "Budget too low: one draw costs %s orbs, raise the slider."

                       .. " - %d draw%s at " .. GOLD .. "%s" .. R .. " each."
L.HUNT_SPENT         = " " .. GREY .. "(%s orb%s spent)" .. R
L.HUNT_FOUND         = GREEN .. "Found:" .. R .. " %s " .. GREY .. "- yours to pick." .. R
L.HUNT_BUDGET_DONE   = "Budget spent, hunt finished."
L.HUNT_NO_ORBS       = RED .. "Not enough orbs left (%s per draw), hunt finished." .. R
L.HUNT_STOPPED       = "Hunt stopped."
L.HUNT_INTERRUPTED   = RED .. "Hunt interrupted." .. R
L.HUNT_BEFORE_SPEND  = RED .. "Hunt interrupted before the spend." .. R
L.HUNT_WENT_PERMANENT = RED .. "Hunt stopped: the Echo taken came back permanent." .. R
L.HUNT_SPEND_FAILED  = RED .. "Hunt stopped: the spend failed." .. R

L.PICK_TIMED_OUT     = "The pick timed out - no orb was spent."
L.WENT_PERMANENT     = RED .. "%s came back permanent, so it cannot be forgotten - no orb was "
                       .. "spent. It is yours to keep." .. R
L.THAT_ECHO          = "That Echo"

L.HUNT_STOPPED_CLICK = "Hunt stopped: you took a card yourself."
L.HUNT_STATE_READY_BODY= "Set the budget, then start the hunt."
L.HUNT_STATE_NONE     = "Nothing armed"
L.HUNT_WAITING        = "Waiting for a draw: forget an Echo from the Ebonhold journal."
L.HUNT_LAST_DRAW      = "Last draw"
L.HUNT_ORBS_PER_DRAW  = "Orbs per draw"
L.HUNT_PROGRESS_ORBS  = "Orbs: %d / %d spent · %d in reserve · %d per draw"
L.HUNT_RECHERCHE      = "Wanted"
L.HUNT_PICK_FIRST     = "Choose the Echo to replace in your build."
L.HUNT_PICK_LOCKED    = "This Echo cannot be replaced."
L.HUNT_STOP_BTN       = "Stop"
L.HUNT_START_BTN      = "Hunt"
L.HUNT_ORB_ONE       = "%s orb"
L.HUNT_ORB_MANY      = "%s orbs"
L.HUNT_SPEND_ONE     = "%s orb to spend"
L.HUNT_SPEND_MANY    = "%s orbs to spend"
L.HUNT_DRAWS_ONE     = "%d draw at %s per draw"
L.HUNT_DRAWS_MANY    = "%d draws at %s per draw"
L.HUNT_DRAWS_SHORT_ONE = "%d draw · %s"
L.HUNT_DRAWS_SHORT_MANY = "%d draws · %s"
L.HUNT_VIEW_COMPACT  = "Compact view"
L.HUNT_VIEW_LARGE    = "Large view"
L.HUNT_BUILD_COUNT   = "Targeted build · %d Echoes"
L.HUNT_EMBLEM_ON      = "Hunt active"
L.HUNT_EMBLEM_OFF     = "Hunt idle"

L.ALL                = "All"
L.UNTITLED           = "Untitled"
L.UNKNOWN            = "Unknown"
L.SAVE               = "Save"
L.SAVE_BUILD         = "Save"
L.IMPORT             = "Import"
L.SPEC_N             = "Spec %d"
L.LOCKED             = "Locked"

L.FAMILY = {
    Survivability = "Survivability",
    Caster        = "Caster",
    ["No family"] = "No family",
}

L.ACTION = {
    Select            = "Select",
    ["Select (Locked)"] = "Select (Locked)",
    ["Select (Memory)"] = "Select (Souvenir)",
    ["Memory declined"] = "Souvenir declined",
    Banish            = "Banish",
    Reroll            = "Reroll",
    Freeze            = "Freeze",
}

L.IMPORT_BUILD       = "Import Build"
L.WELCOME_TITLE      = "No Builds Yet"
L.MINIMAP_TIP        = "Click to open configuration"

L.FORM_DESCRIPTION_HINT = "Explain your build strategy here. Use the Echoes and Bonus tabs to configure weights."

L.THRESHOLDS         = "Automation Thresholds:"
L.PEAK_NOTE          = "The highest echo score for this class after all bonuses are applied. All "
                       .. "automation thresholds are percentages of this value. Locked at run start."
L.SCALE_MATRIX_NOTE  = "An echo kept by everyone reaches +3, one refused by everyone -5, an ordinary "
                       .. "one sits near +1. The scale is absolute, so the thresholds below are read "
                       .. "directly and do not move with your build."
L.MATRIX_BLURB       = "Echoes are rated from what other players actually ran and refused, on an "
                       .. "absolute -5..+3 scale, plus your own weights (see Weight influence). "
                       .. "Thresholds below are notes."
L.WEIGHTS_BLURB      = "Echoes are rated from the weights you set on the Echoes tab, plus the "
                       .. "bonuses on the Bonus tab. Thresholds below are percentages of the Peak "
                       .. "score. The community matrix is not consulted."

L.DELETE_BUILD_CONFIRM = "Delete build \"%s\"?\n\nThis action cannot be undone."
L.DELETE_BUILD       = "Delete"L.AUTOMATION_ON      = "Automation: ON"
L.EDIT_BUILD_TITLE   = "Edit build"
L.STATS_TITLE        = "Build Statistics"

L.PAGE               = "Page %d of %d"
L.FAMILY_COUNT       = "%s (%d)"
L.WISHLIST_OTHER_CLASS = "A wishlist is always for your own class."

L.INTEREST_FOR       = "Interest for %s"
L.GOES_WITH          = "Goes well with: %s"

L.NO_SESSION_SELECTED = "No session selected."

L.TOAST_AUTOMATION   = "Automation: %s"
L.TOAST_CHARGES      = GREY .. "Ban: %d    Reroll: %d    Freeze: %d" .. R

L.WIZARD_S0_DESC     = "Choose the mode that fits your style."
L.WIZARD_MODE_DESC   = "Learn how the addon works with a guided setup. Takes you to the editor at the end."
L.PRO_MODE_DESC      = "Go straight to the editor with full manual control over all settings."
L.WIZARD_S5_DESC     = "Add echoes and rate how much you want them."
L.WIZARD_S6_DESC     = "You can link items, spells, and echoes in the description."

L.EXPORT_BUILD_TITLE = "Export Build"
L.IMPORT_HINT        = "Paste an EbonBuilds build string, or an EBH1 string exported from the Echo Journal "
                       .. "(Loadouts tab), then click Import."
L.EBH1_IMPORTED      = "build \"%s\" imported (%s, %d echo(es))."

L.SYNC_REQUESTING    = "Requesting sync..."

L.BANLIST_PURGED     = "%d ban-list entry(ies) purged."

L.SHELL_TAB_ECHOES = "Echoes"
L.SHELL_TAB_PRIORITIES = "Priorities"
L.SHELL_TAB_AFFIXES = "Affixes"
L.RAIL_FREE = "No build (free)"
L.RAIL_FREE_SHORT = "Libre"
L.ICONWIN_TITLE = "Name and icon"
L.ICONWIN_DEFAULT = "Default icon"
L.ICONWIN_DEFAULT_TIP = "Icon shown by Project Ebonhold."
L.RAIL_ICON_HINT = "Right-click: name and icon"
L.RAIL_NEW_BUILD = "New build"
L.RAIL_NEW_BUILD_TIP = "Click to create a build."
L.RAIL_ACTIVATE = "Activer"
L.RAIL_ACTIVATE_CONFIRM = "Activer le build \"%s\" ?"
L.RESET_TIP_TITLE = "Build reset"
L.RESET_TIP_TEXT = "Forgets the Echoes the build does not want, to run the search again. Costs 1 orb per Echo forgotten."
L.RESET_TITLE = "Reset build"
L.RESET_FORGET = "Echoes forgotten"
L.RESET_KEEP = "Echoes kept"
L.RESET_COST = "%d orbs"
L.RESET_EMPTY = "No Echo to forget: this build already wants everything you own."
L.RESET_SHORT = "You are missing %d orbs."
L.RESET_CONFIRM = "Confirm"
L.RESET_CANCEL = "Cancel"
L.RESET_FAILED = "The reset could not start: %s"
L.ECHO_WANTED_TIP = "Wanted by your build"
L["affix.nc.valeur_absente"] = "Value missing"
L["affix.nc.type_non_chiffrable"] = "Effect cannot be quantified"
L["affix.nc.soin"] = "Healing is not estimated"
L["affix.nc.ressource"] = "Resources are not estimated"
L["affix.nc.deplacement"] = "Movement speed is not estimated"
L["affix.nc.frequence_absente"] = "Frequency unknown"
L["affix.nc.pas_de_donnees"] = "Not enough combat data"
L["affix.nc.non_porte"] = "Affix not worn"
L["affix.nc.sort_non_mesure"] = "Spell not measured yet"
L["affix.nc.pas_de_critique"] = "No critical hit measured"
L["affix.nc.caracteristique"] = "Stat not converted to damage"
L["affix.nc.puissance_sorts"] = "Spell power is not converted"
L["affix.nc.hors_degats"] = "Not a damage dealt effect"
L["affix.nc.stats_absentes"] = "Character stats unavailable"
L.ECH_RA_SEARCH = "Search an Echo"
L.ECH_RA_SEARCH_LABEL = "Search"
L.ECH_RA_CLASS = "Class"
L.ECH_RA_MY_CLASS = "My class only"
L.ECH_RA_RARITY = "Rarity"
L.ECH_RA_FAMILY = "Family"
L.ECH_RA_TOMES = "Tomes"
L.ECH_RA_TOMES_ALL = "All echoes"
L.ECH_RA_DISCOVERY = "Discovery"
L.ECH_RA_DISC_ALL = "All"
L.ECH_RA_DISC_FOUND = "Discovered"
L.ECH_RA_DISC_NOT = "Not discovered"
L.ECH_RA_RESET = "Reset filters"
L.ECH_RA_EMPTY = "No echo matches these filters"
L.ECH_RA_TOMES_TOME = "Tomes only"
L.ECH_RA_TOMES_KNOWN = "Known tomes only"
L.ECH_RA_TOMES_ENABLED = "Enabled only"
L.ECH_RA_TOMES_DISABLED = "Disabled only"
L.ECH_RA_DISC_UNKNOWN = "No data yet"
L.ECH_RA_RARITY_COMMON = "Common"
L.ECH_RA_RARITY_UNCOMMON = "Uncommon"
L.ECH_RA_RARITY_RARE = "Rare"
L.ECH_RA_RARITY_EPIC = "Epic"
L.ECH_RA_TIP_LOCKED = "Permanent echo (locked between runs)"
L.ECH_RA_TIP_BUILD = "In the active build: %d / %d"
L.ECH_RA_TIP_TOME_OFF = "Tome learned (disabled)"
L.ECH_RA_TIP_TOME_ON = "Tome learned (enabled)"
L.ECH_RA_TIP_TOME_REQ = "Requires Tome to unlock"
L.ECH_RA_FULL = "The build already holds %d echoes"
L["rb.tab.hunt"] = "Wishes"
L["rb.col.stars"] = "Stars"
L["rb.col.scores"] = "Score by rarity"
L["rb.col.state"] = "State"
L["rb.state.banned"] = "Banned"
L["rb.state.locked"] = "Locked"
L["rb.auto.banned"] = "Banned Echoes"
L["rb.opt.mode"] = "%s: multiply (x) instead of add (+)"
L.SHARE_CANCEL = "Cancel"
L.NEWBUILD_TITLE = "New build"
L.NEWBUILD_HINT = "Name of the new build"
L.NEWBUILD_CREATE = "Create"
L.NEWBUILD_EMPTY = "Enter a name for the build."
L.SHARE_SLOT_NAME = "Slot %d"
L.SHARE_EXPORT_EMPTY = "This build has no Echo to export."
L.SHARE_EXPORT_FAILED = "This build could not be found."
L.SHARE_IMPORT_FAILED = "The build could not be imported."
L.AFF_TITLE_PORTES = "Worn affixes"
L.AFF_SLOT_HEAD = "Head"
L.AFF_SLOT_NECK = "Neck"
L.AFF_SLOT_SHOULDERS = "Shoulders"
L.AFF_SLOT_BACK = "Back"
L.AFF_SLOT_CHEST = "Chest"
L.AFF_SLOT_WRISTS = "Wrists"
L.AFF_SLOT_HANDS = "Hands"
L.AFF_SLOT_WAIST = "Waist"
L.AFF_SLOT_LEGS = "Legs"
L.AFF_SLOT_FEET = "Feet"
L.AFF_SLOT_RING1 = "Ring 1"
L.AFF_SLOT_RING2 = "Ring 2"
L.AFF_SLOT_TRINKET1 = "Trinket 1"
L.AFF_SLOT_TRINKET2 = "Trinket 2"
L.AFF_SLOT_WEAPON = "Weapon"
L.AFF_NONE = "none"
L.AFF_TITLE_AFFIXES = "Affixes"
L.AFF_COUNT = "%d / %d learned"
L.AFF_GROUP_ALL = "All classes"
L.AFF_CLASS_WARRIOR = "Warrior"
L.AFF_CLASS_PALADIN = "Paladin"
L.AFF_CLASS_HUNTER = "Hunter"
L.AFF_CLASS_ROGUE = "Rogue"
L.AFF_CLASS_PRIEST = "Priest"
L.AFF_CLASS_DEATHKNIGHT = "Death Knight"
L.AFF_CLASS_SHAMAN = "Shaman"
L.AFF_CLASS_MAGE = "Mage"
L.AFF_CLASS_WARLOCK = "Warlock"
L.AFF_CLASS_DRUID = "Druid"
L.AFF_MY_CLASS_ONLY = "My class only"
L.AFF_FILTER_CLASS = "Class"
L.AFF_FILTER_CATEGORY = "Category"
L.AFF_CATEGORY_OFFENSIVE = "Offensive"
L.AFF_CATEGORY_DEFENSIVE = "Defensive"
L.AFF_CATEGORY_RESOURCE = "Resource"
L.AFF_CATEGORY_UTILITY = "Utility"
L.AFF_CATEGORY_MOBILITY = "Mobility"
L.AFF_FILTER_STATE = "State"
L.AFF_STATE_ALL = "All"
L.AFF_STATE_LEARNED = "Learned"
L.AFF_STATE_UNLEARNED = "Not learned"
L.AFF_FILTER_WHERE = "Where"
L.AFF_WHERE_EQUIPPED = "Equipped"
L.AFF_WHERE_BAGS = "In bags"
L.AFF_WHERE_LEARNED = "Learned"
L.AFF_RESET_FILTERS = "Reset filters"
L.AFF_SEARCH_LABEL = "Search"
L.AFF_SEARCH_HINT = "Search an affix"
L.AFF_LEGEND_BAG = "In a bag"
L.AFF_LEGEND_EQUIPPED = "Equipped"
L.AFF_WAITING_SERVER = "Waiting for the server"
L.AFF_NO_DATA = "Affix data unavailable"
L.AFF_NO_RESULT = "No affix matches the filters"
L.AFF_TIP_TITLE = "%s %s"
L.AFF_TIP_CATEGORY = "%s - %s"
L.AFF_TIP_SLOTS = "Slots: %s"
L.AFF_TIP_EQUIPPED = "Equipped on:"
L.AFF_TIP_BAGS = "In your bags:"
L.AFF_TIP_ITEM = "%s (rank %s)"
L.AFF_TIP_LEARNED = "Learned: highest rank %s"
L.AFF_TIP_UNLEARNED = "Not learned yet: extract it from a piece of gear that carries it."
L.AFF_TIP_ENGRAVED_NOW = "Currently engraved"
L.AFF_ENGRAVE_BEFORE = "Before"
L.AFF_ENGRAVE_AFTER = "After"
L.AFF_ENGRAVE_NONE = "No affix"
L.AFF_ENGRAVE_NO_PIECE = "No equipped piece"
L.AFF_ENGRAVE_COST = "Engraving cost"
L.AFF_ENGRAVE_BUTTON = "Engrave"
L.AFF_ENGRAVE_REPLACES = "Replaces %s."
L.AFF_ENGRAVE_DONE = "Affix engraved."
L.AFF_ENGRAVE_NO_REPLY = "No reply from the server."
L.AFF_ENGRAVE_NOT_RARE = "Only rare or better pieces can be engraved."
L.AFF_ENGRAVE_RANDOM = "This piece has a random enchantment and cannot be engraved."
L.AFF_ENGRAVE_NOT_LEARNED = "Affix not learned."
L.AFF_ENGRAVE_NOT_ALLOWED = "Affix not allowed on this slot."
L.AFF_ENGRAVE_ALREADY = "This affix is already engraved at this rank."
L.AFF_ENGRAVE_NO_GOLD = "Not enough gold."
L.AFF_ENGRAVE_TOO_FAR = "You are too far from the Enchanted Anvil. Move closer, then try again."
L.AFF_UPG_TITLE = "Level up"
L.AFF_UPG_EMPTY = "Select a worn piece to see its level up."
L.AFF_UPG_MISSING = "You are missing %d × %s"
L.AFF_UPG_BUTTON = "Upgrade to %s"
L.AFF_UPG_BUTTON_SHORT = "Upgrade"
L.AFF_UPG_AVAILABLE = "Available at the Enchanted Anvil in Dalaran, or anywhere with the Portable Affix-Anvil."
L.AFF_UPG_TOO_FAR = "You are too far from the Enchanted Anvil."
L.AFF_UPG_MAX = "This piece is already at the highest tier."
L.AFF_UPG_NOT_UPGRADABLE = "This piece cannot be upgraded. Only legendaries and tier set pieces can be, up to Torment X."
L.AFF_UPG_LOADING = "Reading the quote..."
L.AFF_UPG_NO_REPLY = "No reply from the server."
L.AFF_UPG_FAILED = "The upgrade failed."
L.AFF_UPG_DONE = "Piece upgraded."
L.AFF_UPG_TIER = "Tier %d"
L.AFF_UPG_MARKS = "Marks"
L.AFF_UPG_SPEND_FALLBACK = "%d %s or higher, the lowest first"
L.RG_DEALT_LINE = "Damage dealt: %s DPS"
L.RG_TAKEN_LINE = "Damage taken: %s per second"
L.RG_SOURCE_NOTE = "based on your recent fights"
L.SHELL_TAB_PLAYERS = "Player builds"
L.PLAYERS_MINE = "My builds"
L.PLAYERS_IMPORT = "Import"
L.PLAYERS_SCANNING = "Reading the player builds..."
L.PLAYERS_PASTE = "Paste a build code"
L.PLAYERS_CODE_TITLE = "Build code"
L.PLAYERS_COPY_HINT = "Ctrl+C to copy"
L.PLAYERS_EXPORT = "Export"
L.PLAYERS_CANCEL = "Cancel"
L.PLAYERS_SAVE = "Save"
L.PLAYERS_RECEIVED_ON = "received on %s"
L.PLAYERS_MY_BUILD = "my build"
L.PLAYERS_IMPORTED_UNSAVED = "imported · not saved"
L.PLAYERS_DETAIL_TITLE = "%s · %s"
L["prio.page.show"] = "Show"
L["prio.page.sort"] = "Sort"
L["prio.page.show.modified"] = "Modified"
L["prio.page.show.wanted"] = "Wanted"
L["prio.page.show.banned"] = "Banned"
L["prio.page.count"] = "%d Echoes and %d modified weights\n%d Echoes wanted and %d banned"
L["prio.page.auto.on"] = "On"
L["prio.page.auto.off"] = "Off"
L["prio.page.sum.thresholds"] = "Thresholds"
L["prio.page.sum.budget"] = "Hunt budget"
L["prio.page.card.none"] = "No Echo selected"
L["prio.page.card.weight"] = "Weight"
L["prio.page.card.wanted"] = "Wanted from %s"
L["prio.page.card.default"] = "Default value"
L["prio.page.noBuild"] = "No active build"
L["prio.page.mark.modified"] = "Modified"
L["prio.page.build"] = "Build"
L["prio.page.search"] = "Search an Echo"
L["prio.page.show.all"] = "All"
L["prio.page.sum.auto"] = "Automation"
L["prio.page.sum.bonus"] = "Bonus"
L["prio.page.card.banned"] = "Banned"
L["prio.page.mark.wanted"] = "Wanted"
L["prio.page.mark.banned"] = "Banned"
L["prio.bar.search"] = "Search an Echo"
L["prio.bar.show"] = "Show"
L["prio.bar.show.all"] = "All Echoes"
L["prio.bar.show.weighted"] = "Modified weights"
L["prio.bar.show.wanted"] = "Wanted"
L["prio.bar.show.banned"] = "Banned"
L["prio.bar.sort"] = "Sort"
L["prio.bar.auto"] = "Automation"
L["prio.bar.sort.name"] = "By name"
L["prio.bar.sort.weight"] = "By weight"
L["prio.tab.weights"] = "Weights"
L["prio.tab.automation"] = "Automation"
L["prio.tab.wishes"] = "Wishes"
L["prio.tab.delays"] = "Delays"
L["prio.panel.nobuild"] = "Select a build to adjust its weights and bonuses."
L["prio.panel.nobuild.grid"] = "Without a build, the grid shows every Echo with its default weight."
L["prio.panel.noecho"] = "Select an Echo in the grid."
L["prio.build.header"] = "%s · %s %s"
L["prio.build.icon.change"] = "Change icon"
L["prio.weights.rarity"] = "Bonus by rarity"
L["prio.weights.family"] = "Bonus by family"
L["rarity.common"] = "Common"
L["rarity.uncommon"] = "Uncommon"
L["rarity.rare"] = "Rare"
L["rarity.epic"] = "Epic"
L["prio.echo.role"] = "Role: %s"
L["prio.echo.role.damage"] = "Damage"
L["prio.echo.score"] = "Score by rarity: %s"
L["prio.echo.weight"] = "Weight"
L["prio.echo.default"] = "Default value"
L["prio.echo.minrarity"] = "Minimum rarity"
L["prio.auto.enabled"] = "Automation: enabled"
L["prio.auto.source"] = "Score source"
L["prio.auto.source.matrix"] = "Common matrix"
L["prio.auto.source.weights"] = "Weights"
L["prio.auto.mode"] = "Banish mode"
L["prio.auto.mode.best"] = "Best score"
L["prio.auto.families"] = "Protected families"
L["prio.auto.thresholds"] = "Thresholds"
L["prio.auto.banBelow"] = "Ban below"
L["prio.auto.rerollBelow"] = "Reroll below"
L["prio.auto.rerollGuard"] = "Reroll guard"
L["prio.auto.freezeAbove"] = "Freeze above"
L["prio.auto.weightFactor"] = "Weight factor"
L["prio.auto.banned"] = "Banned Echoes"
L["prio.auto.ban"] = "Ban"
L["prio.auto.souvenirs"] = "Manage souvenirs"
L["draw.souvenir.dontAsk"] = "Don't ask again"
L["prio.wish.search"] = "Search"
L["prio.wish.budget"] = "Draws budget"
L["prio.wish.summary"] = "%d Echoes wanted · %d / %d draws"
L["prio.wish.add"] = "Add to wishes"
L["prio.wish.hunt"] = "Hunt Echoes"
L["prio.delay.action"] = "Action delay"
L["prio.delay.toast"] = "Banner duration"
L["prio.echo.wanted"] = "Wanted"
L["prio.echo.banned"] = "Banned"
L["prio.tip.weight"] = "Weight: %s"
L["prio.tip.weight.modified"] = "Weight: %s (default: %s)"
L["prio.tip.spec"] = "Specialization: %s"
L["prio.tip.class"] = "Class: %s"
L["prio.tip.family"] = "Family: %s"
L["prio.tip.maxstack"] = "Maximum stacks: %d"
L["prio.bar.show.modified"] = "Modified"
L["prio.remove"] = "Remove"
L["prio.pair"] = "%s: %s"
ns.L = EbonAPI.Locale.register(ns.NAME, { enUS = L })

local FAMILY_CANON = {
    tank = "Tank", healer = "Healer", melee = "Melee", ranged = "Ranged",
    caster = "Caster", survival = "Survivability", survivability = "Survivability",
}
local FAMILY_GLOBAL = { Tank = "TANK", Healer = "HEALER", Melee = "MELEE", Ranged = "RANGED" }

function ns.FamilyName(key)
    if key == nil or key == "None" then return ns.L.FAMILY["No family"] end
    local canon = type(key) == "string" and FAMILY_CANON[key:lower()] or key
    local globalName = FAMILY_GLOBAL[canon]
    if globalName then
        local value = _G[globalName]
        if type(value) == "string" and value ~= "" then return value end
    end
    return ns.L.FAMILY[canon] or key
end

function ns.TextOr(key, fallback)
    local L = EbonBuilds.L
    local value = L and L[key]
    if type(value) == "string" and value ~= key then
        return value
    end
    return fallback
end

function ns.TextOrKey(key, fallback)
    local L = EbonBuilds.L
    return L and L[key] or fallback or key
end

function ns.MakeKit(kind, parent, spec)
    return EbonAPI.Kit.create("EbonBuilds", kind, parent, spec)
end

function ns.Put(object, parent, x, y)
    object:ClearAllPoints()
    object:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
end
