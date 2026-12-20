# Cellphone Speaker

Use an Android phone as a wireless microphone over the local WiFi network. The phone captures the audio and sends it to the PC, which plays it back.

![PocketMic Animation Dummy](mobile_emisor/assets/logo/pocketMicLogo.png)

## How does it work?

1. Tap search: the app broadcasts a UDP ping on port 5005 and the receiver replies with its IP.
2. The app captures the microphone and sends the audio packets to that IP.
3. The receiver plays the packets into VB-CABLE, through `CABLE Output` as the output.
4. If the receiver stops answering, the app stops sending and searches for it again.

```text
[ Phone mic ]
      │
      ▼
[ Flutter app ]        captures audio, splits it into 20 ms PCM packets
      │
      │  UDP :5005 over local WiFi
      ▼
[ Python receiver ]    keeps only complete 1920-byte packets, queues them
      │
      ▼
[ VB-CABLE ]           plays audio into the virtual CABLE Input device
      │
      ▼
[ Discord / OBS ]      reproduces the audio through CABLE Output as the microphone
```

## Stack

The project is made up of two applications:

| Component | Platform | Role |
| --- | --- | --- |
| **Sender** | Android (Flutter/Dart) | Captures the microphone and sends the audio over a local network |
| **Receiver** | PC (Python 3.12 / Windows) | Receives the audio and plays it back |

### Main dependencies

| Component | Stack | Docs |
| --- | --- | --- |
| **Sender** | record, flutter_foreground_task, material_ui, google_fonts, flutter_animate, phosphor_flutter, lucide_icons_flutter, flutter_svg, siri_wave, lottie, flutter_native_splash, flutter_lints | [mobile_emisor/README.md](mobile_emisor/README.md) |
| **Receiver** | sounddevice, pystray, Pillow, PyInstaller | [receptor/README.md](receptor/README.md) |

UDP networking uses only the standard library (`dart:io` with `RawDatagramSocket` on the sender and `socket` on the receiver).

### System requirements

- **Windows PC** — the receiver only runs on Windows: it plays audio through the Windows audio stack into VB-CABLE and shows a system tray icon.
- **VB-CABLE** — required virtual audio device. Install it from [VB-Audio](https://vb-audio.com/Cable/) and reboot; the `CABLE Input` output must exist. There is no fallback to a physical output: if it is missing or cannot be opened, the receiver exits with an error.
- **Local network with the phone** — both devices must be on the same WiFi network. The receiver listens on UDP port `5005` and Windows Firewall must allow incoming connections.
- **Python 3.12** — needed only to run from source, run the tests or build the `.exe`; the packaged `.exe` does not require Python.
- **Android sender** — the Cellphone Speaker app on the phone, which sends the audio over UDP.

## Quick start

The installable builds (Android APK and Windows receiver) are not published yet, so the [Releases](https://github.com/Raghart/cellphone-speaker/releases) page has no downloads. Until they are available, see [Running the project locally](#running-the-project-locally) to try the project from source. This is the intended flow for non-developers once the builds are released — replace the placeholder links and remove this note when they are published.

**What you need:** a Windows PC, an Android phone, and both connected to the same WiFi network.

1. **Install VB-CABLE on the PC.** Download it from [VB-Audio](https://vb-audio.com/Cable/), run the installer as administrator and reboot. This creates the virtual audio device the receiver plays into.

2. **Download and run the receiver.** Get the receiver `.exe` from [Releases](https://github.com/Raghart/cellphone-speaker/releases) and double-click it. There is no window: it starts listening on port `5005` and stays in the Windows notification area (system tray) with a circular microphone icon, even if Windows launches it at startup. Double-click the icon to open the log, or right-click it to open the log folder or stop the receiver. It shows an error dialog if it cannot start (for example, if VB-CABLE is missing).

3. **Install the sender on the phone.** Download the APK from [Releases](https://github.com/Raghart/cellphone-speaker/releases) and open it on the phone to install it. You may have to allow *Install unknown apps* for the browser or file manager you use.

4. **Connect.** With the receiver running and both devices on the same WiFi, open the app and tap the search button. The app finds the receiver on its own and shows it as connected; then tap the record button to start sending audio.
   
5. **Use it as a microphone.** In Discord, OBS, Zoom or any other app, select `CABLE Output` as the input device. To listen to it yourself, enable *Listen to this device* on that device in the Windows sound settings.

## Running the project locally

### How to run the Mobile App

- Requires the Flutter SDK installed in the development environment.
- Connect the phone over USB with USB debugging enabled (or over wireless ADB) and check that Flutter detects it:

```bash
cd mobile_emisor
flutter pub get
flutter devices          # lists the connected devices and their IDs
flutter run -d <device-id>
```

`<device-id>` is the identifier shown by `flutter devices` (the phone's serial number or something like `192.168.1.50:5555` if you use ADB over WiFi). If only one device is connected, `flutter run` without `-d` is enough.

### How to run the receiver

It only works on Windows, because it plays audio into **VB-CABLE** and uses the system's audio devices. To test it locally:

- Have **Python 3.12** and **VB-CABLE** installed (the `CABLE Input` output must exist).
- Install the receiver's dependency:

```bash
py -3.12 -m pip install -r receptor/requirements.txt
```

- Start the receiver and leave the console open while streaming:

```bash
py.exe -3.12 receptor/receptor.py
```

The receiver keeps listening on port **5005** and logs relevant data like startup, VB-CABLE device, sender connected and errors. When run from source the messages go to the console, while the `.exe` writes them to `%LOCALAPPDATA%\CellphoneSpeaker\receptor.log`. The receiver stays in the Windows system tray; from its menu you can open the log file, open the log folder or stop the receiver. When run from source there is no log file, so the log action only shows a notification. If VB-CABLE is not installed or cannot be used, it exits with an explicit error (in the `.exe`, shown in a dialog box). To listen to the test, select `CABLE Output` as the input in the application where you want to receive the microphone.

Want to know more about the receiver? See [receptor/README.md](receptor/README.md) for its requirements, dependencies, packaging, log file, tests and troubleshooting.

## Design decisions

- **Transport protocol: UDP.** It prioritizes low latency over reliability; losing the occasional packet is tolerated rather than introducing delays. It is implemented with `dart:io`'s `RawDatagramSocket` (no extra dependencies), repacketizing the PCM into fixed-size packets.

- **Always plays to VB-CABLE** (`CABLE Input`), because the goal of the project is to route the audio into another application as a virtual microphone. If VB-CABLE is not installed, disabled or cannot play audio, the receiver fails with an explicit error instead of using another output.

- **Network:** designed for local WiFi; sender and receiver must be on the same network.

- **Audio format:** signed 16-bit PCM, mono, 48 kHz, headerless. Each UDP datagram carries 20 ms of audio (1920 bytes). The receiver and the sender must respect this format.

- **System tray in the same executable:** the receiver itself shows a `pystray` icon while it runs (also when launched by Windows at startup) instead of adding a second process. The menu is the control surface: open the log, open the log folder or stop the receiver; stopping it closes both the reception and the tray icon.

- **Security: the audio travels unencrypted over UDP.** This is a deliberate decision, not an oversight. The goal is a trusted home network and the flow must remain *open the app and press a button*.
  - **Scope:** designed for trusted local networks; discovery and audio stay within the same WiFi.
  - **Trade-off:** encrypting the UDP transport adds pairing, key management and more room for error. For a local test, that usability cost weighs more than the risk of someone listening to the audio within the network itself.
  - **Recommendation:** on untrusted networks (public, shared or with strangers), use a mesh VPN such as WireGuard or Tailscale instead of carrying the audio in the clear.

## Repository Layout

```text
cellphone-speaker/
├── mobile_emisor/        # Android sender: Flutter/Dart + Android project (Kotlin/Gradle)
├── receptor/             # Windows receiver: Python 3.12 (packaged with PyInstaller)
├── README.md             # General documentation and protocol contract
├── AGENTS.md             # Guide for agents/contributors
└── LICENSE               # Project license
```

[← Sender README](mobile_emisor/README.md) · [Receiver README →](receptor/README.md)
