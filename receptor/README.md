# Receiver in Python (Windows)

The [`receptor/`](receptor/) folder contains the receiver. It listens to the sender over UDP, answers its probe (`CSPKPING` → `CSPKPONG`) and plays the received PCM into VB-CABLE. It also keeps the SAPI text-to-speech synthesis for testing.

- Requires **Python 3.12 for Windows**.
- The only dependency is `sounddevice` (see [`receptor/requirements.txt`](receptor/requirements.txt)).
- Installation: `py -3.12 -m pip install -r receptor/requirements.txt`.

The logic is split into modules:

- `receptor.py`: main development flow and command-line arguments.
- `production.py`: lightweight, silent entry point for the official `.exe`.
- `protocol.py`: audio format and probe packets shared with the sender.
- `audio/vb_cable.py`: lookup, selection and validation of the VB-CABLE output.
- `audio/playback.py`: one-shot playback (synthesis) and continuous streaming (UDP).
- `audio/tts.py`: SAPI text-to-speech synthesis.
- `net/udp_receiver.py`: UDP socket, probe response and passing the PCM to the player.

## Production version (`.exe`)

`production.py` is the version intended to be distributed as an executable. It takes no arguments and writes nothing to the console: it listens on port `5005`, plays into VB-CABLE and, if it cannot start, shows a native Windows dialog box with the error. `receptor.py` remains the development version, with its messages and options, so you can keep testing with the sender.

You can also try it without packaging it (it prints nothing to the console):

```bash
py.exe -3.12 receptor/production.py
```

The `.exe` is not generated in the repository yet; packaging is prepared with
PyInstaller. On Windows:

```powershell
py -3.12 -m pip install pyinstaller
cd receptor
.\build_exe.ps1
```

The result is placed in `receptor/dist/CellphoneSpeakerReceptor.exe`. The spec includes `sounddevice` and its PortAudio DLL (`_sounddevice_data`), and produces a single file without a console window. The `build/` and `dist/` directories are ignored by git.

## Tests

The tests are local and do not need Windows, VB-CABLE or audio devices: `sounddevice` is replaced by an in-memory double that stores what would have been played. They cover the main flow (`CSPKPING` probe, packet filtering and size, stereo conversion and output buffer), not the CLI or the development options.

```bash
cd receptor
python3 -m unittest discover -s tests -v
```

From Windows, with the receiver's Python:

```bash
py.exe -3.12 -m unittest discover -s tests -v
```

WSL cannot open Windows audio devices, so the receiver must be run with the Windows Python (invoked from WSL through interop):

```bash
py.exe -3.12 receptor/receptor.py
```

Useful options:

- `-t`, `--text "word"`: synthesizes and plays a single phrase and exits.
- `--listen`: forces listening mode (it is the default).
- `-p`, `--port`: UDP port to listen on (default: `5005`).
- `--host`: local interface to listen on (default: all).
- `-l`, `--list-devices`: lists the available output devices.

Console logging during development: when audio arrives, the receiver shows `Emisor conectado`, then `Audio recibido: primer paquete de ... desde IP:puerto` and, every 2 seconds, a `Recibiendo audio: N paquetes (...)` summary to confirm the stream is still alive. When the sender disconnects or you close with `Ctrl+C`, it prints `Recepción terminada` with the total packet and byte counts. This lets you check at a glance that a sender (for example, the test sender) arrived without being lost along the way.

If the probe fails, the script says so; if it works, the receiver shows its usual messages and the tone is played into VB-CABLE.

The script always looks for the **VB-CABLE** output (`CABLE Input` or `Output (VB-Audio Point)`) and checks that it can play into it before sending anything. If it cannot find the device or fails to open it, it exits with an error; it does not use the physical Windows output as a fallback.

```bash
py.exe -3.12 receptor/receptor.py --list-devices
py.exe -3.12 receptor/receptor.py --text "hello world"
```

## Requirements

- Flutter SDK to develop and build the sender.
- Android device to run the sender.
- Python 3.12 on Windows to run the receiver.
- Phone and PC on the same WiFi network.
- VB-CABLE installed with `CABLE Input` enabled as a playback device.
