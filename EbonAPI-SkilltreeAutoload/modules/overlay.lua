local NS = SkillTreeAutoLoad

local Overlay = {}
NS.Overlay = Overlay

local function DenseToken(name) return EbonAPI.Skins.value("tree.dense." .. name) end

local HexToRGB = NS.HexToRGB

function Overlay.Tone(currency)
    local red, green, blue = HexToRGB((NS.PresetsData and NS.PresetsData.currencyColor or {})[currency])
    return red and { red, green, blue }
end

function Overlay.NodeHalo(btn, currency)
    local tone = Overlay.Tone(currency)
    if btn.jewel and btn.jewel.on then
        if btn.halo then btn.halo:Hide() end
        NS.Dense.Jewels.Mark(btn, true, tone)
        return
    end
    local grow = DenseToken("nodeHaloGrow")
    local tex = btn.halo
    if not tex then
        tex = btn:CreateTexture(nil, "BACKGROUND")
        btn.halo = tex
    end
    tex:SetTexture(DenseToken("nodeHaloTex"))
    tex:SetBlendMode("BLEND")
    tex:ClearAllPoints()
    tex:SetPoint("TOPLEFT", btn, "TOPLEFT", -grow, grow)
    tex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", grow, -grow)

    if tone then
        tex.paintKey = nil
        tex:SetVertexColor(tone[1], tone[2], tone[3])
    else
        local key = DenseToken("hubKey")
        if tex.paintKey ~= key then
            tex.paintKey = key
            EbonAPI.Palette.paint(tex, "SetVertexColor", key)
        end
    end
    tex:SetAlpha(1)
    tex:Show()
end

function Overlay.HideNodeHalo(btn)
    if not btn then return end
    if btn.halo then btn.halo:Hide() end
    NS.Dense.Jewels.Mark(btn, false)
end

function Overlay.ClassHalo(button, hub, own)
    local grow = DenseToken("haloGrow")
    local tex = button.halo
    if not tex then
        tex = button:CreateTexture(nil, "BACKGROUND")
        button.halo = tex
    end
    tex:SetTexture(DenseToken("hubRing"))
    tex:SetBlendMode("BLEND")
    local r, g, b = HexToRGB(hub and hub.color)
    if r then
        tex:SetVertexColor(r, g, b)
    else
        EbonAPI.Palette.paint(tex, "SetVertexColor", DenseToken("hubKey"))
    end
    tex:SetAlpha(own and 1 or 0.7)
    tex:ClearAllPoints()
    tex:SetPoint("TOPLEFT", button, "TOPLEFT", -grow, grow)
    tex:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", grow, -grow)
    tex:Show()
end

function Overlay.HideClassHalo(button)
    if button and button.halo then button.halo:Hide() end
end
