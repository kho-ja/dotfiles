# YASB 3 experiment — Caelestia-style frame bar

Branch: `try/yasb3-frame` (git worktree at `..\chezmoi-yasb3`)
Started: 2026-12-01

Testing the "frame" YASB 3 config (4 bars forming a screen frame, shared morphing
`Popout.qml`, `Frame*` widgets) on the dev build, **without touching** the
chezmoi-managed 2.x config at `~/.config/yasb`.

## Layout

```
experiments/
├── start-yasb3.ps1     # launches YASB 3 against yasb3-frame/ via YASB_CONFIG_HOME
├── rollback-yasb2.ps1  # reinstalls 2.0.9 and re-applies chezmoi
└── yasb3-frame/        # the config package itself (YASB_CONFIG_HOME points here)
    ├── config.yaml     # 4 bars: frame-left (widgets) + top/right/bottom borders
    ├── layouts/        # bar.qml, frame.qml, Popout.qml (the animation)
    ├── themes/         # yasb.qml (defaults), matugen.qml (active)
    └── widgets/        # 14 Frame* widgets, taskbar preview, weather icons
```

`YASB_CONFIG_HOME` is the whole trick: v3 reads config from this folder, so
`chezmoi apply` can clobber `~/.config/yasb` all it likes without affecting the
experiment, and vice versa.

## Changes made to the package as shipped

- **Deleted `watch: true` and `debug: false`.** Both were removed from YASB 3 on
  2026-11-30; with pydantic `extra="forbid"` they are hard startup errors.
  (Package header was dated `backup-before-frame-2026-11-23`.)

## Known properties of this config

- `screens: [primary]` on all four bars → frame renders on the **main screen only**.
  Use `"**"` for both monitors.
- Ships `FrameCpu`, `FrameMemory`, `FrameTraffic`, `FrameDesktops` but doesn't use them.
- No `Volume` / `Microphone` / `Media` / `Github` — those are v3 builtins, add by name
  to a bar's `top` / `center` / `bottom` slot list.
- Dropped vs the 2.x bar: `home`, `disk`, `pomodoro`, `todos`, `cava`.

## 2026-12-01 additions (widget restore)

- `frame-left` now carries: `FrameKomorebi`, `FrameTaskbar`, `FrameAudioVisualizer`, `ActiveWindow`, `FrameWallpapers`, `Systray`, `FrameNetwork`, `FrameNotifications`, `FramePowerMenu`, `FrameWeather`, `FrameClock`, `FrameLauncher`, `Media`, `Volume`, `Microphone`, `Github`.
- Mapping back from 2.x: `komorebi_workspaces→FrameKomorebi`, `taskbar→FrameTaskbar`, `cava→FrameAudioVisualizer`, `active_window→ActiveWindow`, `wallpapers→FrameWallpapers`; new slots: `FrameLauncher` (apps, Alt+Space), `Media` (was media), `Volume`, `Microphone`, `Github`.

## Installed build

- Device: YASB **3.0.0 Dev (6de94797)**, MSI sha256
  `4ecf5dd03257c7518278594a85f94a545836cbcb04c7e31c89c30c766b89ee59`
  (matches the release's `checksums.txt`), installed 2026-12-01.
- Replaces `AmN.yasb` 2.0.9 in `C:\Program Files\YASB`.

## Rollback

```powershell
# elevated
.\experiments\rollback-yasb2.ps1
# then re-enable the crash-restart task and the Run key (see below)
Enable-ScheduledTask -TaskName RestartYasb
```

Offline artifact kept at `%TEMP%\opencode\yasb-2.0.9-x64-rollback.msi`, or via winget:
`winget install --id AmN.yasb --version 2.0.9 --force`.

## Side effects to undo after the experiment

- Scheduled task **`RestartYasb`** was disabled (it would relaunch v3 without
  `YASB_CONFIG_HOME` and show the setup wizard on a crash).
- Live config backed up to `~/.config/yasb-2.0.9-backup-20261201-1235`.

## Verdict so far

This package is real morphing, not a fade: `Easing.BezierSpline` overshoot curve
`[0.38, 1.21, 0.22, 1, 1, 1]`, 500 ms spatial / 300 ms fade-in / 200 ms fade-out,
a squash-and-stretch spring (stiffness 200, damping 16, maxStretch 0.35), and
18 px fillets where the panel meets the bar. Unreachable on 2.0.9 (Qt Widgets).
