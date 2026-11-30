# Plasma Dynamic Island

A Dynamic Island for the **KDE Plasma 6** panel. One small widget sits in your bar and shows whatever is happening right now — a download, a song, a local AI model, your system load. Hover it for music controls, battery and display controls, a calendar, and a file shelf.

> Works on Wayland, built and tested on Arch / Manjaro with Plasma 6.


<img width="284" height="80" alt="image" src="https://github.com/user-attachments/assets/5e370a0f-db6c-4c1d-bd86-57cfbc6eb04b" />

<img width="645" height="85" alt="image" src="https://github.com/user-attachments/assets/f2643de7-3e7a-440e-8e78-95d111641664" />

<img width="407" height="85" alt="image" src="https://github.com/user-attachments/assets/becc30f1-4749-4399-a52d-4dfa72e30ba4" />

<img width="422" height="101" alt="image" src="https://github.com/user-attachments/assets/f18d8d3c-8fc2-48d2-b21a-d04453ae608c" />

<img width="447" height="432" alt="image" src="https://github.com/user-attachments/assets/c8366da9-6a4e-4c1e-8d81-0069441a804f" />

---

## The idea

The widget is a compact label in your panel that changes with what you're doing:


| You're...                        | It shows                              |
| -------------------------------- | ------------------------------------- |
| Installing or removing a package | Package name + a progress bar         |
| Playing music or video           | Track, source, and output device      |
| Running a local model            | Model name and live generation speed  |
| Doing nothing special            | A greeting; hover for CPU / RAM / network / disk |


Hover to open one function at a time. Use **‹ / ›**, or scroll over the compact island or the popup's navigation bar, to cycle through the functions. Scrolling within a file list or calendar keeps its normal behavior. The island remembers your selected function until the widget reloads.

| Function | Features |
| --- | --- |
| **System** | CPU load/model, RAM and swap usage, network transfer rates, disk capacity and read/write rates, plus optional GPU readings (disabled by default in Settings to save battery) |
| **Media** | Album art, playback controls and seeking |
| **Battery** | Battery level and charging status |
| **Volume** | Separate speaker and microphone levels and mute controls |
| **Brightness** | Brightness controls for supported displays |
| **Calendar** | Month navigation, Today, date selection and events from enabled Plasma calendar sources |
| **Files** | A shelf of up to 20 local file references, with open, remove, clear and drag-out actions |
| **Local LLM** | Active local model and generation statistics |
| **Packages** | Current package operation and command |

Speaker volume, microphone level/mute, brightness and power connection changes briefly appear in the compact island, then the regular activity returns. Disable these messages in widget settings if desired. Unavailable hardware controls are disabled or show an availability message. The Volume function follows the default output and input devices; microphone controls adjust input gain and mute.

The System function shows RAM as used/total, network download/upload in bytes per second, and disk space for `/` and the home filesystem when separate. Disk read/write rates count whole physical devices. Network readings show traffic on selected active interfaces; they do not test Internet reachability. Rate readings need two samples and show a collecting state initially. Unavailable counters show an availability message.

---

## Get it running

**1. Install**

```bash
git clone https://github.com/Arvin385/plasma-dynamic-island.git
cd plasma-dynamic-island
make install
```

**2. Add it to your panel**

- Right-click the panel → **Add Widgets**
- Search **Dynamic Island**
- Drag it onto the panel

That's it. If it doesn't show up in the list immediately, run `make plasma` or log out and back in.

> **Before you start**, you need Plasma 6 with `kpackagetool6` and `python3` — both come with a standard Plasma / Manjaro install. See [Requirements](#requirements) for the optional extras.

---

## Using it

Hover to expand. Use **Pin** to keep the popup open while moving to another window; **×** closes it. The navigation bar shows the selected function and its position in the cycle. Navigation pauses while dragging files or adjusting a slider. Tall content scrolls to fit the screen. **Open btop** in System launches the terminal monitor. The function cards provide these shortcuts:


| Card          | Click opens                             |
| ------------- | --------------------------------------- |
| **System: Open btop** | A terminal running `btop` (or `htop` / `top` if unavailable) |
| **Media title** | The media app; playback buttons control it directly |
| **Local LLM** | The active runner — LM Studio or Ollama |
| **Packages**  | The terminal running the install        |


**Pick what the panel shows.** By default the label follows a priority — Packages → Media → LLM → System — so the most active thing wins. Click a card's green dot, or the media pin button, to prioritize it. Media pinning lasts while playback is active; playback controls remain usable while paused. Seeking and skip buttons are enabled only when the player supports them.

**Calendar events.** Choose sources in **Configure → General → Calendar sources**. The calendar uses Plasma's native event plugins; personal events require a configured calendar in Merkuro Calendar or KOrganizer and the corresponding Plasma PIM event plugin. **Open calendar** launches Merkuro Calendar or KOrganizer when installed. The month view works without personal events.

**File shelf.** Drag local files onto the compact island to open the Files function, or drop them directly into the shelf. Click a file to open it, or drag it into another app to offer a copy. The shelf remembers references across restarts; removing an entry or clearing the shelf leaves the original file in place. Remote URLs are unsupported, and moved or deleted files need to be added again.

---

## Requirements

**Required** — you almost certainly already have these on Plasma:


| Component                      | Package (Arch / Manjaro)              |
| ------------------------------ | ------------------------------------- |
| KDE Plasma 6 + `kpackagetool6` | `plasma-desktop` / `plasma-workspace` |
| Python 3                       | `python`                              |


**Optional** — each one just unlocks more detail; skip any you don't want:


| Component                                                         | Enables                            |
| ----------------------------------------------------------------- | ---------------------------------- |
| `playerctl`                                                       | Media title / artist / source      |
| `gputop`                                                          | Intel / Xe GPU utilization         |
| `nvidia-smi`                                                      | NVIDIA GPU utilization             |
| `kdotool`                                                         | Stronger click-to-focus on Wayland |
| Plasma audio volume module (`org.kde.plasma.private.volume`)       | Live speaker and microphone level/mute controls |
| PowerDevil battery and brightness QML modules                     | Battery status and supported display brightness controls |
| Plasma calendar event plugins + a configured PIM calendar         | Calendar agenda events |
| Merkuro Calendar / KOrganizer                                     | Opening the full calendar application |
| [LM Studio](https://lmstudio.ai/) / [Ollama](https://ollama.com/) | The Local LLM card                 |


Run `make check` anytime to confirm the required pieces are present.

---

## How it works

Two parts: the widget draws the UI, and a small background script feeds it data (~3 updates/sec) through cache files.

```
com.arvin.dynamicisland          the panel widget + hover cards
        ▲ reads
~/.cache/dynamic-island-{sys,media,install,llm}.json
        ▲ writes
di-v13-collector.sh              runs in the background, also on login
```


| Path                          | Role                                        |
| ----------------------------- | ------------------------------------------- |
| `dynamic-island/`             | The Plasma plasmoid (QML + metadata)        |
| `scripts/di-v13-collector.sh` | Polls system, media, package, and LLM state |
| `scripts/di-system-metrics.py` | Reads Linux system counters and maintains samples for CPU/network/disk rates |
| `scripts/di-activate-pid.sh`  | Focuses a window by PID (KWin / `kdotool`)  |


`make install` handles all of this — registering the widget, starting the collector, adding a login autostart entry, and reloading Plasma.

---

## Commands


| Command          | What it does                                                            |
| ---------------- | ----------------------------------------------------------------------- |
| `make install`   | Install / upgrade, start the collector, enable autostart, reload Plasma |
| `make uninstall` | Remove the widget, scripts, and autostart entry                         |
| `make plasma`    | Reload `plasmashell`                                                    |
| `make check`     | Verify required tools are installed                                     |
| `make test`      | Run system metric tests, file URL checks and offscreen QML interaction tests |


---

## Development checks

`make test` needs Node.js, a Python virtual environment, Qt 6's `qmltestrunner`, and the KDE QML modules used by the widget. The Python collector uses only the standard library. Create the development environment with `uv`:

```bash
uv venv --python python3
uv pip install -r requirements.txt
make test
```

Node.js and `uv` are development tools; widget installation uses the existing `python3`. Set `QML_TEST_RUNNER` if the Qt test executable is outside the standard locations:

```bash
QML_TEST_RUNNER=/path/to/qmltestrunner make test
```

The tests cover system counter parsing and rate calculations with fixture data, the System display, playback with a mock MPRIS player, seeking, calendar navigation, calendar settings, single-function pages, navigation buttons and wheel input, mock speaker/microphone controls, and file shelf actions. UI tests run offscreen and do not establish cross-application drag-and-drop, real player behavior or live calendar account synchronization. Check those interactions in a Plasma session after installation.

---

## Troubleshooting


| Symptom                     | Check                                                                                    |
| --------------------------- | ---------------------------------------------------------------------------------------- |
| Not in the Add Widgets list | `kpackagetool6 -t Plasma/Applet -l | grep dynamicisland`, then `make plasma` or re-login |
| Cards show no data          | `tail /tmp/di-v13-collector.log`, inspect `~/.cache/dynamic-island-*.json`               |
| No GPU reading              | Enable **GPU monitoring** in widget settings, then install `gputop` (Intel / Xe) or confirm `nvidia-smi` works |
| No tokens/sec               | Only shown while generating, with LM Studio's local server running                       |
| Collector seems dead        | Check the PID in `~/.local/share/plasma-dynamic-island/collector.pid`                    |


---

## License

MIT © Arvin Adeli. See [LICENSE](LICENSE).
