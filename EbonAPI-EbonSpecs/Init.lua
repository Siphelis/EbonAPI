local _, ns = ...

ns.api = EbonAPI:NewAddon("EbonSpecs", 2, 1, { icon = "Ability_Marksmanship" })
ns.L = ns.api:Locale({})
ns.db = ns.api:DB({ account = { all = false }, character = { icons = {}, goals = {}, auto = false } })
ns.T = EbonAPI.Talents

ns.api:On("READY", function()
  if not ns.T.Window() then return end
  ns.T.Enable()
  ns.Page.Build()
  ns.Tabs.Build()
  ns.T.FreePoints()
  ns.Goal.Watch()
  ns.T.OnRefresh(function()
    ns.Goal.Refresh()
    ns.Page.Refresh()
    ns.Tabs.Refresh()
  end)
  ns.api:On("TALENTS_SHARED", function()
    ns.Rules.Forget()
    ns.api:After("EbonSpecs.trees", 1, ns.Page.Refresh)
  end)
  ns.api:On("TALENT_SPEC", ns.Tabs.Refresh)
  for _, event in ipairs({ "BAG_UPDATE", "GLYPH_ADDED", "GLYPH_REMOVED", "GLYPH_UPDATED" }) do
    ns.api:OnEvent(event, ns.Page.Owned)
  end
end)
