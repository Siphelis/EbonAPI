# Localized window

A small frame whose title, button and greeting use the shared language: the game client's language, when your addon has texts for it. A minimap button opens it.

```lua title="Greeter.lua"
local api = EbonAPI:NewAddon("Greeter", 1, 0)

if not api then
  return
end

local L = api:Locale({
  enUS = {
    TITLE = "Greeter",
    HELLO = "Hello, %s!",
    CLOSE = "Close",
    BUTTON_TIP = "Click: open or close the greeting.",
  },
  frFR = {
    TITLE = "Salutations",
    HELLO = "Bonjour, %s !",
    CLOSE = "Fermer",
    BUTTON_TIP = "Clic : ouvrir ou fermer les salutations.",
  },
})

local frame = CreateFrame("Frame", "GreeterFrame", UIParent)
frame:SetWidth(280)
frame:SetHeight(110)
frame:SetPoint("CENTER")
frame:SetBackdrop({
  bgFile = "Interface/Tooltips/UI-Tooltip-Background",
  edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
  tile = true, tileSize = 16, edgeSize = 16,
  insets = { left = 4, right = 4, top = 4, bottom = 4 },
})
frame:SetBackdropColor(0, 0, 0, 0.85)
frame:Hide()

-- Bound labels: EbonAPI sets their text from the translation key.
local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
title:SetPoint("TOP", 0, -12)
api:Localized(title, "TITLE")

local close = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
close:SetWidth(80)
close:SetHeight(22)
close:SetPoint("BOTTOM", 0, 12)
close:SetScript("OnClick", function() frame:Hide() end)
api:Localized(close, "CLOSE")

-- A label built from a format string: read from the L table.
local greeting = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
greeting:SetPoint("TOP", title, "BOTTOM", 0, -10)
greeting:SetText(string.format(L.HELLO, UnitName("player")))

-- The language code in use: "enUS", "frFR", ...
api:Print("Greeter language: " .. api:GetLanguage())

-- The minimap button opens and closes the frame.
api:MinimapButton({
  tipKey = "BUTTON_TIP",
  onClick = function()
    if frame:IsShown() then
      frame:Hide()
    else
      frame:Show()
    end
  end,
})
```

## What happens

1. `api:Locale({...})` registers your texts, one table per language code, and returns the table `L`. The language is the game client's: enUS, frFR, deDE or esES (esMX counts as esES); on any other client it is English (`enUS`). Your table for that language is used when it exists. A key missing in your table falls back to your `enUS` text.
2. `api:Localized(title, "TITLE")` sets the font string's text from the key. It returns the widget. The key must be a string and the widget needs a `SetText` method. Swapping the arguments, as in `api:Localized("TITLE", title)`, raises `Greeter: api:Localized expects a translation key, got table`. Passing a plain table with no `SetText` raises `... expects a widget with SetText for the key 'TITLE', got table`. Same for the close button.
3. The greeting is built with `string.format`, so it cannot be bound: read `L.HELLO` and set the text yourself. `api:GetLanguage()` returns the code in use.
4. `api:MinimapButton` adds a button around the minimap. Clicking it shows the frame, or hides it when it is open. `tipKey` is a key of your texts; `tip` takes a plain string instead.

!!! tip "🎮 Try it"
    Click the Greeter button on the minimap to open the frame. On a French client the title, the close button and the greeting are in French; on any other client they are in English.
