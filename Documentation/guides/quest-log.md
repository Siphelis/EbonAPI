# 📜 Quest log

Abandon several quests at once from the game's quest log, and let your addon read, check and abandon quests by their number.

## What it does

- A **Multi-select** switch at the top of the quest log, between the search field and the settings wheel, turns the tracking box of each quest into a selection box, and adds a box to each category title. Nothing in the log moves.
- While the switch is on, a bar at the bottom of the list, shown only when a quest is checked, holds **Abandon (n)**, which opens one confirmation for all the checked quests, and **Cancel**, which clears the selection.
- The confirmation lists the quests by category, with their level in the game's difficulty color, whether they are complete or failed, and their progress. It warns about a complete quest, whose reward would be lost, and about the items a quest would destroy.
- The quests then leave the log one at a time, as the game requires, in one batch: one sound, and one refresh of ProjectEbonhold's Hero's Call Board.
- EbonAPI alone is responsible for abandons. A quest abandoned from anywhere (a batch, the game's own button, ProjectEbonhold or another addon) leaves the log, and `QUEST_ABANDONED` is sent once for it, after its exit is seen.
- Your addon reads the log, checks quests and abandons them through its handle. A quest is its `questID` and a category its rank: nothing relies on a name, so it works whatever the language of the client.

## Quick example

```lua title="MyAddon.lua"
local api = EbonAPI:NewAddon("MyAddon", 1, 0)

-- Offer to abandon every complete quest of the log: the player confirms in EbonAPI's dialog.
local function abandonComplete()
  local ids = {}

  for _, category in ipairs(api:QuestLog()) do
    for _, quest in ipairs(category.quests) do
      if quest.complete then
        ids[#ids + 1] = quest.questID
      end
    end
  end

  return api:AbandonQuests(ids)
end

api:On("QUESTS_ABANDON_DONE", function(event, abandoned, failed)
  api:Debug(#abandoned, "abandoned,", #failed, "failed")
end)
```

`api:AbandonQuests` returns `true` when the confirmation opens, or `false` and a reason: `"busy"` while a batch runs, `"empty"` when none of the quests is in the log. EbonAPI also signals each refusal itself, with its reason, in the Problems page:

| Code | Message | Example |
| --- | --- | --- |
| `QUESTLOG.ABANDON_BUSY` | `Abandon refused: another abandon is already running` | you call `AbandonQuests` while a batch runs |
| `QUESTLOG.ABANDON_EMPTY` | `Abandon refused: none of the requested quests is in your quest log` | you pass `{ 99999 }`, a questID the log does not hold |
| `QUESTLOG.ABANDON_UNCONFIRMED` | `<quest> was not abandoned: its removal from the quest log was not confirmed in time` | the game kept the quest more than 3 seconds after the abandon |

Your handler receives the event name first, then the arguments, as in the example above.

## How it works

### In the quest log

The **Multi-select** switch sits at the top of the quest log, between the search field and the settings wheel. It hides while the log is empty and is greyed while a batch runs. Its label and its tooltip follow the language the player chose in EbonAPI.

Switched on, each quest's tracking box is replaced by a selection box in the same place, on its right, and each category title gets a box of its own, so the titles, the `+` and `-` signs and the text stay where the game puts them. The box of a category title checks or unchecks all its quests, those of a collapsed category too, without opening it; it is half filled when only some of them are checked. The boxes follow their quests when the log scrolls.

The bar shows **Abandon (n)**, which counts the checked quests, and **Cancel**. It appears when a quest is checked and hides when none is. During a batch the button reads `Abandon 2/5`.

**Cancel**, closing the log, or switching multi-select off empties the selection and gives back each quest its tracking box. A quest that leaves the log, abandoned or turned in, is unchecked.

The game's old quest log keeps its own set-up, with boxes and an Abandon button grafted onto it, until ProjectEbonhold redirects the log to its window.

### The confirmation

The confirmation is a [dialog of the Kit](kit.md#dialogs) with content, so it takes the skin's rich presentation:

| Part | Shows |
| --- | --- |
| Title | `Abandon 1 quest` or `Abandon 5 quests` |
| Text | `In 3 categories.` when the quests come from several categories; nothing otherwise |
| List | a framed [tree](../reference/elements.md#tree) with medium rows: each category with the number of its checked quests in a pill, then its quests; when more than 10 quests are checked, the categories start closed, and their chevron opens them |
| A quest | its level before the title, the title in the game's difficulty color for that level, then `Complete` in a green pill, `Failed` in a red pill, or its progress such as `3/6` (the numbers of all its objectives added up) |
| Alerts | a frame with a red border, only when there is a risk: `<quest> is complete: its reward will be lost.` and `<quest> will destroy: <items>` |
| Buttons | **Abandon (n)** in the skin's danger tone, and **Cancel** |

A category the game shows without a title reads `Unnamed category`. **Cancel**, **Esc** or another dialog abandons nothing and leaves the boxes as they were.

To read the level, the progress and the items of every quest, EbonAPI opens the collapsed categories for an instant and closes them again; the selected quest stays selected.

### Any abandon

EbonAPI watches every abandon: each time the game is asked to abandon a quest (`SetAbandonQuest`, then `AbandonQuest`), whether from the game's button, from ProjectEbonhold, from another addon or from a batch, EbonAPI waits for that quest to leave the log.

- When it leaves, `QUEST_ABANDONED` fires once for it, and the Hero's Call Board is asked once for its state. The quest is unchecked in the log.
- The wait lasts 3 seconds at most. A quest still in the log after that is not counted as abandoned: `QUESTLOG.ABANDON_UNCONFIRMED` is signalled with its title, and no `QUEST_ABANDONED` fires for it.
- A quest of a collapsed category is looked for with the category opened for an instant, so it is not taken for abandoned.
- Reading the confirmation starts no wait: it changes nothing.
- A quest that leaves the log because you turned it in is not an abandon: no `QUEST_ABANDONED` fires for it.
- A popup closed without an abandon signals nothing.
- EbonAPI listens to `QUEST_LOG_UPDATE` only while an abandon is expected.

### The batch

The game abandons one quest at a time. For each quest, EbonAPI selects it, abandons it and waits for it as described in [Any abandon](#any-abandon). A quest still in the log after 3 seconds counts as failed, and the batch goes on with the next one. At the end:

- the categories that were collapsed are collapsed again, and the quest that was selected is selected again;
- one sound plays and ProjectEbonhold's Hero's Call Board is asked once for its state, when at least one quest left;
- each quest that could not be abandoned is signalled with its reason, as it fails;
- `QUESTS_ABANDON_DONE` fires.

## Events

| Event | Arguments | Sticky | Fires when |
| --- | --- | --- | --- |
| `QUEST_ABANDONED` | questID, title | no | a quest left the log after an abandon from anywhere, seen once it has gone; `title` is for display only |
| `QUESTS_ABANDON_DONE` | abandoned, failed | no | a batch ended: two lists of questIDs, in the order of the batch |

## API

| Method | Returns | Raises when |
| --- | --- | --- |
| `api:QuestLog()` | the categories of the log, collapsed ones included, in the order of the log: `{ rank, title, collapsed, quests }`, each quest `{ questID, title, level, complete, daily }`. A category is found by `rank` (1 for the first header), never by `title` | never |
| `api:CheckedQuests()` | the questIDs checked in the log, in the order of the log | never |
| `api:CheckQuests(ids, on)` | nothing. Checks the quests of `ids`, or unchecks them when `on` is `false`; a questID not in the log is ignored. The boxes show it at once | never |
| `api:IsAbandoning()` | `true` while a batch runs | never |
| `api:AbandonQuests(ids, skipConfirm)` | `true` when the confirmation opens; `false, "busy"` while a batch runs; `false, "empty"` when no quest of `ids` is in the log. A questID not in the log or given twice is left out. With `skipConfirm`, the batch starts without the confirmation and returns `true`: keep it for a choice the player already confirmed in your addon. Each refusal is also signalled by EbonAPI | never |
| `api:CancelAbandon()` | `true` when a batch running is stopped: no later quest of it is abandoned; `false` otherwise. The quest waited for at that moment is still watched, and `QUEST_ABANDONED` follows if it leaves the log | never |

## Limits

| | Value |
| --- | --- |
| Batches | one at a time |
| Wait for one quest | 3 seconds, then `QUESTLOG.ABANDON_UNCONFIRMED` is signalled |
| Checked quests with the categories of the confirmation open | 10; above, they start closed |

!!! tip "🎮 Try it"
    Open the quest log (**L**), tick **Multi-select** at the top of the list, check a category title and one more quest, then click **Abandon (n)** in the bar at the bottom: the confirmation lists them by category, with their level and progress.

## See also

- [Kit: Dialogs](kit.md#dialogs) for the confirmation.
- [ProjectEbonhold](ebonhold.md) for the Hero's Call Board.
- [AutoCallboard](../modules/autocallboard.md), which does not take a contract abandoned this way again before the next reset.
