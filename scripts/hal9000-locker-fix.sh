#!/usr/bin/env bash
# hal9000-locker-fix.sh — force software FFmpeg decode for the KDE lock-screen video.
#
# The 2001 lock screen plays hal9000.mp4 through kscreenlocker_greet (the KDE
# lock-screen greeter, spawned by KWin). Qt 6.12's FFmpeg backend tries CUDA/NVDEC
# hardware decode by default; when VRAM is occupied (local AI stack), decode fails
# ("Error allocating a VDPAU video surface" / "no frame!") and the video renders as
# a black rectangle.
#
# Setting QT_FFMPEG_DECODING_HW_DEVICE_TYPES to an empty list (",") disables all
# hardware decode backends -> software decode (trivial CPU load for 1080p).
# Docs: https://doc.qt.io/qt-6/advanced-ffmpeg-configuration.html
#
# The lock greeter is spawned by KWin's KSldApp (libKScreenLocker.so.6), which passes
# KWin's environment captured at login time — so environment.d can't reach it.
# Therefore: wrap the binary itself.
#
# Verified 2026-12-31: greet --testing with the variable set renders hal9000.mp4
# cleanly (0 decode errors); without it, 0 frames.
#
# Usage:
#   sudo bash hal9000-locker-fix.sh          install the wrapper
#   sudo bash hal9000-locker-fix.sh --revert restore the stock binary
# Idempotent. Re-run after any kscreenlocker package update (the update replaces
# the wrapper with the stock binary).

set -euo pipefail

BIN=/usr/libexec/kscreenlocker_greet
REAL="$BIN.bin"

if [ "${1:-}" = "--revert" ]; then
  if [ -f "$REAL" ]; then
    mv -f "$REAL" "$BIN"
    echo "Reverted: $BIN is the stock binary again."
  else
    echo "Nothing to revert ($REAL not found)."
  fi
  exit 0
fi

if [ "$(id -u)" -ne 0 ]; then
  echo "Run me with sudo:  sudo $0" >&2
  exit 1
fi

if [ ! -f "$REAL" ]; then
  if head -c 2 "$BIN" | grep -q '#!'; then
    echo "$BIN is already a wrapper but $REAL is missing — refusing to continue." >&2
    exit 1
  fi
  cp -a "$BIN" "$REAL"
  echo "Stashed stock binary -> $REAL"
fi

cat > "$BIN" <<'EOF'
#!/bin/sh
# hal9000-locker-fix wrapper — force software FFmpeg decode for the 2001 lock-screen video.
# See ~/Downloads/hal9000-locker-fix.sh for the full story.
export QT_FFMPEG_DECODING_HW_DEVICE_TYPES=,
if [ ! -x "/usr/libexec/kscreenlocker_greet.bin" ]; then
    echo "hal9000-locker-fix: /usr/libexec/kscreenlocker_greet.bin missing — restore it (re-run the fix script)." >&2
    exit 1
fi
exec "/usr/libexec/kscreenlocker_greet.bin" "$@"
EOF
chmod 755 "$BIN"
chown root:root "$BIN" "$REAL"

echo "Installed wrapper at $BIN (stock binary safe at $REAL)."
echo "Takes effect on the next lock screen — no reboot needed."
echo "Test it:  kscreenlocker_greet --testing   (then Ctrl+C / close the window)"
