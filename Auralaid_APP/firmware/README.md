# Raspberry Pi BLE firmware contract (Auralaid)

This document defines the **GATT contract** the Flutter app expects. Implement it on the Pi (or any BLE peripheral) using your stack of choice (BlueZ + D-Bus, Zephyr, NimBLE, etc.).

## Service and characteristics

| Role | UUID (128-bit) | Properties | Notes |
|------|----------------|------------|--------|
| Custom service | `12345678-1234-5678-1234-56789abcdef0` | — | Group Pi vitals + related chars |
| Pi random vitals (read) | `12345678-1234-5678-1234-56789abcdef2` | **Read** | UTF-8 JSON payload; app polls every **30 s** after connect |

Optional (used elsewhere in the app when present):

| Role | UUID | Properties |
|------|------|------------|
| Transcription notify | `12345678-1234-5678-1234-56789ABCDEF1` (under same or separate service per your design) | Notify |
| Profile write | `12345678-1234-5678-1234-56789ABCDEF3` | Write |

Keep UUID casing consistent in firmware; the app compares case-insensitively where needed.

## Read payload format (`…abcdef2`)

Each **read** should return a **single UTF-8 JSON object** (no null bytes). Example:

```json
{
  "heart_rate": 79,
  "spo2": 95,
  "skin_temp": 37.6,
  "emotion": "Happy",
  "condition": "Stable",
  "source": "ble_pi_auto",
  "created_at": "2026-03-23T16:34:45.280742+00:00"
}
```

The app maps fields as follows:

- `heart_rate` or `bpm` → BPM
- `spo2` → SpO₂ %
- `skin_temp` or `temperature_c` or `temp` → °C
- `emotion`, `condition` → UI strings

Omit unknown fields; keep numbers JSON-native (not quoted).

## Behaviour and quality bar

1. **Advertising** — Peripheral must advertise so Android can discover it (name should include `Pi` / `Raspberry` if you use the app’s Pi-only scan filter).
2. **Connection** — Support GATT connection from phone; handle MTU reasonably (reads are small).
3. **Read latency** — Reads should complete within a few hundred ms; avoid blocking the GATT thread on heavy work—precompute vitals in a background task.
4. **Idempotency** — Each read may return a fresh sample; no client-side caching required on Pi.
5. **Errors** — If not ready, return minimal JSON `{"condition":"Not ready"}` with zeros for numeric fields rather than failing the read, or document app changes if you use errors.

## Security (production)

- Prefer **LE Secure Connections** and bonding if you store medical-adjacent data.
- Do not put secrets in advertising payloads.
- Validate and rate-limit any **write** characteristics you add.

## Implementation pointers (Pi + BlueZ)

Typical approach on Raspberry Pi OS:

- Implement a **GATT application** registered over **D-Bus** with BlueZ (`org.bluez.GattManager1`), or
- Use a maintained library that wraps BlueZ (evaluate license and maintenance).

Test with:

```bash
bluetoothctl
# scan on, trust, connect from phone or:
gatttool -b <MAC> --char-read -u 12345678-1234-5678-1234-56789abcdef2
```

## Alignment with the mobile app

- **Skip / offline** — User can open Command Center without a connection; Pi features stay unavailable until they connect from the Bluetooth icon.
- **After connect** — `PiBridgeService` discovers services, matches the UUIDs above, performs one immediate read, then polls every 30 s.

When you change UUIDs, update **both** `lib/services/pi_bridge_service.dart` and this table.
