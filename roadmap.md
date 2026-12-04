# GUI refresh roadmap

Status of the Open Sound Meter UI redesign. The target design is the "OSM UI Redesign" canvas, which has five boards: Workspace, Setup flow, Command palette, Trace library & compare, and SPL monitor.

**Legend:** ✅ done · 🚧 in progress · ⬜ not started · 🔧 needs backend (C++) work

Work branch: `gui-refresh-workspace`. To build and run locally, use `./dev.sh` (see the script header for options).

## Overview

| Phase | Board | Status | Estimate |
|---|---|---|---|
| 1 | Workspace | 🚧 | 2–3 weeks |
| 2 | Command palette | ✅ (first version) | 3–5 days |
| 3 | Inspector migration (remaining panels) | ✅ (remote item untested) | 1–2 weeks |
| 4 | Setup flow | ⬜ 🔧 | 2–4 weeks |
| 5 | SPL monitor | ⬜ 🔧 | 1–2 weeks |
| 6 | Trace library & compare | ⬜ 🔧 | 2–4 weeks |

---

## Phase 1: Workspace

### Foundation
- ✅ Design tokens in `qml/Theme.qml` (dark from the design, plus a light variant), registered as the `Theme 1.0` singleton
- ✅ Material colours (accent, background, foreground) driven by the theme, so existing panels follow it
- ✅ Plot colours in `src/chart/palette.cpp` match the theme surfaces
- ✅ Shared elements in `qml/workspace/`: `PanelButton`, `Segmented`, `SectionLabel`, `LevelBar`, `Kbd`
- ✅ `dev.sh` for a one-command rebuild and run
- ⬜ Bundle fonts (Inter, JetBrains Mono). The UI currently uses system fonts plus Menlo/Consolas.
- ⬜ Replace the remaining Material controls (DropDown, SpinBox) with compact themed ones. They are 48 px tall, while the design uses 32 px.

### Header
- ✅ Project name, plus opened/saved time
- ✅ "Measuring · N live" status
- ✅ Generator button: click toggles; `⋯` opens settings. Works with a remote-controlled generator.
- ✅ View tabs: Transfer, Impulse, RTA, Spectrogram, SPL (presets for the plot panes)
- ✅ Pane count switch (1/2/3)
- ✅ "Search or run… ⌘K" opens the command palette
- ✅ About opens from the logo; ☰ opens the side menu when the menu bar is hidden
- ⬜ Show generator output channels in the button. Channels are a `QSet<int>` and aren't readable from QML yet. 🔧
- ⬜ Real autosave time in the subtitle. `AutoSaver` has no signals yet. 🔧
- ⬜ "+" tab: save the current pane layout as a user view
- ⬜ "Library" and "New session" buttons (depend on phases 4 and 6)

### Sources sidebar
- ✅ Measurement cards: colour, name, eye toggle, channels, delay, M/R levels, mode/averaging chip
- ✅ Selected card draws a border in its own colour
- ✅ Clone/delete appear on hover
- ✅ "Sources · N" header with "+" menu; dashed "+ Add source · group · math" button
- ✅ Generator, plot count and About/Remote moved out of the sidebar. Their shortcuts (Ctrl+G, Ctrl+1–4) still work.
- ⬜ Coherence chip ("coh 94%"). Needs an average-coherence value from `Measurement`. 🔧
- ⬜ Show real channel names ("In 3") from the device instead of numbers; show "Loop" for the loopback channel
- ⬜ Restyle the rows for stored traces, math sources, filters, EQ, windowing, groups and remote items
- ⬜ Separate "Live measurements" and "Stored" sections, keeping drag-to-reorder and grouping
- ⬜ Group drill-down header in the new style

### Plot area
- ✅ Plots inset on the page background
- ⬜ Plot header strip: title, resolution, range and target chips (currently a type dropdown in the corner)
- ⬜ Cursor readout card (frequency, magnitude, phase, coherence)
- ⬜ Rounded plot cards with spacing instead of SplitView handles

### Inspector
- ✅ Right-hand inspector column; it stays visible on windows ≥ 1280 px wide and otherwise appears when something is selected
- ✅ Measurement inspector: input (device, channels, input filter, calibration), analysis (resolution, averaging, window, reset), delay (value, apply estimate, estimate/Δ, polarity), level (gain, 94 dB, reference offset), store snapshot
- ✅ All panels open in the inspector (phase 3)
- ⬜ "Track delay" (continuous delay following). Needs new logic in `Measurement`. 🔧
- ⬜ Keep spin boxes in sync when a value is changed from outside (palette, remote)

### Status bar
- ✅ Input device and sample rate of the selected (or first) measurement; device errors in red
- ✅ Source count, remote on/off (click for settings), version
- ⬜ Buffer size, CPU load, dropout count. Not tracked by the audio layer yet. 🔧
- ⬜ Number of connected remote clients 🔧

---

## Phase 2: Command palette

- ✅ ⌘K / Ctrl+K opens and closes it (the Calculator moved to ⌘⇧K)
- ✅ Search across actions, sources, views, file and help commands, with ranking
- ✅ Keyboard: ↑↓, PgUp/PgDn, ↵ to run, esc to close
- ✅ Actions for the selected measurement: apply estimated delay, store snapshot, invert polarity
- ✅ Global actions: apply estimated delay to all, store all, reset averages, generator on/off, target curve, add any source type
- ✅ Per-source entries: settings, delay (with current value), show/hide
- ✅ Views: presets, pane count, "Show <plot>", dark/light mode, calculator
- ✅ File (new, open, save, import, remote) and help (shortcuts, about, updates)
- ⬜ ⇥ "apply to all sources" modifier
- ⬜ Recent projects
- ⬜ Plot settings entries ("Magnitude › range", …)
- ⬜ Help article "How the delay finder works"
- ⬜ Remember recently used commands and rank them higher

---

## Phase 3: Inspector migration

All bottom-bar panels now have a vertical version, registered in `PropetiesBar.inspectorPanels`. Every panel was opened in the running app and screenshotted, with no QML errors.

**Shared building blocks** (in `qml/workspace/`)
- ✅ `InspectorPage`, `InspectorSection`, `FieldRow`, `Hint`, `PanelTitle`, `SourceTitle`
- ✅ `PlotAxesSection` (x/y ranges that stay in sync with mouse zoom) and `PlotOutputSection` (source filter, "Save plot as image…")

**Sources**
- ✅ Measurement → `MeasurementInspector.qml`
- ✅ Stored → `StoredInspector.qml`
- ✅ Math (Union) → `UnionInspector.qml`
- ✅ Group → `GroupInspector.qml`
- ✅ Equalizer → `EqualizerInspector.qml`
- ✅ Filter → `FilterInspector.qml`
- ✅ Windowing → `WindowingInspector.qml`
- ✅ Standard line → `StandardLineInspector.qml`
- 🚧 Remote item → `RemoteItemInspector.qml` (written, not yet tested: needs a remote connection)

**Plots**
- ✅ Magnitude, Phase, Impulse, Step, RTA, Coherence, Group delay, Phase delay, Spectrogram, Level, Crest factor, Nyquist → `<Type>Inspector.qml`
- ✅ SPL meter → `MeterInspector.qml`

**Other**
- ✅ Generator → `GeneratorInspector.qml`
- ✅ Remote → `RemoteInspector.qml`
- ✅ Target curve → `TargetTraceInspector.qml`
- ✅ Wavelength calculator → `CalculatorInspector.qml`

**Follow-ups**
- ⬜ Remove the old `*Properties.qml` files and the bottom bar. The bar is kept only as a fallback for panels missing from the map, and it is never shown now.
- ⬜ RTA and Spectrogram build their axis rows inline (whole-number Hz/dB/s). Move them to `PlotAxesSection` (with `xDecimals: 0` and `xStep: 1`).
- ⬜ Group delay and Phase delay have their own scaled y rows. Add `yScale` to `PlotAxesSection` and use it.
- ⬜ RTA's y unit is hard-coded to "dB", even in phons mode (pre-existing).
- ⬜ Spectrogram axis fields don't follow mouse zoom (pre-existing).
- ⬜ `elements/TitledCombo.qml` and `elements/Select.qml` use an undefined name `none` in `ToolTip.visible` (pre-existing).
- ⬜ Equalizer: the band list is still edited only on the Magnitude plot. Consider a band table in the inspector.

## Phase 4: New session / setup flow

- ⬜ Four-step wizard UI: interface → inputs → test signal → review
- ⬜ Step 1: device list with signal indicator, sample rate, buffer
- ⬜ Step 2: live meters on every input before any measurement exists 🔧
- ⬜ Step 2: automatic loopback detection (correlate inputs with the generator output) 🔧
- ⬜ Step 2: mic and calibration file per input
- ⬜ Step 3: test signal picker with level and fade-in; Esc mutes
- ⬜ Step 4: create one measurement per mic with automatic delay
- ⬜ Rig templates (save/load I/O, mics and views) 🔧

## Phase 5: SPL monitor

- ⬜ SPL view: LAeq rolling, LAS now, LCpeak max, LCeq − LAeq tiles (the Leq meter and weighting already exist)
- ⬜ Configurable limit, with "stays under / over" guidance
- ⬜ Long-term level logging (hours) and a history chart 🔧
- ⬜ Notes pinned to the timeline
- ⬜ Export the log (CSV) 🔧

## Phase 6: Trace library & compare

- ⬜ Library screen: list of stored traces with filter and metadata
- ⬜ Tags on stored traces (saved in the project file) 🔧
- ⬜ Multi-select overlay, spread (±dB) and deviation from target (dB rms) 🔧
- ⬜ Suggested EQ: fit bands to the target from the average of the selected traces (new algorithm; the largest unknown) 🔧
- ⬜ "Add as EQ source" (reuses the existing Equalizer) and "Copy bands as text"
- ⬜ Import/export from the library

---

## Known issues

- Startup prints three "Detected recursive rearrange" layout warnings. They appear in the original build too, so they predate this work.
- Material DropDown and SpinBox are taller than the design's controls, so the inspector is longer than intended and scrolls on small screens.
- Sidebar and inspector together leave little room for plots below 1024 px window width.

## Decisions

- **⌘K / Ctrl+K** opens the command palette (as in the design); the Calculator moved to **⌘⇧K**.
- The redesign is incremental: the existing source model, plot engine and remote protocol are kept, and the screens are rebuilt on top.
- Stay on **Qt 5.15** for the refresh. Moving to Qt 6 means porting the Metal/OpenGL plot rendering, which is a separate project.
- Panels moved into the inspector one at a time. The old `*Properties.qml` files stay until the new panels have had some real use.
- "Add group" moves the selected source into the new group (existing app behavior). Testing must clear the selection first: an automated test once deleted a stored trace this way. It was recovered from the autosave.
