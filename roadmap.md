# GUI refresh roadmap

Status of the Open Sound Meter UI redesign. The target design is the "OSM UI Redesign" canvas, which has five boards: Workspace, Setup flow, Command palette, Trace library & compare, and SPL monitor.

**Legend:** ✅ done · 🚧 in progress · ⬜ not started · 🔧 needs backend (C++) work

All work is on `master` (the fork keeps a single branch). To build and run locally, use `./dev.sh` (see the script header for options).

## Overview

| Phase | Board | Status | Estimate |
|---|---|---|---|
| 1 | Workspace | 🚧 | 2–3 weeks |
| 2 | Command palette | ✅ (first version) | 3–5 days |
| 3 | Inspector migration (remaining panels) | ✅ (remote item untested) | 1–2 weeks |
| 4 | Setup flow | ✅ (first version; loopback detection not yet tried on a real rig) | 2–4 weeks |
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
- ✅ Bundled fonts: Inter (Regular, Italic, Medium, SemiBold, Bold) for the UI and JetBrains Mono (Regular, Bold) for numbers, from the official releases (Inter 4.1, JetBrains Mono 2.304), SIL OFL licences in `fonts/*/OFL.txt`. Loaded in `main.cpp`; Inter is the application font (plain Text items, the C++ plot labels) and, via `qml/qtquickcontrols2.conf`, the Material font, because Material otherwise picks Roboto whenever it is installed. The bundled Roboto is removed.
- ✅ Compact themed DropDown and SpinBox (32 px, Theme tokens). Restyled at the base (`elements/DropDown.qml`, `elements/SelectableSpinBox.qml`), so every inspector, the wizard and the plot-type selectors use them. The popup uses compact rows (`elements/DropDownItem.qml`) and is at least as wide as its longest entry; spin box steppers are stacked on the right (`indicators: false` hides them).
- ✅ Themed CheckBox, Slider and TextField (`workspace/PanelCheckBox.qml`, `PanelSlider.qml`, `PanelTextField.qml`), named like `PanelButton`. Check boxes are 16 px, filled with the text colour when checked (a dash when partial); the slider fills its track in `accentColor` (amber for the generator level, as in the design); text fields match the spin boxes. Used by every inspector, the setup wizard, `NameField` and About. The Stored notes box already had a themed frame; the command palette search field is bare by design.

### Header
- ✅ Project name, plus opened/saved time
- ✅ "Measuring · N live" status
- ✅ Generator button: click toggles; `⋯` opens settings. Works with a remote-controlled generator.
- ✅ View tabs: Transfer, Impulse, RTA, Spectrogram, SPL (presets for the plot panes)
- ✅ Pane count switch (1/2/3)
- ✅ "Search or run… ⌘K" opens the command palette
- ✅ About opens from the logo; ☰ opens the side menu when the menu bar is hidden
- ✅ Generator button shows the output channels ("→ Out 1–2"), using the new `Generator.channelList` property
- ✅ Real autosave time in the subtitle: "autosaved 11:25" for an untitled workspace, "saved 11:20 · autosaved 11:25" for a project file (with the date when it is from an earlier day). `AutoSaver.lastSaved` is set on every successful autosave (every 30 s) and, on start, from the restored autosave file's date; before the first autosave it reads "autosave on". If the subtitle is still cut off, it shows in full in a tooltip. New workspace from the menu bar or side menu now also resets the project name and status (it used to keep the old name).
- ✅ Two-row header when one row doesn't fit: the view tabs and plot count move to a second row (44 px) instead of being cut off or hidden. The header measures its items' natural widths (`oneRowWidth`), so a long project name or a running generator count too. Tightened so one row fits at 1280 px (needs about 1250): 8 px item spacing, narrower view tabs, and the search field shrinks from 210 to 150 px ("Search…", full label in the tooltip) before the second row appears.
- ✅ "+" tab: saves the current pane layout as a user view, after asking for a name ("View N" by default; an existing name replaces that view). User views are tabs after the presets, behind a divider, and are kept in the app settings (`views/user`, JSON). Right-click a user view to rename it, update it to the current layout, or delete it. The command palette lists them too, with "Save layout as view…" and "Delete <name> view".
- ✅ "New session" button (opens the setup wizard, ⌘⇧N)
- ⬜ "Library" button (depends on phase 6)

### Sources sidebar
- ✅ Measurement cards: colour, name, eye toggle, channels, delay, M/R levels, mode/averaging chip
- ✅ Selected card draws a border in its own colour
- ✅ Clone/delete appear on hover
- ✅ "Live measurements" header with "+" (new measurement); dashed "+ Add source · group · math" button opens the menu for every source type
- ✅ Generator, plot count and About/Remote moved out of the sidebar. Their shortcuts (Ctrl+G, Ctrl+1–4) still work.
- ✅ Coherence chip ("coh 94%") next to the mode chip: `Measurement::coherenceAverage`, averaged over 20 Hz – 20 kHz with each bin weighted by its width on a log axis, so every octave counts the same, as on the plots. Green from 80 %, amber from 50 %, grey below (low coherence usually means no test signal, so it isn't shown as an error). Hidden while the reference is silent (all bins NaN), for hidden or failed measurements, and for remote items.
- ✅ Channel names from the device ("In 3", or the driver's own name), "Loop" for the loopback channel, on the cards and in the inspector (`workspace/Channels.js`). A channel the current device doesn't have shows in amber on the card.
- ✅ Compact rows for stored traces, math, filters, EQ, windowing, standard lines, groups and remote items (`workspace/SourceRow.qml`): colour line (click to show/hide), name, a short detail (corner frequency, band count, phon, host…), clone/delete on hover, › to open groups and equalizers
- ✅ Sections: Live measurements · Math & filters · Groups · Stored, with counts. The sections are a view (`SourceModel.sectioned`): the list's own order, used for plotting and saving, is unchanged. Drag-to-reorder works within a section; dropping on a group row still moves a source into the group.
- ✅ Group drill-down header: back button, colour, name, source count; click for settings, drop a source on it to move it out. Empty groups and equalizers show a hint.
- ✅ Groups as folders (e.g. "Subwoofer L", "Front R" for stored captures):
  - ✅ The chevron on a group row expands it in place: its sources show indented below it, along a line in the group's colour; groups nest. The expanded state is saved with the project. › and double click still open the group on its own page.
  - ✅ Right-click a source: Move to group ▸ (every group, nested ones indented), New group with this source (opens its settings to name it), Move out of group (one level up). Dropping a source on a group row uses the same move, from any level. Not offered for an equalizer's bands.
  - ✅ A group holding only stored captures is listed under Stored; with live measurements or math in it, under Groups.
  - ✅ The group's colour line hides or shows all its sources on the plots; a hidden group is dimmed. Fix: a group saved hidden drew its sources again after loading.
  - ✅ Fixes found on the way: a list's count didn't update when a source was removed; `Source::destroy()` cut QML's `destroyed()` watch (Qt 6 warning).
  - ✅ Tried by hand on macOS.
- ⬜ "Open library" link next to "Stored" (depends on phase 6)
- ✅ Target curve row (`TargetTrace.qml`) in the source-row style under a "Target" heading, below the source list: the colour line shows or hides the curve, the detail is the preset, a click opens its settings and the row is highlighted while they are open. Replaces the Material colour checkbox (`MulticolorCheckBox.qml`, removed).

### Plot area
- ✅ Plots inset on the page background
- ✅ Plot header strip (`workspace/PlotHeader.qml`): the title is the plot-type selector (replaces the corner dropdown); a short description (e.g. "coherence-weighted", "dBFS", the selected source for Impulse/Step); chips for resolution ("1/12 oct"), y range ("+18 … −18 dB", "±180°") and the target curve on Magnitude/Spectrum. Chips open the plot or target settings in the inspector.
- ✅ Impulse header: "peak at 2,00 ms · reflection +4,3 ms, −16 dB" for the selected source (`ImpulsePlot::analysis()`): the largest absolute sample after removing DC, and the strongest local maximum from 1 ms after it, in dB relative to the peak. Reflections below −40 dB are reported as "no clear reflection"; a hidden source shows nothing. Refreshed twice a second and on selection change.
- ✅ Cursor readout card on Magnitude, Phase and Coherence (`workspace/CursorReadout.qml`): frequency, then magnitude, phase and coherence of the selected source (or the first visible one) at the cursor. `FrequencyBasedPlot::readout()` evaluates the same band splines the renderers draw, so the numbers match the curve. The other plots keep the x/y label.
- ✅ Rounded plot cards (radius 10, 1 px border, raised background) with 12 px gaps, as in the design. The gap is the resize handle: drag it to resize, a pill shows on hover, double click shares the height equally (gaps accounted for; this never worked before, because SplitView's own handle MouseArea covered the delegate's). Header and plot sit 4–6 px inside the card so the square plot never covers the corners.

### Inspector
- ✅ Right-hand inspector column; it stays visible on windows ≥ 1280 px wide and otherwise appears when something is selected
- ✅ Measurement inspector: input (device, channels, input filter, calibration), analysis (resolution, averaging, window, reset), delay (value, apply estimate, estimate/Δ, polarity), level (gain, calibrate to 94 / 104 / 114 dB, reference offset), store snapshot
- ✅ All panels open in the inspector (phase 3)
- ✅ "Track delay" toggle next to "Apply estimate" (local measurements, saved with the measurement). `Measurement` applies the delay-finder estimate only when the correlation peak stands at least 20 dB above its RMS (`Deconvolution::peakRatio()`), two estimates in a row agree within ±1 sample and the change is 2 samples or more; after a change it skips two estimates (≈ 4 s), which still hold audio from before the shift. Without a clear signal the delay stays where it is.
- ✅ Inspector fields follow values changed from outside (palette, remote, mouse zoom, other panels). Controls bind to the data and write it only on a user action (`onValueModified`, `onActivated`, `onToggled`). `FloatSpinBox` gained a `valueModified` signal and no longer assigns its own `value`, so the binding survives edits. Plot axis limits now notify QML (`xLimitsChanged`/`yLimitsChanged`), so the y range follows mode changes (dB/linear, phons) without refresh hacks. Union source rows, target curve points and the device lists re-read their values when the data or device list changes.

### Status bar
- ✅ Input device and sample rate of the selected (or first) measurement; device errors in red
- ✅ Source count, remote on/off (click for settings), version
- ✅ Buffer size, CPU load, dropout count. `audio::Stream` now carries `bufferFrames` and a dropout counter that the plugins fill: CoreAudio (input: a jump in the buffers' sample time), WASAPI (input: `AUDCLNT_BUFFERFLAGS_DATA_DISCONTINUITY`, ignoring the first packet) and ALSA (`EPIPE` xruns). ASIO reports the buffer size only, so the dropout count is hidden there. `Measurement` adds the times its input buffer overflowed because the analysis fell behind; the count restarts when the input reopens. CPU is the process's CPU time over the last second as a share of all cores (`CpuLoad`, `getrusage` / `GetProcessTimes`), amber from 80 %. The WASAPI, ALSA and ASIO changes are compiled only on their platforms and not yet built.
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

Every settings panel is a vertical inspector panel. Callers open them with `applicationWindow.properiesbar.open(object, "qrc:/workspace/<Type>Inspector.qml")` (`PanelOpener.qml`); the old bottom bar and the `*Properties.qml` panels are gone. All 26 panels were opened in the running app after the cleanup, with no QML errors.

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
- ✅ Removed the 26 old `*Properties.qml` panels, `Calculator.qml`, `ChartProperties.qml`, the old sidebar `Generator.qml` and the bottom bar. `PropetiesBar.qml` became `PanelOpener.qml`, a non-visual object that opens panels in the inspector.
- ✅ RTA, Spectrogram, Group delay and Phase delay use `PlotAxesSection` (new `yScale` for the delay plots). This also fixed RTA's y unit in phons mode ("ph") and made the Spectrogram fields follow mouse zoom.
- ✅ `TitledCombo` and `Select` no longer use the undefined name `none`.
- ✅ Fixed: switching the view (header tabs) with a plot's settings open destroyed the plot under the inspector and logged errors. `Charts.applyLayout()`/`showType()` now go through `Chart.changeType()`, which moves the inspector to the new plot.
- ✅ Fixed: binding loop in the Spectrogram source picker.
- ⬜ Equalizer: the band list is still edited only on the Magnitude plot. Consider a band table in the inspector.

## Phase 4: New session / setup flow

Opened from the header's "New session" button, the palette or ⌘⇧N / Ctrl+Shift+N (`qml/workspace/SetupWizard.qml`). Nothing is created until "Start measuring", and new measurements are added to the current project.

**Backend**
- ✅ `InputProbe` (`src/inputprobe.*`, QML type `Audio.InputProbe`): opens every channel of one input device without a measurement; RMS and held peak per channel at 10 Hz
- ✅ Loopback detection: while the generator plays, each input is cross-correlated with the generator output once a second (`src/math/crosscorrelation.*`, about 0.5 s window). A channel with correlation ≥ 0.8 is reported as the loopback, and the lags give each mic's delay relative to it.
- ✅ `Generator.channelList`: output channels as a list that QML can read and write

**Wizard**
- ✅ Four steps with a progress list (interface → inputs → test signal → review); steps can be revisited in any order
- ✅ Step 1: input device cards ("Signal on N inputs" for the selected one), sample rate, generator output device
- ✅ Step 2: live meter per input, role (unused / reference / measurement mic), mic name and calibration file per mic, "use every input with signal as a mic"
- ✅ Step 2: loopback banner ("In 1 carries the generator signal … Use as reference"); a "Play pink noise" shortcut when nothing is playing; falls back to the generator (Loop) as reference when there's no reference input
- ✅ Step 3: signal type cards, level slider, output channel chips, play/stop with a 2 s fade-in; Esc mutes (and closes the wizard when nothing plays)
- ✅ Step 4: one row per mic with name, channels and the delay found by correlation; analysis preset (LTW · FIFO 4, 64K · FIFO 4, 16K · no averaging, keep defaults)
- ✅ Delays: set from the correlation when there's a reference input; otherwise the delay finder's estimate is applied 3 s after start (can be switched off)
- ✅ Rig templates: save from step 4 and apply from the side panel. A template holds the device, roles, mic names, calibration files, test signal, level, outputs, preset and the current views. Stored in the app settings (`rigTemplates`).

**Not done / to check**
- ⬜ Try loopback detection and automatic delays on a real interface with a loopback. The correlation is unit-tested with synthetic signals (exact lags; about 1.0 for a loopback, 0.4 for a noisy mic, about 0 for unrelated noise), but in the app it was only run on built-in mics, without playing the generator.
- ⬜ Buffer size and sample rate are shown, not set: the audio layer has no API for them 🔧
- ⬜ Signal indicator on every device card (currently only the selected device is probed)
- ⬜ Option to replace the current sources instead of adding to them
- ⬜ Delete and rename templates
- ⬜ Coherence per mic in step 4 (currently the correlation with the generator is shown)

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

## Build & release

GitHub Actions builds every push (`.github/workflows/build.yml`): a Linux AppImage, a Windows x64 zip with ASIO, and macOS dmgs for arm64 and x86_64. A pushed `v*` tag also publishes them as a GitHub Release. The old Travis config is removed.

- 🚧 Verify the GitHub build: get all four jobs green, then install and start each package on a real machine (Linux, Windows with an ASIO interface, Apple Silicon and Intel Mac). Check the version string (taken from upstream's tags), microphone access on macOS, and remote UDP from the ad-hoc signed Mac builds (Local Network privacy blocked it before). Signing and notarizing the Mac builds needs a Developer ID stored as secrets.
- 🚧 Migrate to Qt 6 (merged into `master` on 2026-12-14). Target: Qt 6.12 LTS, supported until 2031-09; the `.pro` accepts 6.8 or newer. Qt 5 support is dropped. `dev.sh` uses Homebrew's `qt` and starts the build folder over when the Qt version changes.
  - ✅ C++: builds on macOS with Qt 6.12.1. Changes:
    - `widgets` module, `QtOpenGL` headers.
    - `Q_MOC_INCLUDE` for forward-declared property types.
    - `QOpenGLVersionFunctionsFactory`.
    - `setGraphicsApi(OpenGL)`.
    - `AppLocalDataLocation` (same folder as Qt 5's `DataLocation`).
    - `QUuid`, `qsizetype` and `QString` fixes.
    - Fix: `Settings::value()` compared against `QVariant::Invalid`, which is the number 0 in Qt 6. Defaults were never applied, so plot ranges came up as 0 … 0.
  - ✅ Plot rendering stays OpenGL: the `QQuickFramebufferObject` renderers run as they are, with the scene graph forced to OpenGL. `render()` now sets the GL state it needs, because Qt 6 hands over the scene graph's state as it is.
  - ✅ QML:
    - Controls 1 removed: the menu bar is a Controls 2 `MenuBar` with `Action`s, native on macOS; the plot panes use the Controls 2 `SplitView`.
    - Qt 6 `QtQuick.Dialogs`: `fileMode`, `selectedFile`, `currentFolder`, `selectedColor`.
    - The cursor label's `DropShadow` became a text outline, so there's no Qt5Compat dependency.
    - Text fields use the Basic `TextField`/`TextArea`, because Material's floating placeholder would show above filled fields.
    - `FloatSpinBox` no longer shadows `implicitWidth`.
  - ✅ Checked on macOS: every source and plot inspector, generator, remote, target, calculator, the command palette, the setup wizard, About, Shortcuts and the confirm dialog open without QML warnings. Screenshots match the Qt 5 build, and RTA curves draw as in Qt 5.
  - ✅ Tried by hand on macOS (the arm64 dmg from Qt's official binaries): dragging the gap between plots, the colour dialog, the native menu's shortcuts. Double-clicking the gap needed a fix: SplitView takes the press on its handle for dragging, so a `TapHandler` there never saw a double click; it is now detected from `SplitHandle.pressed`.
  - ⬜ Not tried by hand yet: the file dialogs (open, save, import, export).
  - ✅ Windows (WASAPI, ASIO) and Linux (ALSA) build in CI with Qt 6.12. ASIO SDK 2.3.5 needed `ASIOInt32` instead of `long`, and its `asiolist.cpp` is compiled without `UNICODE` (`src/audio/plugins/asiolist_ansi.cpp`). Not yet run on Windows or Linux.
  - ✅ CI: `build.yml` builds with Qt 6.12.1. Windows installs Qt straight from Qt's package index, because aqtinstall can't read the new per-compiler layout of 6.12's Windows repository. Linux packages with `linuxdeploy` and its Qt plugin. The Mac packages use Qt's official binaries rather than Homebrew, because Homebrew's Qt is built for the current macOS (27) and the app would only run there. The Mac jobs built and ran locally with the same steps; on GitHub they still wait for runners.
  - ✅ Metal plot backend (`GRAPH_BACKEND=METAL`, off by default) removed: it was never ported to Qt 6, and the OpenGL renderers are the only backend. The `.pro` no longer has a backend switch.
  - ⬜ Later, optional: port the renderers to RHI. Needed once Apple removes OpenGL, or to use Metal on Mac by default.
  - ✅ The remote code uses `QMetaType` ids instead of the deprecated `QVariant::type()` (`src/remote/metatypes.h` folds every user type into `QMetaType::User`, as Qt 5's `UserType` did, so the protocol is unchanged). Not tried with a remote client yet.
- ✅ Linux AppImage packaging reworked: `linux-appimage.sh <build dir>` packages with `linuxdeploy` and `linuxdeploy-plugin-qt`, stops on any error, and downloads the tools once per build folder. CI runs the same script. The old qmake post-link step and `linuxdeployosm.sh` (linuxdeployqt release 6 from 2019, which always exited 0) are gone.
  - ⬜ Pin the tool versions (they are linuxdeploy's "continuous" builds).
  - ⬜ Build on the oldest supported Ubuntu runner, so the AppImage runs on older distributions.

---

## Known issues

- Fixed during phase 4: `AutoSaver` wrote the autosave pointer back only in memory after loading it, so a crash or failed start later in the session made the next start come up empty. The data itself was never lost. It now flushes right after a successful load.

- Startup prints three "Detected recursive rearrange" layout warnings. They appear in the original build too, so they predate this work.
- Opening the measurement inspector prints "Binding loop detected for property contentHeight" (`MeasurementInspector.qml`). It appears in the build before the compact controls too.
- Fixed: switching the input device rewrote the measurement's channels (reference In 23 came back as In 1 after switching to a one-channel mic and back). Two causes: `Measurement::checkChannels()` clamped channels to the device's count, and the inspector wrote back the index reset caused by replacing the channel list. Channels are now only written by a user choice; a channel the device doesn't have stays stored, shows as "In 23 (not on this device)" and reads the loop signal until the device is switched back.
- Fixed: "Loop" was stored as the index right after the device's last channel, so its meaning depended on the device (Loop on a one-channel mic became In 2 on a two-channel interface). It is now a fixed value, `Meta::Measurement::LOOP_CHANNEL` (65535, mirrored as `Channels.LOOP`). Projects and settings from older versions are converted on load when their device is present; without the device the old index is kept, still reads the loop and shows as a missing input. Older remote clients show the new value as "In 65536"; the audio is the same.

## Decisions

- Inspector controls bind to the data (`value: data.x`) and write it only from user-action signals: `onValueModified` (spin boxes), `onActivated` (dropdowns, segmented), `onToggled` (checkboxes, buttons). Never write data in `onValueChanged`/`onCurrentIndexChanged`/`onCheckedChanged`, and never assign a control's bound property in JS: both break the sync with outside changes. Use the control's own methods (`increase()`, `incrementCurrentIndex()`), `Qt.binding`, or a revision counter in the binding instead.
- The minimum window width is **1024 px**. A size saved by an older version is clamped on start. Below 1280 px, where the inspector shares the row with the plots, the sidebar narrows to 230 px.
- **⌘K / Ctrl+K** opens the command palette (as in the design); the Calculator moved to **⌘⇧K**.
- The redesign is incremental: the existing source model, plot engine and remote protocol are kept, and the screens are rebuilt on top.
- Panels moved into the inspector one at a time; the old `*Properties.qml` files were removed once all of them had an inspector version.
- The setup wizard adds measurements to the current project; it never removes sources.
- Stored rows don't show the "stored at" time from the design: automatic snapshot names already end in "@ HH:mm", and the time keeps them unique.
- Sidebar sections are fixed by source type. A source can't be dragged into another section.
- "Add group" moves the selected source into the new group (existing app behavior). Testing must clear the selection first: an automated test once deleted a stored trace this way. It was recovered from the autosave.
