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

# Some packaged live-build versions still look for Contents-amd64.gz directly
# under dists/<suite>/, but Debian publishes it under dists/<suite>/main/.
# Correct that stale lookup in the installed helper before starting the build.
LIVE_BUILD_KERNEL_SCRIPT="$(dpkg -L live-build | grep 'lb_chroot_linux-image$' | head -n1)"
[[ -n "$LIVE_BUILD_KERNEL_SCRIPT" && -f "$LIVE_BUILD_KERNEL_SCRIPT" ]] || {
    echo "ERROR: could not locate live-build's lb_chroot_linux-image helper." >&2
    exit 1
}
python3 - "$LIVE_BUILD_KERNEL_SCRIPT" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
source = path.read_text(encoding="utf-8")
lookups = (
    '${LB_PARENT_MIRROR_CHROOT}/dists/${LB_PARENT_DISTRIBUTION}/Contents-${LB_ARCHITECTURES}.gz',
    '${LB_MIRROR_CHROOT}/dists/${LB_DISTRIBUTION}/Contents-${LB_ARCHITECTURES}.gz',
)
updated = source
for lookup in lookups:
    updated = updated.replace(lookup, lookup.replace("/Contents-", "/main/Contents-"))

if updated == source and "/main/Contents-" not in source:
    raise SystemExit("ERROR: unrecognized Contents index URL in live-build helper.")
if updated != source:
    path.write_text(updated, encoding="utf-8")
    print(f"Patched Debian Contents index path in {path}")
else:
    print(f"Debian Contents index path is already correct in {path}")
PY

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
    --mode debian \
    --architecture amd64 \
    --distribution bookworm \
    --syslinux-theme live-build \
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

# Fail early if the Ubuntu runner's live-build defaults leaked into the
# generated configuration. Debian images must use Debian mode and the
# built-in live-build syslinux theme (not Ubuntu Oneiric theme packages).
grep -Fxq 'LB_MODE="debian"' config/common || {
    echo "ERROR: live-build did not select Debian mode." >&2
    exit 1
}
grep -Fxq 'LB_SYSLINUX_THEME="live-build"' config/binary || {
    echo "ERROR: live-build did not select its built-in syslinux theme." >&2
    exit 1
}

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
 || true)"
[[ -n "$LIVE_BUILD_KERNEL_SCRIPT" && -f "$LIVE_BUILD_KERNEL_SCRIPT" ]] || {
    echo "ERROR: could not locate live-build's lb_chroot_linux-image helper." >&2
    exit 1
}
python3 - "$LIVE_BUILD_KERNEL_SCRIPT" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
source = path.read_text(encoding="utf-8")
lookups = (
    "${LB_PARENT_MIRROR_CHROOT}/dists/${LB_PARENT_DISTRIBUTION}/Contents-${LB_ARCHITECTURES}.gz",
    "${LB_MIRROR_CHROOT}/dists/${LB_DISTRIBUTION}/Contents-${LB_ARCHITECTURES}.gz",
)
updated = source
for lookup in lookups:
    updated = updated.replace(lookup, lookup.replace("/Contents-", "/main/Contents-"))

if updated == source and "/main/Contents-" not in source:
    raise SystemExit(
        "ERROR: live-build kernel helper has an unknown Contents index URL; "
        "refusing to continue without verifying the fix."
    )

if updated != source:
    path.write_text(updated, encoding="utf-8")
    print(f"Patched Debian Contents index path in {path}")
else:
    print(f"Debian Contents index path is already correct in {path}")
PY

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
    --mode debian \
    --architecture amd64 \
    --distribution bookworm \
    --syslinux-theme live-build \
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

# Fail early if the Ubuntu runner's live-build defaults leaked into the
# generated configuration. Debian images must use Debian mode and the
# built-in live-build syslinux theme (not Ubuntu Oneiric theme packages).
grep -Fxq 'LB_MODE="debian"' config/common || {
    echo "ERROR: live-build did not select Debian mode." >&2
    exit 1
}
grep -Fxq 'LB_SYSLINUX_THEME="live-build"' config/binary || {
    echo "ERROR: live-build did not select its built-in syslinux theme." >&2
    exit 1
}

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
