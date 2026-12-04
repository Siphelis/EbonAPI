# 📊 Performance

Measure how much memory and CPU every addon uses, and find which of your frames, functions and events cost the most, from the EbonAPI window. Your code only has to name what it wants to see.

## What it does

- In the EbonAPI window, the **Performance** page shows the memory and CPU of every loaded addon, EbonAPI and its modules included.
- **Measure for…** records the addons for 1, 5, 15 or 30 minutes while you play. Click an addon to see its history, one bar per time slice.
- With **Also analyze functions**, the end of the measure also lists the heaviest frames, functions and event handlers, under the names you registered with `api:Track` and `api:TrackFunction`.
- Nothing goes to the chat. Messages (`Counters reset.`, `Memory freed: ...`) appear as notices in the window.

## Quick example

```lua
local api = EbonAPI:NewAddon("MyAddon", 1, 0)

local frame = CreateFrame("Frame")
api:Track("Events", frame)                 -- a name you will recognize on the page

local function Refresh()
  -- ...
end

api:TrackFunction("Refresh", Refresh)      -- same, for a function
```

Then open **Performance**, choose **Measure for…**, tick **Also analyze functions**, and play.

## How it works

**CPU** needs the game's profiler. When it is off, the page shows **Profiler off** and a **Turn the profiler on…** button. The game must reload to turn it on or off, so the page asks first (`The game profiler must be on to measure. The interface will reload. Continue?`). When it is on, the page shows `CPU measured – since 5 min`. The time counts from the last reset, because the game resets the CPU counters of every addon at once.

The page has three views:

| View | Shows |
| --- | --- |
| **Dashboard** | four tiles (**Addon CPU**, **Interface memory**, **Frames/s**, **Allocations**) and one row per addon: **ms/s**, **Peak**, **Memory**, **KB/s** |
| **Proportional map** | one cell per addon, sized by CPU, memory or growth (tabs **CPU**, **Memory**, **Growth**). EbonAPI and its modules are in color, other addons in gray. Hover a cell for details |
| **Freezes** | each freeze of 100 ms or more seen during a measure, with its cause: `Cause: EbonAPI`, `Cause: other Lua code` or `Cause: client (outside Lua)` |

**Measure for…** needs the profiler. It shows `Measuring: 1:20 of 5:00` while it runs and `Measurement finished.` at the end. If you reload or close the interface first, the page says `Measurement interrupted (interface reloaded or closed).`

Click an addon row to see its history. Without a measure running, the page says `No measurement session running: start 'Measure for…' to see this addon's history.`

**Reset counters** notes the current memory of every addon as its new baseline and starts the CPU counters again. The page says `Counters reset.`

**Free memory** asks Lua to clean up the whole interface now, and shows the memory before and after: `Memory freed: 20480 KB -> 20100 KB (-380 KB)`. The difference is memory addons no longer used but still held.

## In the window

| Control, on the Performance page | Effect |
| --- | --- |
| **Measure for…** and its duration list (1, 5, 15, 30 min) | records CPU, memory and freezes for that long |
| **Also analyze functions** | heavier: adds the per-piece analysis at the end of the measure |
| **Free memory** | full collection, memory before and after |
| **Reset counters** | new memory baseline, CPU counters started again |
| **Game profiler always on** | warning shown while the profiler stays on after a measure; **Turn the profiler off** reloads the interface to stop it |

## API

| Method | Arguments | Returns |
| --- | --- | --- |
| `api:Track(name, frame)` | label, frame | `true`, or `false` if frame is not a table |
| `api:TrackFunction(name, fn)` | label, function | `true`, or `false` if fn is not a function |

Tracking a frame or function you already track does not add a second entry: it only gives the existing one the new name, and returns `true`.

Register every frame of yours that uses `OnUpdate` or `OnEvent`, and your main functions, under names you will recognize. Without a name, the page can only show the addon as a whole.

## Events

Performance emits no event.

## Limits

| | Value |
| --- | --- |
| Measure durations | 60, 300, 900 or 1800 seconds |
| Freeze threshold | 100 ms |

!!! tip "🎮 Try it"
    Open **Performance** right after login and read the **Memory** column. Press **Measure for…** with 5 min, play, then open the **Proportional map** to see which addon costs the most. Click your addon to read its history.

## See also

- [Logging](logging.md) for the trace, the other diagnostic players can send you.
