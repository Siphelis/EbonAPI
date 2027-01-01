local NS = SkillTreeAutoLoad
local Faces = {}
NS.Dense.Faces = Faces

local EbonAPI = EbonAPI
local kit = EbonAPI.LivingPage.kit
local setShown = EbonAPI.Lib.setShown
local floor, max, min = math.floor, math.max, math.min
local ipairs, pairs, next, table = ipairs, pairs, next, table
local CreateFrame = CreateFrame

local EMBLEMS = { file = "TreePresets", columns = 25, side = 40, wide = 1024, tall = 512 }
local PAINTINGS = { file = "TreeClasses", columns = 28, side = 36, wide = 1024, tall = 512 }
local PAGES = { file = "TreeBook", columns = 6, side = 40, wide = 256, tall = 256 }
local TICK, BEAT, HASTE = 0.02, 0.06, 3
local FOOT, RISE = 0.935, 0.758
local FULL, CALM, LOOP, STAGGER = 22, 16, 2.4, 0.37

local PRESETS = {
    dps_cac = { first = 0, count = 24, period = 1.8 },
    crit_hate = { first = 24, count = 22, period = 1.5 },
    dps_caster = { first = 46, lead = 4, count = 44, period = 2.6 },
    resist_magique = { first = 94, count = 34, period = 2 },
    endurance = { first = 128, count = 32, period = 2.2 },
    pv = { first = 160, count = 16, period = 1.5 },
    armure = { first = 176, count = 38, period = 2.4 },
    artisans = { first = 214, count = 20, period = 1.4 },
    essences = { first = 234, lead = 4, count = 47, period = 2.8 },
}
local CLASSES = {}
local BOOK = { sheet = PAGES, beat = BEAT, first = 0, lead = 8, count = 28, period = 1.68, phase = 0 }

for _, film in pairs(PRESETS) do
    film.sheet, film.beat, film.lead, film.phase = EMBLEMS, BEAT, film.lead or 0, 0
end

local function Reel(first, count, phase)
    return { sheet = PAINTINGS, beat = LOOP / count, first = first, lead = 0, count = count, period = LOOP, phase = phase }
end

for index, token in ipairs({
    "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "DRUID",
}) do
    local rank = index - 1
    CLASSES["classe_" .. token] = {
        full = Reel(rank * FULL, FULL, rank * STAGGER),
        calm = Reel(10 * FULL + rank * CALM, CALM, rank * STAGGER),
        rest = 10 * (FULL + CALM) + rank,
    }
end

local clock
local moving = {}

local function Spec() return EbonAPI.Common.get("stal.seals") end

local function Cut(texture, sheet, cell, cut)
    local left, right, top, bottom = kit.cell(cell, sheet.columns, sheet.side, sheet.side, sheet.wide, sheet.tall)
    texture:SetTexCoord(left, right, top + (bottom - top) * cut, bottom)
end

local function Load(texture, sheet)
    if texture.path == sheet.file then return end
    texture.path = sheet.file
    texture:SetTexture(EbonAPI.Skins.value("media.skin.living") .. sheet.file)
end

local function Size(texture, side, lift, share)
    texture:SetWidth(side)
    texture:SetHeight(side * share)
    texture:SetPoint("BOTTOM", texture:GetParent(), "CENTER", 0, lift - side / 2)
end

local function Draw(face, cell)
    face.cell = cell
    Cut(face.film, face.look.sheet, cell, face.cut)
    if face.dull then Cut(face.base, face.look.sheet, cell, 0) end
end

local function Halt(face)
    moving[face], face.time = nil, nil
end

local function Step(face, elapsed)
    local look = face.look
    local last = look.lead + look.count
    local time = face.time + (face.lively and elapsed or elapsed * HASTE)
    if face.lively and time >= look.lead * look.beat + look.period then time = time - look.period end
    local step = floor(time / look.beat)
    face.time = time
    if not face.lively and step >= last + look.lead then Halt(face) end
    local cell = look.first + (step < last and step or max(0, last + look.lead - 1 - step))
    if cell ~= face.cell then Draw(face, cell) end
end

local function Tick(elapsed)
    for face in pairs(moving) do Step(face, elapsed) end
    if not next(moving) then clock:Hide() end
end

local function Rouse(face)
    face.lively = face.look and kit.animating() and (face.steady or face.hovered) or false
    if not face.lively or face.time then return end
    face.time, moving[face] = face.steady and face.look.phase or 0, true
    clock:Show()
end

local function Letters(name)
    local first, parts = nil, {}
    for word in name:gmatch("%S+") do
        local letter = word:match("^[%z\1-\127\194-\244][\128-\191]*")
        if letter and #parts < 2 then parts[#parts + 1] = letter end
        first = first or word
    end
    if #parts > 1 then return table.concat(parts) end
    local text = ""
    for letter in (first or ""):gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        text = text .. letter
        if select(2, text:gsub("[%z\1-\127\194-\244]", "")) == 2 then break end
    end
    return text
end

local function Write(face, item)
    local tones = Spec().tones
    local ink, share = tones.text, tones.share
    local red, green, blue = EbonAPI.SavesViews.hexColor(item.dot)
    if not red then red, green, blue = unpack(ink) end
    face.text:SetText(Letters(item.name or ""))
    face.text:SetTextColor(ink[1] + (red - ink[1]) * share, ink[2] + (green - ink[2]) * share, ink[3] + (blue - ink[3]) * share)
end

local function Stage(owner)
    local face = CreateFrame("Frame", nil, owner)
    face:SetAllPoints(owner)
    face:SetFrameLevel(owner:GetFrameLevel() + 2)
    face.film = face:CreateTexture(nil, "ARTWORK")
    return face
end

function Faces.Create(root)
    clock = kit.clock(root, Tick, TICK, "seals")
end

function Faces.Sign(button, token)
    local face, look = Stage(button), token and CLASSES["classe_" .. token].full or BOOK
    face.look, face.cut = look, 0
    face.film:SetAllPoints(face)
    Load(face.film, look.sheet)
    Draw(face, look.first)
    return face
end

function Faces.New(seal)
    local spec, face = Spec(), Stage(seal)
    face.disc = face:CreateTexture(nil, "BACKGROUND")
    face.disc:SetTexture(EbonAPI.DressTree.artPath("living") .. "TreeNodes")
    face.disc:SetTexCoord(7 / 8, 1, 2 / 8, 3 / 8)
    face.disc:SetPoint("CENTER", face, "CENTER", 0, 0)
    face.disc:SetWidth(spec.disc)
    face.disc:SetHeight(spec.disc)
    face.base = face:CreateTexture(nil, "BORDER")
    face.text = face:CreateFontString(nil, "OVERLAY")
    EbonAPI.Bricks.font(face.text, "small")
    face.text:SetPoint("CENTER", face, "CENTER", 0, 0)
    return face
end

function Faces.Fill(face, item)
    local spec, share = Spec(), item.owned or 0
    local key = tostring(item.id):match("^preset:(.+)$")
    local class, look = CLASSES[key], PRESETS[key]
    local full = share >= 1
    if class and share > 0 and kit.animating() then look = full and class.full or class.calm end
    if look ~= face.look or not kit.animating() then Halt(face) end
    face.look, face.steady, face.dull = look, class or full, look and not class and not full
    face.cut = face.dull and FOOT - RISE * share or 0
    local base, film = face.base, face.film
    if class then
        Load(base, PAINTINGS)
        Cut(base, PAINTINGS, class.rest, 0)
        Size(base, spec.class, 0, 1)
    elseif look then
        Load(base, EMBLEMS)
        Size(base, spec.emblem, spec.lift, 1)
    elseif item.icon then
        if base.path ~= item.icon then SetPortraitToTexture(base, item.icon) end
        base.path = item.icon
        base:SetTexCoord(0, 1, 0, 1)
        Size(base, spec.picture, 0, 1)
    end
    local tone = face.dull and spec.dull or 1
    base:SetDesaturated(face.dull and true or false)
    base:SetVertexColor(tone, tone, tone)
    setShown(base, class or face.dull or not look and item.icon)
    setShown(film, look and share > 0)
    if look then
        Load(film, look.sheet)
        Size(film, class and spec.class or spec.emblem, class and 0 or spec.lift, 1 - face.cut)
        film:SetAlpha(look.sheet == PAINTINGS and not full and min(1, 12 * share) * (0.55 + 0.45 * share) or 1)
        Draw(face, face.time and face.cell or look.first)
    end
    if class or look or item.icon then face.text:SetText("") else Write(face, item) end
    Rouse(face)
end

function Faces.Hover(face, on)
    face.hovered = on
    Rouse(face)
end

function Faces.Still()
    for face in pairs(moving) do
        face.hovered = nil
        Halt(face)
        Draw(face, face.look.first)
    end
end
