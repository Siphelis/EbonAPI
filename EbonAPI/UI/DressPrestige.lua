local EbonAPI = _G.EbonAPI
EbonAPI.PrestigeAnimations = {}
EbonAPI.PrestigeShared = { place = {} }
EbonAPI.PrestigeShared.run = function(records, key, pick)
  for _, record in ipairs(records) do
    if record[key] and (not pick or pick(record)) then record[key]:Play() end
  end
end

local Replace = EbonAPI.Replace
local Problems = EbonAPI.Problems
local unframed = {}
local saved = {}
local tinted = {}
local dressed = false
local animated
local slots = {}
local placer = Replace.placer()
local lifted = {}
local max, sqrt, tan = math.max, math.sqrt, math.tan
local SCREEN_HEIGHT = 0.6
local raised = 0

Problems.declare("EbonAPI", "EBONAPI", {
  ["PRESTIGE.NO_CAMERA"] = { class = "partiel", key = "model", silent = true },
})

local function value(token) return EbonAPI.Skins.value(token) end

local function cfg(name) return EbonAPI.Common.get(name) end

local function look(token)
  return { style = Replace.look(token), bg = value("tree.prestige.fill"), border = value("tree.prestige.border") }
end

local function texturePath(region)
  local ok, path = pcall(region.GetTexture, region)
  return ok and type(path) == "string" and path or ""
end

local function eachRegion(frame, fn)
  if not frame or not frame.GetRegions then return end
  for _, region in ipairs({ frame:GetRegions() }) do
    if region.GetObjectType and region:GetObjectType() == "Texture" then fn(region) end
  end
end

local function copyPoint(from, to)
  local p, rel, rp, x, y = from:GetPoint(1)

  if p then to:SetPoint(p, rel, rp, x, y) end
end

local function lowerCounts()
  for text, home in pairs(lifted) do
    text:SetParent(home.parent)

    if home.circle then
      text:ClearAllPoints()
      text:SetPoint("CENTER", home.circle, "CENTER", 0, 0)
    end
  end

  lifted = {}
end

local function countOf(frame, circle)
  if frame.ebonapiCount then return frame.ebonapiCount end

  for _, region in ipairs({ frame:GetRegions() }) do
    if region.GetObjectType and region:GetObjectType() == "FontString" then
      local point, relative = region:GetPoint(1)
      if relative == circle and point == "CENTER" then
        frame.ebonapiCount = region

        return region
      end
    end
  end
end

local function laid(native, brick, parent, place)
  local piece = slots[native]

  if not piece then
    piece = EbonAPI.Kit.create("EbonAPI", brick, parent, { width = native:GetWidth(), height = native:GetHeight() })
    piece:ClearAllPoints()
    place(piece)
    piece:EnableMouse(false)
    slots[native] = piece
  end

  return piece
end

local function near(a, b) return math.abs((a or 0) - b) <= cfg("prestige.tolerance") end

local function sized(w, h, name)
  local size = cfg(name)

  return near(w, size[1]) and near(h, size[2])
end

local function fadeBackdrop(frame)
  if not (frame.GetBackdropColor and frame.SetBackdropColor and frame.GetBackdropBorderColor) then return end
  local r, g, b, a = frame:GetBackdropColor()
  local er, eg, eb, ea = frame:GetBackdropBorderColor()
  if not (r and g and b and a and er and eg and eb and ea) then return end
  saved[#saved + 1] = { frame = frame, c = { r, g, b, a }, e = { er, eg, eb, ea } }
  local fade = tonumber(value("tree.journal.fadeAlpha")) or 0
  frame:SetBackdropColor(r, g, b, fade)
  frame:SetBackdropBorderColor(er, eg, eb, fade)
end

local function restoreBackdrops()
  for _, s in ipairs(saved) do
    s.frame:SetBackdropColor(s.c[1], s.c[2], s.c[3], s.c[4])
    s.frame:SetBackdropBorderColor(s.e[1], s.e[2], s.e[3], s.e[4])
  end
  saved = {}

  for _, t in ipairs(tinted) do
    t.region:SetVertexColor(t.c[1], t.c[2], t.c[3], t.c[4])
    t.region:SetDesaturated(t.desaturated)

    if t.texture then
      t.region:SetTexture(t.texture)
      t.region:SetTexCoord(unpack(t.coords))
    end
  end
  tinted = {}
end

local function gameFill(region)
  local theme = EbonAPI.Palette.THEME[cfg("prestige.gameFill")]
  local r, g, b, a = region:GetVertexColor()

  tinted[#tinted + 1] = {
    region = region, c = { r or 1, g or 1, b or 1, a or 1 }, desaturated = false,
    texture = region:GetTexture(), coords = { region:GetTexCoord() },
  }
  region:SetTexture(cfg("prestige.gameFillTexture"))
  region:SetTexCoord(0, 1, 0, 1)
  region:SetDesaturated(false)
  region:SetVertexColor(theme[1], theme[2], theme[3], 1)
end

local function tintFill(region)
  if EbonAPI.Bricks.gameArt("art.game") then return gameFill(region) end

  local theme = EbonAPI.Palette.THEME[value("tree.prestige.barFill")]
  if not (theme and region.GetVertexColor and region.SetVertexColor) then return end
  local r, g, b, a = region:GetVertexColor()
  local flag = region.IsDesaturated and region:IsDesaturated() or false
  tinted[#tinted + 1] = { region = region, c = { r or 1, g or 1, b or 1, a or 1 }, desaturated = flag and true or false }
  if region.SetDesaturated then region:SetDesaturated(value("tree.prestige.barDesaturate")) end
  region:SetVertexColor(theme[1], theme[2], theme[3], theme[4] or 1)
end

local function inkTexts(frame)
  local key = value("tree.prestige.text")

  if key == "" or not frame or not frame.GetRegions or not Replace.ink then return end

  for _, region in ipairs({ frame:GetRegions() }) do
    if region.GetObjectType and region:GetObjectType() == "FontString" then Replace.ink(region, key) end
  end

  for _, sub in ipairs({ frame:GetChildren() }) do inkTexts(sub) end
end

local CAMERAS = {
  arathilynxmount = { 0.97, 8.0767, 0, 1.5918, 0, 0, 0.6667, -0.01, 0.475 },
  bloodelffemale = { 0.9477, 3.5509, 0.0631, 0.9875, -0.3613, 0.0585, 0.94, 0, 0.429 },
  bloodelfmale = { 0.8693, 4.3965, -0.0835, 0.8622, -0.3774, -0.0827, 1.0166, -0.006, 0.237 },
  chimerafiremount = { 0.97, 10.6613, 0, 2.1323, 0, 0, 2.1323, -0.406, 0.803 },
  cosmicdragonmount = { 0.97, 11.5136, 0.1127, 3.723, -0.1406, 0.1012, 2.3225, -0.572, 0.094 },
  darkphoenixmount = { 0.97, 7.2614, 0.0043, 4.1815, -0.3457, -0.0045, 1.698, 0.194, 0.745 },
  draeneifemale = { 0.9477, 4.5342, -0.0184, 1.0621, 0.0336, -0.0167, 1.1574, 0, 0.394 },
  draeneimale = { 0.8799, 5.2636, -0.1067, 1.7762, 0.4872, -0.1065, 1.2779, 0.001, 0.597 },
  dwarffemale = { 1.0638, 2.6699, -0.0308, 0.92, -0.0734, -0.0355, 0.7842, -0.001, 0.265 },
  dwarfmale = { 0.9887, 2.9191, -0.0031, 1.1029, -0.0796, -0.0078, 0.7656, -0.021, 0.256 },
  firehawk_mount = { 0.97, 8.4078, -0.0575, 1.214, -3.3471, -0.4618, 1.1961, -0.04, 3.6 },
  fireravengodmount = { 0.97, 6.8516, 0.075, 4.366, 0.1725, 0.0672, 1.7914, -0.008, 0.348 },
  gnomefemale = { 0.8395, 2.1625, 0.0015, 0.6334, -0.0799, -0.0078, 0.4939, -0.006, 0.113 },
  gnomemale = { 0.796, 2.4853, 0, 0.6426, -0.0029, 0, 0.5138, -0.004, 0.188 },
  humanfemale = { 1.0691, 2.9983, 0.0338, 0.9474, -0.3629, -0.0015, 0.8888, -0.002, 0.188 },
  humanmale = { 0.9799, 3.6585, 0.0338, 0.9227, -0.3644, 0.0291, 0.9873, -0.001, 0.337 },
  infernal2 = { 0.97, 26.5709, -0.0575, 2.1611, 0, 0, 7.26, -0.091, 0 },
  ironjuggernautmount = { 0.97, 4.4444, 0, 1.6667, -0.0556, 0, 0.6944, -0.021, 0.666 },
  lavahorse = { 0.97, 8.0446, 0.0599, 1.4459, -0.3945, 0.0501, 1.4115, -0.002, 0.972 },
  nightelffemale = { 0.8321, 4.7887, 0.0069, 1.1504, -0.363, 0.0013, 1.0917, 0.001, 0.289 },
  nightelfmale = { 0.8693, 5.0312, 0, 1.1263, -0.3612, 0.0013, 1.2077, -0.005, 0.407 },
  orcfemale = { 0.9766, 3.656, -0.0135, 1.1091, -0.3406, -0.0162, 1.0045, -0.007, 0.359 },
  orcmale = { 0.9197, 4.212, 0.0146, 1.0945, -0.0633, 0.0175, 1.073, -0.007, 0.612 },
  ragnarosmount = { 0.97, 8.5765, -0.4977, 0.3751, 0.3098, -0.3161, 2.2678, 0.027, 0 },
  ridingphoenix2 = { 0.97, 7.2614, 0.0043, 4.1815, -0.3457, -0.0045, 1.698, 0.194, 0.745 },
  scourgefemale = { 0.9477, 3.6632, 0, 0.8614, 0.039, 0.0013, 0.9348, -0.011, 0.214 },
  scourgemale = { 0.9556, 3.4601, -0.087, 0.8423, -0.3644, -0.0917, 0.9068, -0.011, 0.113 },
  shadowelementalmount = { 0.97, 8.5765, -0.4977, 0.3751, 0.3098, -0.3161, 2.2678, -0.196, 0 },
  taurenfemale = { 0.9755, 3.9586, 0.0154, 1.6486, 0.0285, 0.017, 1.0657, -0.004, 0.329 },
  taurenmale = { 0.8799, 4.4317, -0.0213, 1.0861, 0.252, -0.021, 1.0086, -0.011, 0.472 },
  trollfemale = { 0.9638, 4.4476, -0.051, 1.4769, 0.0032, -0.051, 1.1991, 0.002, 0.321 },
  trollmale = { 0.7959, 5.0333, 0, 1.4785, -0.0684, 0, 1.1668, 0.006, 0.271 },
  voiddragonmount = { 0.97, 9.7332, 0.1127, -0.4938, -0.1406, 0.1012, 2.3225, -0.813, 0 },
  voiddragonmount2ethereal_king = { 0.97, 9.7332, 0.1127, -0.4938, -0.1406, 0.1012, 2.3225, -0.813, 0 },
}

local scenes = {}
local view = {}

local function cameraOf(model)
  local path = model:GetModel()
  local name = type(path) == "string" and path:lower():match("([^\\/]+)%.%w+$")
  if name and not CAMERAS[name] and not unframed[name] then
    unframed[name] = true
    Problems.report(Problems.new("EbonAPI", "PRESTIGE.NO_CAMERA", { model = path }))
  end
  return name and CAMERAS[name]
end

local function sizeOf(region)
  return region:GetRight() - region:GetLeft(), region:GetTop() - region:GetBottom()
end

local function pixelSpan(fov, width, height)
  return tan(fov / (2 * sqrt(1 + (width / height) ^ 2))) / height
end

local function screenUnit()
  local ratio = GetScreenWidth() / GetScreenHeight()
  return 1 / (SCREEN_HEIGHT * sqrt(1 + ratio * ratio))
end

local function placeModel(model)
  local scene = scenes[model]
  local camera = scene and scene.camera
  if not camera then return end

  if model:GetFacing() == 0 then
    model:SetPosition(0, 0, 0)
    return
  end

  local preview, area = scene.preview, scene.area
  local px, py = preview:GetCenter()
  local ax, ay = area:GetCenter()
  if not (px and ax) then return end

  local fov, cx, cy, cz, tx, ty, tz, low, foot = unpack(camera)
  local fx, fy, fz = tx - cx, ty - cy, tz - cz
  local distance = sqrt(fx * fx + fy * fy + fz * fz)
  fx, fy, fz = fx / distance, fy / distance, fz / distance

  local flat = sqrt(fx * fx + fy * fy)
  local rx, ry = fy / flat, -fx / flat
  local ux, uy, uz = ry * fz, -rx * fz, rx * fy - ry * fx

  local living = EbonAPI.LivingPage
  local reward, name = living.reward(model)
  local grow = reward and reward.scale or 1
  local near = pixelSpan(fov, sizeOf(preview))
  local far = pixelSpan(fov, sizeOf(area))
  local ratio = near / far
  local unit = screenUnit()
  local zoom = (model.zoom or 0) / unit
  local depth = distance + zoom * fx
  local push = (ratio / grow - 1) * depth
  local span = 2 * depth * near / grow
  local line = reward and living.restLine(reward)

  if line then
    local away = ratio * distance / grow
    local standX, standY = -foot * fx / flat - cx, -foot * fy / flat - cy
    local standZ = low - cz
    local ground = away - distance + standX * fx + standY * fy + standZ * fz
    local height = (py - ay) * 2 * away * far + standX * ux + standY * uy + standZ * uz
    local lift = (line - ay - height / (2 * ground * far)) * ground / away

    py = py + lift
  end

  local right = (px - ax) * span
  local up = (py - ay) * span

  if reward then
    view.cx, view.cy, view.cz = cx, cy, cz
    view.fx, view.fy, view.fz = fx, fy, fz
    view.rx, view.ry = rx, ry
    view.ux, view.uy, view.uz = ux, uy, uz
    view.low = low
    view.zoom, view.push, view.right, view.up, view.near = zoom, push, right, up, far
    view.x, view.y, view.distance = ax, ay, distance
    living.cast(model, reward, name, view)
  end

  model:SetPosition(
    (zoom + fx * push + rx * right + ux * up) * unit,
    (fy * push + ry * right + uy * up) * unit,
    (fz * push + uz * up) * unit
  )
end

local function fitModel(model)
  local scene = scenes[model]
  if not scene then return end

  local preview, area = scene.preview, scene.area
  local pager = cfg("prestige.pagerHeight")
  local left, right, top, bottom = 0, 0, 0, pager
  local host = preview

  scene.camera = cameraOf(model)

  if scene.camera and area:GetLeft() and preview:GetLeft() then
    host = area
    left = preview:GetLeft() - area:GetLeft()
    right = area:GetRight() - preview:GetRight()
    top = area:GetTop() - preview:GetTop()
    bottom = preview:GetBottom() + pager - area:GetBottom()
  else
    scene.camera = nil
  end

  placer.place(model, {
    { "TOPLEFT", host, "TOPLEFT" },
    { "BOTTOMRIGHT", host, "BOTTOMRIGHT" },
  })
  model:SetHitRectInsets(left, right, top, bottom)
  model:SetFrameLevel(max(0, scene.frame:GetFrameLevel() - 1))
  EbonAPI.LivingPage.model(model)
end

local function fitModels()
  for model in pairs(scenes) do fitModel(model) end
end

local Bus = EbonAPI.Bus
local REDRAW_DELAY = 1
local REDRAW_TRIES = 5
local asked, pending, tries = {}, {}, 0
local mountModel, dressModel

local function redrawMount()
  local creature = mountModel and mountModel.ebonapiCreature
  if not creature or not mountModel:IsVisible() then return end

  local facing = mountModel:GetFacing()
  mountModel:ClearModel()
  mountModel:SetCreature(creature)
  mountModel:SetFacing(facing)
end

local function creatureSet(model, creature)
  creature = tonumber(creature)
  model.ebonapiCreature = creature

  if creature and not asked[creature] then
    asked[creature] = true
    Bus.after("EbonAPI:prestige.creature", REDRAW_DELAY, redrawMount)
  end
end

local function redrawItems()
  if not dressModel:IsVisible() then
    pending = {}
    return
  end

  local left = {}
  for _, item in ipairs(pending) do
    if GetItemInfo(item) then dressModel:TryOn(item) else left[#left + 1] = item end
  end
  pending = left
  tries = tries + 1

  if #left > 0 and tries < REDRAW_TRIES then Bus.after("EbonAPI:prestige.items", REDRAW_DELAY, redrawItems) end
end

local function itemAsked(_, link)
  local item = type(link) == "string" and tonumber(link:match("item:(%d+)"))
  if not item or not dressModel then return end

  pending[#pending + 1] = item
  Bus.after("EbonAPI:prestige.items", REDRAW_DELAY, redrawItems)
end

local function unitSet()
  pending, tries = {}, 0
end

local function watchPreview()
  local frame = _G.EbonholdPrestigeFrame
  if mountModel or not frame then return end

  for _, child in ipairs({ frame:GetChildren() }) do
    for _, model in ipairs({ child:GetChildren() }) do
      local kind = model:GetObjectType()
      if kind == "PlayerModel" and not mountModel then
        mountModel = model
        hooksecurefunc(model, "SetCreature", creatureSet)
      elseif kind == "DressUpModel" and not dressModel then
        dressModel = model
        hooksecurefunc(model, "SetUnit", unitSet)
      end
    end
  end

  local tip = _G.EbonholdPrestigeCacheTip
  if tip and dressModel then hooksecurefunc(tip, "SetHyperlink", itemAsked) end
end

local function openScene(frame, preview)
  watchPreview()
  local journal = frame:GetParent()
  local inset = cfg("prestige.sceneInset")
  local edges = cfg("prestige.previewEdges")
  local area = frame.ebonapiScene

  placer.place(preview, {
    { "TOPLEFT", frame, "TOPLEFT", edges.left, -edges.top },
    { "BOTTOMRIGHT", frame, "BOTTOMRIGHT", -edges.right, edges.bottom },
  })

  placer.place(preview.header, {
    { "TOP", preview, "TOP", 0, edges.top - cfg("prestige.headerTop") },
  })

  if not preview.ebonapiSceneHooked then
    preview.ebonapiSceneHooked = true
    preview:HookScript("OnSizeChanged", fitModels)
  end

  if not area then
    area = CreateFrame("Frame", nil, frame)
    area:SetPoint("TOPLEFT", journal, "TOPLEFT", inset, -inset)
    area:SetPoint("BOTTOMRIGHT", journal, "BOTTOMRIGHT", -inset, inset)
    area:EnableMouse(false)
    frame.ebonapiScene = area
  end

  local level = journal:GetFrameLevel() + 2

  if frame:GetFrameLevel() < level then
    raised = level - frame:GetFrameLevel()
    frame:SetFrameLevel(level)
  end

  for _, model in ipairs({ preview:GetChildren() }) do
    local kind = model:GetObjectType()

    if kind == "PlayerModel" or kind == "DressUpModel" then
      scenes[model] = { frame = frame, preview = preview, area = area, level = model:GetFrameLevel() - frame:GetFrameLevel() }

      if not model.ebonapiSceneHooked then
        model.ebonapiSceneHooked = true
        hooksecurefunc(model, "SetCreature", fitModel)
        hooksecurefunc(model, "SetUnit", fitModel)
        model:HookScript("OnShow", fitModel)
        model:HookScript("OnHide", EbonAPI.LivingPage.wake)
      end

      model:SetScript("OnUpdateModel", placeModel)
      fitModel(model)
    end
  end

  EbonAPI.LivingPage.scene({ page = frame, previous = preview.prevBtn, next = preview.nextBtn })
end

local function closeScene()
  for model, scene in pairs(scenes) do
    model:SetScript("OnUpdateModel", nil)
    model:SetPosition(model.zoom or 0, 0, 0)
    model:SetHitRectInsets(0, 0, 0, 0)
    model:SetFrameLevel(scene.frame:GetFrameLevel() + scene.level)
  end
  scenes = {}
  EbonAPI.LivingPage.closeScene()

  local frame = _G.EbonholdPrestigeFrame
  if frame and raised > 0 then frame:SetFrameLevel(max(0, frame:GetFrameLevel() - raised)) end
  raised = 0
end

local function stopAnimated()
  if animated then
    animated:Hide()
    animated = nil
  end
end

local function setRing(frame)
  local circle = frame.ebonapiCircle
  if not circle then return end
  local region, w, h = circle.region, circle.w, circle.h
  local animation = value("tree.prestige.animation")
  local build = animation ~= "" and EbonAPI.PrestigeAnimations[animation]

  lowerCounts()

  local count = build and countOf(frame, region)
  local place = EbonAPI.PrestigeShared.place[animation]
  local fixed = frame.ebonapiPrestigeFixed
  local ring = frame.ebonapiPrestigeRing

  stopAnimated()

  if count then
    if fixed then fixed:Hide() end
    if not ring then
      ring = CreateFrame("Frame", nil, frame)
      frame.ebonapiPrestigeRing = ring
    end
    ring:ClearAllPoints()
    lifted[count] = { parent = count:GetParent(), circle = place and region }

    if place then
      ring:SetSize(w * place.scale, h * place.scale)
      ring:SetPoint("CENTER", region, "CENTER", 0, place.lift)
    else
      ring:SetSize(w, h)
      copyPoint(region, ring)
    end

    build(ring, count)

    if place then
      count:ClearAllPoints()
      count:SetPoint("CENTER", ring, "CENTER", 0, 0)
    end

    ring:Show()
    animated = ring
    EbonAPI.LivingPage.scene({ circle = ring })

    if not ring.ebonapiStillHooked then
      ring.ebonapiStillHooked = true
      ring:HookScript("OnShow", function()
        if not EbonAPI.Parameters.animating() then EbonAPI.Freeze.hold(ring) end
      end)

      if hooksecurefunc then
        hooksecurefunc(count, "SetText", function()
          if ring.ebonapiFrozen and ring:IsVisible() then EbonAPI.Freeze.hold(ring) end
        end)
      end
    end

    EbonAPI.Freeze[EbonAPI.Parameters.animating() and "release" or "hold"](ring)
  else
    if ring then ring:Hide() end
    if not fixed then
      fixed = CreateFrame("Frame", nil, frame)
      frame.ebonapiPrestigeFixed = fixed
    end
    fixed:SetSize(w, h)
    fixed:ClearAllPoints()
    copyPoint(region, fixed)
    if not fixed.ebonapiDrawn then
      fixed.ebonapiDrawn = true
      Replace.piece(fixed, "frame", look("tree.prestige.circleFrame"))
    end
    fixed:Show()
    EbonAPI.LivingPage.scene({ circle = fixed })
  end
end

local function dress()
  local frame = _G.EbonholdPrestigeFrame
  if not frame or dressed then return end
  dressed = true
  inkTexts(frame)

  local sep = cfg("prestige.separator")

  eachRegion(frame, function(region)
    local w, h = region:GetWidth(), region:GetHeight()
    if texturePath(region):find(cfg("prestige.circleTexture"), 1, true) then
      Replace.hide(region)
      frame.ebonapiCircle = { region = region, w = w, h = h }
      setRing(frame)
    elseif near(h, sep[2]) and w > sep[1] then
      Replace.hide(region)
    end
  end)

  for _, child in ipairs({ frame:GetChildren() }) do
    local w, h = child:GetWidth(), child:GetHeight()
    local kind = child:GetObjectType()
    if sized(w, h, "prestige.deal") then
      fadeBackdrop(child)
      inkTexts(child)
    elseif sized(w, h, "prestige.preview") then
      inkTexts(child)
      fadeBackdrop(child)
      openScene(frame, child)
      for _, sub in ipairs({ child:GetChildren() }) do
        if sub:GetObjectType() == "Button" and sized(sub:GetWidth(), sub:GetHeight(), "prestige.previewButton") then
          Replace.piece(sub, "button")
        end
      end
    elseif sized(w, h, "prestige.button") and kind == "Button" then
      Replace.hideChrome(child)
      Replace.piece(child, "button")
      EbonAPI.LivingPage.scene({ button = child })
    elseif sized(w, h, "prestige.bar") then
      EbonAPI.LivingPage.scene({ bar = child })

      if child:GetObjectType() == "StatusBar" then
        if not child.kitNative then
          EbonAPI.Kit.create("EbonAPI", "progress", child:GetParent(), { bar = child })
          child.kitDraw = function() end

          if child.text and child.text.Hide then
            child.text:Hide()
          end
        end
      else
        eachRegion(child, function(region)
          if texturePath(region):find(cfg("tree.progressTexture"), 1, true) then
            if region:GetDrawLayer() == "BACKGROUND" then
              Replace.hide(region)
            else
              tintFill(region)
            end
          end
        end)
      end

      for _, bubble in ipairs({ child:GetChildren() }) do
        if sized(bubble:GetWidth(), bubble:GetHeight(), "prestige.bubble") then
          laid(bubble, "slot", bubble, function(slot)
            slot:SetAllPoints(bubble)
          end):Show()
        end
      end
    end
  end
end

local function undress()
  dressed = false
  restoreBackdrops()
  stopAnimated()

  local fixed = _G.EbonholdPrestigeFrame and _G.EbonholdPrestigeFrame.ebonapiPrestigeFixed
  if fixed then
    fixed:Hide()
    fixed.ebonapiDrawn = nil
  end

  lowerCounts()

  closeScene()
  placer.giveBack()

  for _, slot in pairs(slots) do slot:Hide() end
end

Replace.tab("Prestige", { dress = dress, undress = undress })

Bus.onCore("PLAYER_ENTERING_WORLD", function()
  Bus.after("EbonAPI:prestige.watch", 0.01, watchPreview)
end)

EbonAPI:On("PARAMETER_CHANGED", function(_, name)
  if name == "animationQuality" and dressed then
    setRing(_G.EbonholdPrestigeFrame)
  end
end)
