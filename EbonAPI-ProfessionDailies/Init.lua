-- Registers the module with EbonAPI. Everything the files share is in ns.
local _, ns = ...

-- The handle of this module at EbonAPI. 3, 4 is the EbonAPI version it needs at least.
ns.api = EbonAPI:NewAddon("ProfessionDailies", 3, 4, { icon = "Trade_BlackSmithing" })
-- The texts, filled by the files in Locales.
ns.L = ns.api:Locale({})
-- Saved data. account.items: id and icon of each material, by name in lower case.
-- character.mail: how many of each material still wait in the mailbox, by name.
ns.db = ns.api:DB({ account = { items = {} }, character = { mail = {} } })
