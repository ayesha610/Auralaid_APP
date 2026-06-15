# Auralaid Mobile

Auralaid is a Flutter client app that connects to a Raspberry Pi 4 over BLE.
The Pi acts as the primary server and processing node for:

- BLE device backend
- Health vitals streaming
- Transcription + translation output
- Qwen AI chat (optional on Pi; **AI Assistant** in the app uses **Google Gemini** for fast replies)
- Safe route planning responses

The phone app is focused on UI, controls, and visualization.

## Architecture (Pi-first)

- **Raspberry Pi 4**:
  - stores profile and session data
  - receives microphone input (from Pi-connected mic)
  - performs speech processing/transcription/translation
  - serves Qwen answers
  - computes safe route options
- **Flutter app**:
  - scans and connects to Pi over BLE
  - displays processed streams from Pi
  - sends/receives chat data to/from Pi
  - sends profile sync payload to Pi
  - requests safe routes from Pi API

## Key App Flows

1. Open **Audio Sources** and connect to Raspberry Pi BLE server.
   - If Bluetooth is off, permissions are missing, or no Pi appears, use **Skip** or **Continue without pairing** to open the main menu anyway. You can connect later from the Bluetooth icon on Command Center.
2. After connection:
   - App auto-navigates to **Command Center**.
   - **Bio-Vitals** reads live vitals from Pi stream.
   - **Transcription** shows translated output from Pi stream.
   - **AI Assistant** uses the **Gemini API** (not Pi) for short, professional replies.
   - **Profile** save triggers sync to Pi.
   - **Navigation** accepts start/end and displays all safe routes from Pi.

## BLE Auto Vitals Read (Current Behavior)

After a successful BLE connection, the app validates and uses:

- Service UUID: `12345678-1234-5678-1234-56789abcdef0`
- Read characteristic UUID: `12345678-1234-5678-1234-56789abcdef2`

Then it:

- performs an immediate read to verify data flow
- starts background polling every 30 seconds in `PiBridgeService`
- parses payload keys such as:
  - `heart_rate`
  - `spo2`
  - `skin_temp`
  - `emotion`
  - `condition`
- pushes parsed values to the shared vitals stream consumed by the Bio-Vitals screen

This supports Pi payloads similar to:

```json
{
  "heart_rate": 79,
  "spo2": 95,
  "skin_temp": 37.6,
  "emotion": "Happy",
  "source": "ble_pi_auto",
  "created_at": "2026-03-23T16:34:45.280742+00:00"
}
```

## Gemini API (AI Assistant)

The **Auralaid AI** screen calls Google’s Generative Language API (Gemini), not the Pi, for low-latency answers.

1. Create an API key in [Google AI Studio](https://aistudio.google.com/api-keys).
2. Pass it at build or run time (keeps the key out of source control):

```bash
flutter run --dart-define=GEMINI_API_KEY=your_key_here
```

If `GEMINI_API_KEY` is empty, the assistant returns a short “missing key” message. Prefer restricting the key in Google Cloud (e.g. Android app / package) where supported; any key embedded in a client app can still be extracted from the binary.

The app tries `gemini-2.0-flash` first, then falls back to `gemini-1.5-flash` if the API returns 404/400 for the primary model.

## Configuration Required

Update `lib/services/pi_bridge_service.dart` with your real Pi values:

- BLE UUIDs:
  - auto-vitals read service + characteristic
  - Qwen service + request/response characteristics
  - transcription service + characteristic
  - profile service + write characteristic
- HTTP base URL:
  - `piHttpBaseUrl` (example: `http://192.168.1.50:8000`)

## Expected Pi HTTP Endpoints

- `POST /ask`
  - request: `{ "question": "..." }`
  - response: `{ "answer": "..." }`
- `POST /profile/sync`
  - request: profile payload from app
  - response: 2xx on success
- `POST /routes/safe`
  - request: `{ "start": "...", "end": "..." }`
  - response: `{ "routes": ["route option 1", "route option 2"] }`

## Android Permissions

BLE and runtime permissions are configured for:

- `BLUETOOTH`, `BLUETOOTH_ADMIN` (legacy Android)
- `BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT` (Android 12+)
- location permissions for BLE discovery support

## Run the App

```bash
flutter pub get
flutter run
```

## Pi firmware

See [`firmware/README.md`](firmware/README.md) for the BLE GATT contract (UUIDs, JSON read format, and implementation notes for Raspberry Pi / BlueZ)__.

## Notes

- If `flutter` is not recognized, add Flutter SDK to your PATH first.
- For best BLE reliability, keep Pi advertising active and near the phone.
