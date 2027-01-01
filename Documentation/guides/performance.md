# 📊 Performance

Measure how much memory and CPU every addon uses, and find which of your frames, functions and events cost the most, from the EbonAPI window. Your code only has to name what it wants to see.

## What it does

- In the EbonAPI window, the **Performance** page shows the memory and CPU of every loaded addon, EbonAPI and its modules included.
- **Measure for…** records the addons for 1, 5, 15 or 30 minutes while you play. Double-click an addon to see its history, one bar per time slice.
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

**CPU** needs the game's profiler. When it is off, the page shows **Profiler off**. The game must reload to turn it on or off, so **Measure for…** asks first (`The game profiler must be on to measure. The interface will reload. Continue?`). When it is on, the page shows `CPU measured – since 5 min`. The time counts from the last reset, because the game resets the CPU counters of every addon at once.

The page has three views:

| View | Shows |
| --- | --- |
| **Dashboard** | four tiles (**Addon CPU**, **Interface memory**, **Frames/s**, **Allocations**) and one row per addon: **ms/s**, **Peak**, **Memory**, **KB/s**. It lists the first 11 addons of the column you sort by. On the right: the CPU of the last 60 seconds, and the parts of the addon you click, for that column |
| **Proportional map** | one cell per addon, sized by CPU, memory or growth (tabs **CPU**, **Memory**, **Growth**). EbonAPI and its modules are in color, other addons in gray. Hover a cell for details |
| **Freezes** | each freeze of 100 ms or more seen during a measure, with its cause: `Cause: EbonAPI`, `Cause: other Lua code` or `Cause: client (outside Lua)` |

**Measure for…** needs the profiler. It shows `Measuring: 1:20 of 5:00` while it runs and `Measurement finished.` at the end. If you reload or log out first, the run is still saved and marked as interrupted. The Performance page then shows `Measurement interrupted (interface reloaded or closed).`, or says that the function analysis is missing when it had been requested.

**The square** ends a running measure at once: it takes the place of the triangle at the bottom right while the measure runs (its tip reads "Stop the measurement now (the run is kept)"). It closes the run by the same path as a normal end: totals per addon, series, freezes, pieces, the function analysis if **Also analyze functions** was ticked, and then the profiler is restored. The recorded duration is the real elapsed time, and every rate (ms/s, KB/s) is computed on that real duration. You type no command.

**Logout or reload during a run.** On `PLAYER_LOGOUT`, a run in progress (running or scanning) is saved at once with everything that can be measured: totals, series, freezes and pieces. It is marked interrupted and keeps its real duration and its timed functions. The function analysis cannot run at that moment: when it had been requested, the Performance page says it is missing. If saving fails, the error is reported like any other Lua error. A client crash gives no `PLAYER_LOGOUT`, so it still leaves only the freezes, as before.

Double-click an addon row to see its history. Without a measure running, the page says `No measurement session running: start 'Measure for…' to see this addon's history.`

**Reset counters** notes the current memory of every addon as its new baseline and starts the CPU counters again. The page says `Counters reset.`

**Free memory** asks Lua to clean up the whole interface now, and shows the memory before and after: `Memory freed: 20480 KB -> 20100 KB (-380 KB)`. The difference is memory addons no longer used but still held.

**Stored runs.** Runs are kept across loads and new tests. At most 3 are kept: when a fourth arrives, the oldest is dropped.

## Freeze records

A freeze is an interval of 100 ms or more between two consecutive checks of the interface. Its duration is measured with the clock between those two checks. If the clock goes backwards or jumps (another addon restarted the profiler clock), the duration falls back to the engine's `elapsed` value and the record carries the `reset` flag.

A measure keeps the full record of its 30 longest freezes. Every freeze is also kept in the series `fz.all`, see below.

The fields after the 20 original fields of a freeze line are:

| Field | Name | Content |
| --- | --- | --- |
| 21 | `evMs` | unused: old field of the per-event measure, which has been removed; it is always written empty and read only for older runs |
| 22 | `evMsTop` | unused: old field of the per-event measure, which has been removed; it is always written empty and read only for older runs |
| 23 | `outside` | CPU spent outside addons, in ms, stored to one decimal |
| 24 | `gsMs` | time spent in `gsub` during the freeze, in ms, stored to one decimal |
| 25 | `ppN` | number of calls to `PrimaryProfession_Update` during the freeze |

A measure written in format 1 (20 fields) still reads. Fields missing from a line, such as 24 and 25 in older runs, are absent for those freezes.

Two more series are recorded with a measure:

- `fz.all` lists every freeze, up to 4,000. Its parallel lists are `n` (count), `t` (time in tenths of a second), `d` (duration in ms), `sc` (script CPU of the interval, in ms) and `f` (flags: 1 for combat, 2 for loading).
- `rec.sc` holds the script CPU summed over each one-second sample, with the same encoding as the other series.

## Reading a freeze record

Each freeze shows these lines, from top to bottom:

| Line | Meaning |
| --- | --- |
| **Scripts** | CPU spent in Lua scripts during the freeze (`sc`) |
| **Client, excluding scripts** | the freeze duration minus **Scripts**, never negative: time spent by the game client outside Lua |
| **Outside addons (game interface)** | **Scripts** minus the CPU of all addons over the same window, never negative: the code of the game interface itself |
| **Addon list** | the 5 most expensive addons over the window, in ms. It is completed at the next one-second sample that refreshes the addon counters, so a very recent freeze may not show it yet |
| **Cause** | the verdict, based on the lines above: `Cause: EbonAPI`, `Cause: other Lua code`, `Cause: client (outside Lua)`, or **Loading** for a freeze during a loading screen |

The summary covers every freeze of the measure, not only the 30 kept:

| Row | Shows |
| --- | --- |
| **Out of combat**, **In combat**, **Loading** | the number of freezes, their total duration, and the shares of **Scripts** and **Client** in that duration |

Below the three rows, the freezes are counted by duration: 100-150 ms, 150-250 ms, 250-500 ms, 500-1000 ms, and more than 1000 ms.

## The gsub trap

Some addons call `gsub` very often, and the CPU figures of the profiler do not show those calls on their own. During a measure, Performance hooks `gsub` to count them:

- The original `string.gsub` is kept aside. `hooksecurefunc` is applied to `gsub` in the `string` table, and to the global `gsub` as well when that global exists.
- EbonAPI installs each hook once, when its target function is available. The targets are `string.gsub`, the global `gsub` if it exists, and `PrimaryProfession_Update` if it exists. Installed hooks remain for the rest of the client session; they collect data only while a measurement is running.
- Each freeze records two values:
  - **gsub time in the frame**: the time spent in `gsub` during the freeze.
  - **PrimaryProfession_Update calls**: the number of calls to that function during the freeze. This value is recorded only when the global function `PrimaryProfession_Update` exists.
- The summary adds the values of all the freezes of the measure.

Limits of the trap:

- A call made through a local variable saved before the hook was installed (`local g = string.gsub`) bypasses the hook. Its profiler time and call count are included in **seen by the profiler**. When a later intercepted call occurs, the profiler delta is reported under **not intercepted**; calls after the last intercepted call may appear only in the profiler total.
- The calls made inside the original `gsub` are counted by the profiler only, not by the hook.

## Function analysis

With **Also analyze functions**, the end of the measure scans the pieces of every addon. For each piece, the page shows two times:

- its own CPU time;
- the time **with callees**, the CPU of the piece including the functions it calls. It is shown beside the own time.

The scan lists the 30 most expensive frames as entry points, ranked by their own time.

The measure of CPU per event was removed, because its values were not reliable and the cause was not established.

## In the window

| Control, on the Performance page | Effect |
| --- | --- |
| **Measure for…** (triangle) and its duration list (1, 5, 15, 30 min) | records CPU, memory and freezes for that long |
| **Also analyze functions**, in the same list | heavier: adds the per-piece analysis at the end of the measure |
| **Free memory** (broom) | full collection, memory before and after |
| **Reset counters** (round arrow) | new memory baseline, CPU counters started again |
| **Turn the profiler off**, in the same list while the profiler is on | reloads the interface to stop the profiler |

## API

| Method | Arguments | Returns |
| --- | --- | --- |
| `api:Track(name, frame)` | label, frame | `true`, or `false` if frame is not a table |
| `api:TrackFunction(name, fn)` | label, function | `true`, or `false` if fn is not a function |

Tracking a frame or function you already track does not add a second entry: it only gives the existing one the new name, and returns `true`.

Register every frame of yours that uses `OnUpdate` or `OnEvent`, and your main functions, under names you will recognize. Without a name, the page can only show the addon as a whole.

## TimeFunction

- `api:TimeFunction` replaces the table field only while a measure is recording.
- A call made through a local copy of the function (`local f = T.f`) is not measured: call through the field (`T.f(...)`).
- `api:TrackFunction` only names a function, without measuring it.

## Events

Performance emits no event.

## Limits

| | Value |
| --- | --- |
| Measure durations | 60, 300, 900 or 1800 seconds |
| Freeze threshold | 100 ms |
| Freezes kept in full (longest) | 30 |
| Freezes in the series `fz.all` | 4,000 |
| Frames listed by the function analysis | 30 |

!!! tip "🎮 Try it"
    Open **Performance** right after login and read the **Memory** column. Press **Measure for…** with 5 min, play, then open the **Proportional map** to see which addon costs the most. Double-click your addon to read its history.

## See also

- [Logging](logging.md) for the trace, the other diagnostic players can send you.
