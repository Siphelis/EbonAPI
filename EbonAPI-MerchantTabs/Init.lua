local _, ns = ...

ns.NAME = "MerchantTabs"
ns.api = EbonAPI:NewAddon("MerchantTabs", 2, 1, { icon = "INV_Misc_Bag_10_Black" })

ns.L = ns.api:Locale({})

ns.db = ns.api:DB({ account = { known = {} } })
