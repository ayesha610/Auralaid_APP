#!/usr/bin/env bash
set -euo pipefail

echo "Updating package index..."
sudo apt-get update

echo "Installing runtime libraries for deployed Flutter Linux app on Raspberry Pi..."
sudo apt-get install -y \
  libgtk-3-0 \
  liblzma5 \
  libstdc++6 \
  mesa-utils \
  libglu1-mesa \
  pulseaudio \
  alsa-utils \
  bluez \
  bluetooth \
  libbluetooth-dev \
  geoclue-2.0 \
  network-manager \
  libsecret-1-0

echo ""
echo "Done. Runtime dependencies are installed."
