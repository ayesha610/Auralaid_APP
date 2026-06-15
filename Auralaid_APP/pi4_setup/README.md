# Raspberry Pi 4 Setup (Fresh Boot)

This folder runs your **Auralaid app with the same GUI** on Raspberry Pi 4 using a prebuilt Linux bundle.
Flutter SDK is **not** installed on Pi in this flow.

## Required libraries/tools

The installer script installs:

- `libgtk-3-0`, `liblzma5`, `libstdc++6`
- `mesa-utils`, `libglu1-mesa`
- `pulseaudio`, `alsa-utils`
- `bluez`, `bluetooth`, `libbluetooth-dev`
- `geoclue-2.0`
- `network-manager`, `libsecret-1-0`

## Build requirement (important)

Raspberry Pi 4 is typically ARM64, so the app bundle must be built for ARM64 Linux.

- Build on an ARM64 Linux machine (Pi/ARM64 VM/ARM64 CI), then copy `build/linux/arm64/release/bundle/` to the Pi.
- If you only have an x64 build, it usually will not run on Pi.

## First-boot commands on Pi 4

Run these in a terminal on the Pi:

```bash
cd ~/auralaid_mobile/pi4_setup
chmod +x install_pi_requirements.sh run_auralaid_pi.sh deploy_bundle_example.sh
./install_pi_requirements.sh

# Example: copy bundle you transferred to Downloads
./deploy_bundle_example.sh ~/Downloads/auralaid_bundle ~/auralaid_bundle

# Run app binary from bundle directory
./run_auralaid_pi.sh ~/auralaid_bundle auralaid_mobile
```

## Notes

- Keep the full bundle folder structure intact when copying.
- If Bluetooth/audio/location permissions are needed, keep related services enabled on Raspberry Pi OS.
- If your executable name differs, pass it as second argument to `run_auralaid_pi.sh`.
