local _, ns = ...

ns.api = EbonAPI:NewAddon("ProfessionDailies", 3, 3, { icon = "Trade_BlackSmithing" })
ns.L = ns.api:Locale({})
ns.db = ns.api:DB({ account = { items = {} }, character = { mail = {} } })
