# Wayfinder map — YASB v3 frame bar merge

## Destination

Merge `try/yasb3-frame` into `main`, fully replacing the YASB 2.x config with the YASB v3 QML frame layout (four bars sharing `layouts/frame.qml`, popout sheets on hover, isolated `YASB_CONFIG_HOME`).

## Notes

- Domain: personal dotfiles chezmoi source state for Windows (`kho-ja/dotfiles`), branch `try/yasb3-frame`.
- Skills every session should consult: `wayfinder`, `grill-with-docs`, `domain-modeling`.
- Standing preferences: work one ticket at a time; record resolutions as context pointers on this map; no execution until the way is clear.

## Decisions so far

- [YASB v3 dev-6de94797 is runnable](https://github.com/kho-ja/dotfiles/issues/1): isolated `YASB_CONFIG_HOME`, offline 2.0.9 MSI rollback kept. Q1 resolved — v3 runs, do not install v3 over winget-tracked 2.x yet.
- [Volume/Microphone sizing fixed](https://github.com/kho-ja/dotfiles/issues/1): `FrameVolume`/`FrameMicrophone` wrappers at `implicitWidth/Height: iconSize`. Q4 resolved.
- [Volume/Microphone open on hover like popout](https://github.com/kho-ja/dotfiles/issues/1): `HoverHandler` + close timer sheet. Q5 resolved.
- [Sheet popout conversion](https://github.com/kho-ja/dotfiles/issues/1): FrameNetwork, FrameNotifications, FramePowerMenu, FrameWallpapers converted to `property Component popout`. Q6 resolved.
- [Wallpaper folder path fixed](https://github.com/kho-ja/dotfiles/issues/1): `C:/Users/Zinvoke/Wallpapers` → `C:/Users/saidkhuja/Pictures/Wallpapers`. Q7 resolved.
- [System tray popout / network text cramming](https://github.com/kho-ja/dotfiles/issues/1): Q8 resolved.
- Preview/vision gap (Q9): out of scope — model cannot read images; describe changes in text instead.
- [FrameDesktops removed, FramePowerMenu moved to top](2026-12-01): FrameDesktops dropped from top (hotkeys were annoying); FramePowerMenu moved from bottom to top. Config updated.
- [Clock → 24h with seconds](2026-12-01): `use24Hour: true`, tick interval changed to 1s, seconds shown in secondary color at smaller size below minutes.
- [FrameVolume/FrameMic devicesOpen binding fixed](2026-12-01): All `parent.parent.devicesOpen` chains replaced with named id (`volumeSheet`, `micSheet`).
- [FrameNetwork binding loop fixed](2026-12-01): Removed `implicitWidth: network.settings.popupWidth` from popout ColumnLayout root — Popout.qml controls sheet width.
- [FramePowerMenu implicitWidth fixed](2026-12-01): `implicitWidth: 180` on `Column` was read-only; dropped — Popout.qml sizes the sheet naturally.
- [Weather location picker](2026-12-01): Temporary `Weather` builtin widget added to bottom of bar. Click it to search for your city → FrameWeather shares the same `locationId: "weather"` key, so it will start working once you pick a location. Remove `Weather` from config after picking.

## Not yet specified

- When / whether to merge `try/yasb3-frame` into `main`. User said "when it becomes good enough we might" — Q2 deferred, not a live ticket yet.
- What replaces `home`, `disk`, `pomodoro`, `todos` in YASB v3 (no v3 equivalents exist). User said "not see that yet" — Q3 deferred, not a live ticket yet.

## Out of scope

- Q9: preview image / vision capability — skipped, never graduates unless destination is redrawn.
