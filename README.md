# HAL 9000 lock screen — 2001: A Space Odyssey

KDE Plasma lock screen theme: the HAL 9000 monitoring-loop footage plays behind
a minimal interface — pulsing status dot ("HAL 9000 · ALL SYSTEMS NOMINAL"),
hairline unlock field raised into the upper third with a return-symbol (⏎)
submit — no placeholder, no hint line; the wrong-password refusal appears on
failure — and no visible action buttons.

![lock screen](screenshots/lockscreen.png)

## What's inside

- `plasma-shells/org.kde.plasma.desktop/` — user-level override of the Plasma
  shell package (`metadata.json` + `contents/lockscreen/`).
  `LockScreenUi.qml` carries the 2001 treatment (veil gradient, pulsing status
  dot, raised prompt block, refusal message) and the UI cleanup (no visible
  action buttons, no user list, no Switch User, clock hidden; the Hibernate
  button is hidden — kept as a single invisible child only because an empty
  `actionItems` list trips a Plasma layout binding); `MainBlock.qml` is the
  hairline unlock field (thin underline, bare — no placeholder, return symbol
  ⏎ submit, no reveal/eye icon); the refusal line is bound to the
  auth-failure notification; `HalVideo.qml` is the
  `MediaPlayer`/`VideoOutput` video layer, loaded with a small delay and faded
  in on `PlayingState` so first-frame decode stays off the window-mapping
  critical path.
- `scripts/hal9000-locker-fix.sh` — wraps `/usr/libexec/kscreenlocker_greet`
  to force software FFmpeg decode (see below). Idempotent; `--revert` restores
  the stock binary.
- `screenshots/lockscreen.png`

## Requirements

- `hal9000.mp4` — **not included; the video is entirely yours to choose.**
  The lock screen loops whatever file sits at that path, so use any video
  you like: the HAL 9000 footage from *2001*, some other movie's computer
  screens, your own render — anything. Put it where `HalVideo.qml` expects
  it: `/usr/share/sddm/themes/monochrome/hal9000.mp4` (create the directory
  with `sudo mkdir -p` if you haven't installed the logon theme).

  Spec for best results: MP4 container, H.264 (`yuv420p`), video only (no
  audio track), 1920×1080. Any resolution or aspect ratio works — the
  output is aspect-cropped to fill the screen. Convert anything with:

  ```sh
  ffmpeg -i YOUR_VIDEO -an -c:v libx264 -crf 18 -preset slow \
         -pix_fmt yuv420p -vf scale=1920:1080 -movflags +faststart hal9000.mp4
  ```

## Install

1. Copy the `org.kde.plasma.desktop` tree (`metadata.json` + `contents/`) to
   `~/.local/share/plasma/shells/`. Copy the **whole** tree, not just the
   lockscreen files: KPackage resolves the shell package from
   `~/.local/share` with no per-file fallback, so a partial overlay breaks
   other shell components (e.g. the logout dialog).
2. `sudo bash scripts/hal9000-locker-fix.sh`
3. Lock the screen (`loginctl lock-session`) to check it.

## Layout notes

- The prompt block is raised into the upper third of the screen (field center
  ≈ 31% of screen height), under a dark veil gradient that keeps the text
  readable over bright footage.
- Hairline unlock field: thin underline, bare (no placeholder), return symbol
  (⏎) to the right — the stock reveal (eye) icon and the fingerprint prompt
  are removed.
- Status dot top-left: pulsing red dot + `HAL 9000 · ALL SYSTEMS NOMINAL`.
- No static hint line. On a wrong password the refusal
  `I'm afraid I can't do that` appears under the field.
- Clock hidden; no avatar/user list; no visible action buttons (Hibernate is
  hidden — see the `actionItems` comment in `LockScreenUi.qml`).

## Why the software-decode wrapper

Qt 6.12's FFmpeg backend tries CUDA/NVDEC hardware decode first. When VRAM is
occupied (e.g. by a local AI stack), decode fails and the video renders as a
black rectangle. Setting `QT_FFMPEG_DECODING_HW_DEVICE_TYPES` to an empty list
disables all hardware backends; software decode is trivial CPU load for 1080p.
The lock greeter is spawned by KWin and inherits KWin's login-time
environment, so `environment.d` can't reach it — hence wrapping the binary.

## Known issue

The lock screen's Switch User → SDDM handoff is broken at the SDDM level
(pre-existing, independent of theming): pressing it spawns the greeter but the
handoff fails with an SDDM socket error. Entering the password on the greeter
itself works fine. (This override removes the Switch User button for that
reason.)

---

Fan-made theme for personal use. *2001: A Space Odyssey* (1968) is a product
of its rights holders; no film material is included in this repository.