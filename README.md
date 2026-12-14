# Open Sound Meter: redesigned fork

Cross-platform measurement software for tuning sound systems: transfer function, RTA, impulse response, spectrogram and SPL, for macOS, Windows and Linux.

This is a fork of [psmokotnin/osm](https://github.com/psmokotnin/osm) by Pavel Smokotnin ([project page](https://opensoundmeter.com/)), based on upstream v1.5.2. The measurement engine is upstream's. This fork rebuilds the user interface, ports the app to Qt 6, and adds a few measurement features and fixes.

> **Status:** work in progress. There is no release yet. GitHub Actions builds every push, and you can download the packages from the run's artifacts (see [Builds](#builds)). The macOS build has been tried by hand. The Windows and Linux builds compile but have not been tried on real hardware yet. Progress is tracked in [roadmap.md](roadmap.md).

![Workspace: live measurement card, stored captures in folders, Magnitude / Phase / Impulse plots and the measurement inspector](screenshots/workspace.png)

<sub>The screenshots use synthetic demo data.</sub>

## What's new in this fork

### Workspace
- **Header:** project name with saved and autosaved times, a "Measuring · N live" status, a generator button showing its output channels, and view tabs (Transfer, Impulse, RTA, Spectrogram, SPL). The **+** tab saves the current plot layout as your own view; right-click a view to rename, update or delete it. The header wraps to two rows on narrow windows instead of cutting items off.
- **Plot cards:** rounded cards with a header strip. The title selects the plot type, and chips show the resolution and range and open the settings. Drag the gap between cards to resize them, and double-click it to share the height equally.
- **Readouts:** on Magnitude, Phase and Coherence, the cursor card shows frequency, magnitude, phase and coherence, using the same smoothing as the drawn curve. The Impulse header shows the peak time and the strongest reflection ("peak at 0,13 ms · reflection +4,3 ms, −10 dB").
- **Inspector:** a single right-hand inspector replaces the old bottom bar and properties panels. Every source, plot, the generator, remote, target curve and calculator open there, and their fields follow changes made elsewhere (mouse zoom, the palette, remote).
- **Status bar:** input device, sample rate, buffer size, dropout count, CPU load, source count and remote status.
- **Dark and light themes,** with Inter and JetBrains Mono bundled.

![Light theme with the stored-trace inspector](screenshots/light-theme.png)

### Sources sidebar
- Sections for live measurements, math and filters, groups, and stored traces, each with a count.
- **Measurement cards:** colour, name, show/hide, channel names from the device ("In 3", "Loop"), delay, M/R level meters, averaging mode and an average-coherence chip ("coh 94%").
- **Compact rows** for stored traces, math, filters, EQ, windowing, standard lines and remote items. Click the colour line to show or hide a source on the plots.
- **Groups work like folders.** Sort stored captures into groups such as "Subwoofer L" and "Front R":
  - The chevron expands a group in place, and groups can be nested.
  - Right-click a source to **Move to group**, start a **New group with this source**, or **Move out of group**.
  - A group's colour line hides or shows everything in it.
  - A group of stored captures is listed under Stored.

<img src="screenshots/source-groups.png" alt="Stored captures grouped into folders" width="270">

### Command palette
Press **⌘K / Ctrl+K** to search actions, sources, views, files and help:
- apply the estimated delay
- store snapshots
- reset averages
- start the generator
- jump to a source's delay
- switch plots or the theme
- and more

![Command palette searching for "delay"](screenshots/command-palette.png)

### New session wizard
**New session** (⌘⇧N / Ctrl+Shift+N) walks through:
1. **Interface:** choose the audio interface; the selected card shows how many inputs have signal.
2. **Inputs:** live meters for every input. Assign each one a role (reference or measurement mic), a mic name and a calibration file.
3. **Test signal:** choose the signal, level and output channels.
4. **Review:** check the measurements before they are created.

While the generator plays, the wizard finds the loopback input by cross-correlation and sets each mic's delay from it. Rigs can be saved as templates and reused.

![Setup wizard, step 2: assign inputs](screenshots/setup-wizard.png)

### Measurement features
- **Track delay:** follows the delay finder's estimate, applying it only when the correlation peak is clear and stable.
- **Calibrate** the level to 94, 104 or 114 dB SPL with one click.
- **Channels stay as set** when you switch the input device. A channel the device doesn't have is shown as missing instead of being renumbered.
- **Dropout counting** for CoreAudio, WASAPI and ALSA, and buffer size for ASIO.

### Qt 6
The app is ported from Qt 5.15 to **Qt 6** (developed on 6.12 LTS; 6.8 or newer is required). Plots still render with OpenGL. The Qt Quick Controls 1 code is gone; the menu bar is native on macOS.

### Fixes
- Settings defaults were never applied under Qt 6, so plot ranges came up as 0 … 0.
- Switching the input device rewrote the measurement's channels (In 23 came back as In 1).
- "Loop" was stored as a device-dependent channel number. It is now a fixed value, and older projects are converted on load.
- A crash or failed start could make the next start come up empty, because the autosave pointer was only updated in memory.
- A group saved as hidden drew its sources again after loading.
- Switching views with a plot's settings open destroyed the plot under the inspector.
- Remote: the UDP port is released when the client stops.
- Filters keep a valid order when their type changes.
- "New workspace" now also resets the project name.
- Smaller fixes: a binding loop in the Spectrogram source picker, list counts not updating on removal, and double-click on the plot divider, which never worked before.

## Keyboard shortcuts

On macOS, ⌘ stands in for Ctrl.

| Shortcut | Action |
|---|---|
| Ctrl+K | Command palette |
| Ctrl+Shift+N | New session wizard |
| Ctrl+1 / 2 / 3 | One, two or three plot panes |
| Ctrl+4 | Share the pane height equally |
| Ctrl+G | Generator on/off |
| Ctrl+X | Store all active measurements |
| Ctrl+R | Reset averages |
| Ctrl+T | Show or hide the target curve |
| Ctrl+Shift+K | Wavelength calculator |

## Builds

[GitHub Actions](.github/workflows/build.yml) builds every push with Qt 6.12:

| Platform | Package |
|---|---|
| Linux x86_64 | AppImage |
| Windows x64 | zip, with ASIO support |
| macOS Apple Silicon | dmg (arm64) |
| macOS Intel | dmg (x86_64) |

The macOS builds are signed ad hoc, not notarized. On first launch, right-click the app and choose **Open**.

## Building from source

You need Qt 6.8 or newer (6.12 LTS recommended) with Qt Quick, Quick Controls 2, Widgets and OpenGL, and a C++17 compiler.

```sh
# macOS with Homebrew: build out of tree and run
brew install qt
./dev.sh            # incremental build + run (also --clean, --no-run)

# any platform, by hand
mkdir build && cd build
qmake ../OpenSoundMeter.pro CONFIG+=release
make -j8            # jom or nmake on Windows
```

- **Windows ASIO:** to build with ASIO, unpack Steinberg's [ASIO SDK](https://www.steinberg.net/asiosdk) next to the source folder as `../asiosdk`. It's picked up automatically.
- **Linux:** needs the ALSA development package. To package an AppImage after the build, run `./linux-appimage.sh build` (it downloads linuxdeploy and its Qt plugin, and needs ImageMagick).
- **CI recipe:** [.github/workflows/build.yml](.github/workflows/build.yml) builds and packages every platform.

## Credits and licence

Open Sound Meter is written by Pavel Smokotnin and licensed under the [GNU GPL v3](LICENSE). This fork keeps that licence. The bundled Inter and JetBrains Mono fonts are under the SIL Open Font License (`fonts/*/OFL.txt`).

Upstream uses [PVS-Studio](https://pvs-studio.com/pvs-studio/?utm_source=website&utm_medium=github&utm_campaign=open_source), a static analyzer for C, C++, C# and Java code.
