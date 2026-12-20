local _, ns = ...

local max = math.max
local GetBackpackCurrencyInfo = GetBackpackCurrencyInfo

local SIZE, NEAR, GAP = 14, 3, 10

local Tokens = {}
ns.Tokens = Tokens

function Tokens.Attach(f, win)
    f.tokens = {}
    f.tokenBar = win:Add("bar", { layout = "NONE", width = 1, height = SIZE })
    f.tokenBar:Hide()
end

local function token(f, index)
    local held = f.tokens[index]
    if not held then
        held = { count = EbonAPI.Bricks.text(f.tokenBar.body, "small", "text") }
        held.icon = f.tokenBar:Add("icon", {
            size = SIZE,
            icon = function() return held.texture end,
            link = function() return held.item and "item:" .. held.item or nil end,
        })
        held.count:SetPoint("LEFT", held.icon, "RIGHT", NEAR, 0)
        f.tokens[index] = held
    end
    return held
end

function Tokens.Layout(f, width)
    local x, used = 0, 0
    for index = 1, MAX_WATCHED_TOKENS or 0 do
        local name, count, _, texture, item = GetBackpackCurrencyInfo(index)
        if name then
            used = used + 1
            local held = token(f, used)
            held.texture, held.item = texture, item
            held.count:SetText(count)
            held.icon:Refresh()
            held.icon:ClearAllPoints()
            held.icon:SetPoint("TOPLEFT", f.tokenBar.body, "TOPLEFT", x, 0)
            held.icon:Show()
            held.count:Show()
            x = x + SIZE + NEAR + held.count:GetStringWidth() + GAP
        end
    end
    for index = used + 1, #f.tokens do
        f.tokens[index].icon:Hide()
        f.tokens[index].count:Hide()
    end
    if used == 0 then
        f.tokenBar:Hide()
        return
    end
    ns.SizeOf(f.tokenBar, max(width, x - GAP), SIZE)
    f.tokenBar:Show()
end
