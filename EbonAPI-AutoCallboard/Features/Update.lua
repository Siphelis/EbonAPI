local RT = AutoCallboardRuntime

function RT.GetAvailableUpdate()
  return RT.api:AvailableUpdate()
end

function RT.OpenUpdatePage()
  local url = RT.api:Link()

  if RT.OpenLink(url) then
    return true
  end

  RT.api:Report(RT.api:Problem("UPDATE.OPEN_LINK_FAILED", { url = url }))

  return false
end

local function OnUpdateAvailable(_, name)
  if name == "AutoCallboard" and RT.api:IsReady() then
    RT.RefreshUpdateNotice()
  end
end

function RT.InitVersionWatch()
  RT.api:On("UPDATE_AVAILABLE", OnUpdateAvailable)
  RT.api:On("READY", function() RT.RefreshUpdateNotice() end)
end
