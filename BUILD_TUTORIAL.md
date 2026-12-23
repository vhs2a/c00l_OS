# Building the c00l_OS ISO

## Option A — GitHub Actions (recommended)

The repository automatically builds the ISO when changes are pushed to `main`.

1. Open the repository on GitHub and select **Actions**.
2. Select **Build c00l_OS ISO**.
3. Choose **Run workflow** to start a build manually, if needed.
4. Open the completed run and download the **c00l_OS-bootable-ISO** artifact.
5. The artifact contains `c00l_OS.iso` and its SHA-256 checksum.

If a build fails, download the **c00l_OS-build-logs** artifact from that run. It contains the live-build output when available.

## Option B — Build locally on Debian or Ubuntu

Use a Debian/Ubuntu machine or VM with internet access and several GB of free disk space:

```bash
git clone https://github.com/vhs2a/c00l_OS.git
cd c00l_OS
sudo bash ./build.sh
```

The finished image and checksum are written to:

- `out/c00l_OS.iso`
- `out/c00l_OS.iso.sha256`

## Test the image

A virtual machine is the safest way to test before writing the ISO to a USB drive. For example, with QEMU:

```bash
qemu-system-x86_64 -m 4096 -cdrom out/c00l_OS.iso -boot d
```

Writing an ISO to a USB drive normally erases the selected drive. Double-check the target before using an imaging tool.

## Troubleshooting

- **Package not found:** check that the package exists in Debian Bookworm. This project uses the Bookworm WebKitGTK 4.0 introspection package, `gir1.2-webkit2-4.0`. The build script explicitly selects Debian's `linux-image` kernel package; do not replace it with Ubuntu's `linux-generic`.
- **Build fails:** inspect `build.log` locally or download the build-log artifact from GitHub Actions. `xcursorgen` is supplied by `x11-apps` in this package set and should not be listed as a separate package.
- **Black screen:** inspect LightDM and X session logs from a text console.
- **No sound:** check that the VM has an audio device enabled.
- **Wi-Fi:** use NetworkManager tools such as `nmcli` to inspect and connect to a network.
