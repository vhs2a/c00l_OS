#!/usr/bin/env bash
# Build c00l_OS into a bootable Debian Bookworm amd64 hybrid ISO.
set -Eeuo pipefail

if [[ "$(id -u)" -ne 0 ]]; then
    echo "ERROR: run with sudo: sudo bash ./build.sh" >&2
    exit 1
fi

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
WORK="$ROOT/live-build"
OUT="$ROOT/out"
LOG="$ROOT/build.log"

[[ -d "$WORK/config" ]] || { echo "ERROR: missing $WORK/config" >&2; exit 1; }
mkdir -p "$OUT"

export DEBIAN_FRONTEND=noninteractive
echo "==> Installing live-build requirements..."
apt-get update
apt-get install -y --no-install-recommends \
    live-build live-boot live-config debootstrap xorriso \
    debian-archive-keyring ca-certificates

[[ -s /usr/share/keyrings/debian-archive-keyring.gpg ]] || {
    echo "ERROR: Debian archive keyring is missing." >&2
    exit 1
}

echo "==> Cleaning previous live-build state..."
cd "$WORK"
lb clean --purge || true

echo "==> Configuring Debian Bookworm amd64..."
lb config \
    --ignore-system-defaults \
    --architecture amd64 \
    --distribution bookworm \
    --linux-packages linux-image \
    --initramfs live-boot \
    --initsystem systemd \
    --archive-areas "main contrib non-free non-free-firmware" \
    --mirror-bootstrap "http://deb.debian.org/debian" \
    --mirror-chroot "http://deb.debian.org/debian" \
    --mirror-binary "http://deb.debian.org/debian" \
    --mirror-chroot-security "http://security.debian.org/debian-security" \
    --mirror-binary-security "http://security.debian.org/debian-security" \
    --keyring-packages debian-archive-keyring \
    --binary-images iso-hybrid \
    --iso-application c00l_OS \
    --iso-volume c00l_OS

echo "==> Building ISO; full output is saved to $LOG"
if ! lb build 2>&1 | tee "$LOG"; then
    echo "ERROR: live-build failed. See $LOG for the complete build log." >&2
    exit 1
fi

ISO="$(find . -maxdepth 1 -type f -name 'live-image-*.hybrid.iso' -printf '%T@ %p\n' | sort -nr | head -n1 | cut -d' ' -f2-)"
[[ -n "$ISO" && -s "$ISO" ]] || {
    echo "ERROR: live-build finished without producing a non-empty hybrid ISO." >&2
    exit 1
}

install -m 0644 "$ISO" "$OUT/c00l_OS.iso"
sha256sum "$OUT/c00l_OS.iso" | tee "$OUT/c00l_OS.iso.sha256"
echo "==> SUCCESS: $OUT/c00l_OS.iso"
