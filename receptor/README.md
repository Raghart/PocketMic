# Receiver in Python (Windows)

It listens to the sender over UDP, answers its probe (`CSPKPING` → `CSPKPONG`) and plays the received PCM into VB-CABLE.

- Requires **Python 3.12 for Windows**.

## Dependencies

Dependencies are located in the [requirements](requirements.txt) file.

- `sounddevice`. 
- `pystray`. 
- `Pillow`.

Installation: `py -3.12 -m pip install -r receptor/requirements.txt`

## Project structure

The logic is split into modules:

```text
receptor/
├── receptor.py               # Single entry point: logging, receiver, tray and fatal errors
├── tray.py                   # pystray icon: open the log, open the log folder or stop the receiver
├── log_config.py             # Rotating log file at %LOCALAPPDATA%\CellphoneSpeaker\receptor.log
├── protocol.py               # Audio format and probe packets shared with the sender
├── requirements.txt          # Python 3.12 dependencies (sounddevice, pystray, Pillow)
├── build_exe.ps1             # Builds dist\CellphoneSpeakerReceptor.exe with PyInstaller
├── receptor.spec             # PyInstaller recipe: entry point, tray icon and bundled DLLs
├── AGENTS.md                 # Guide for agents/contributors working on the receiver
├── README.md                 # Receiver documentation (this file)
├── assets/                   # Circular logo used as the tray icon
├── audio/                    # VB-CABLE lookup, playback validation and continuous streaming
├── net/                      # UDP socket: probe response and PCM handoff to the player
└── tests/                    # Local tests that never touch real audio devices or pystray
```

## One version (source and `.exe`)

There is a single receiver: `receptor.py` is both what you run from source and the entry point packaged as `CellphoneSpeakerReceptor.exe`. It takes no arguments: it listens on `0.0.0.0:5005` and plays into VB-CABLE. While it runs, including when Windows launches it at startup, it shows a circular microphone icon in the Windows system tray. Double-click it to open the log; right-click it to open the log folder or stop the receiver. When run from source it logs to the console; the packaged `.exe` logs to `%LOCALAPPDATA%\CellphoneSpeaker\receptor.log`. If it cannot start (for example, VB-CABLE is missing), the `.exe` shows a native Windows dialog box with the error.

The `.exe` is not generated in the repository yet; packaging is prepared with
PyInstaller. On Windows:

```powershell
py -3.12 -m pip install pyinstaller
cd receptor
.\build_exe.ps1
```

The result is placed in `receptor/dist/CellphoneSpeakerReceptor.exe`. The spec includes `sounddevice` and its PortAudio DLL (`_sounddevice_data`), the `pystray._win32` backend and the circular tray icon, and produces a single file without a console window. The `build/` and `dist/` directories are ignored by git.

## Firewall (port 5005)

Windows Firewall blocks incoming connections to programs it does not recognize, and the receiver needs incoming UDP on port 5005. The first time you run it (`py -3.12` or the `.exe`), Windows may show the "Allow this app to communicate on private networks?" prompt: **allow it on private networks**. If it was dismissed or cancelled, or the network is marked as *Public*, the firewall silently drops the phone's packets. The symptom is that the sender does not find the receiver, or it looks connected but nothing is heard.

To fix it, go to **Windows Security → Firewall & network protection → Allow an app through firewall** and enable the receiver (`python.exe` or `CellphoneSpeakerReceptor.exe`) for private networks (and public, if you use a network marked that way).

## Log file

The receiver only logs what helps diagnose it:

- startup and shutdown;
- the chosen VB-CABLE output, sample rate and channels;
- the listening address;
- sender connected / disconnected;
- failures replying to a probe, audio warnings and fatal errors with traceback.

Per-packet counters and periodic byte summaries are intentionally not logged. The file rotates at 1 MB and keeps 3 backups. When run from source, messages go only to the console and no log file is created; the packaged `.exe` writes only to the file. Open the log or its folder from the system tray menu; when there is no log file (source runs), the tray shows a notification instead of failing.

## Tests

The tests are local and do not need Windows, VB-CABLE or audio devices: `sounddevice` is replaced by an in-memory double that stores what would have been played, and the tray tests replace `pystray` with an in-memory fake. They cover the main flow (`CSPKPING` probe, packet filtering and size, stereo conversion and output buffer), sender log events, the log path/writing setup and the tray menu actions (open log/folder, stop receiver, failure notifications).

```bash
cd receptor
python3 -m unittest discover -s tests -v
```

From Windows, with the receiver's Python:

```bash
py -3.12 -m unittest discover -s tests -v
```

WSL cannot open Windows audio devices, so the receiver must be run with the Windows Python (invoked from WSL through interop):

```bash
py.exe -3.12 receptor/receptor.py
```

The script always looks for the **VB-CABLE** output (`CABLE Input` or `Output (VB-Audio Point)`) and checks that it can play into it before sending anything. If it cannot find the device or fails to open it, it exits with an error; it does not use the physical Windows output as a fallback.