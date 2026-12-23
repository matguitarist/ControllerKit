# Fix log

## 2026-12-17 L1, R1, Options, Share and other icons were blank

Symptom: in the first snapshots, 20 icons had their place and name but no picture, always the same ones.
Cause: ImageMagick saves a picture with no color as grayscale, sips made a grayscale HEIC of it, and macOS draws that
one with transparency as blank.
Fix: `tools/import-icons.sh` writes PNG32, so every HEIC is RGB. `noIconIsBlank` counts each icon's opaque pixels.
Rule: check that a converted picture draws something, not only that it opens and has transparency.

## 2026-12-17 A Switch controller's buttons had the wrong name in the launchers

Symptom: none reported; found reading SDL's source. Settings › Controls called SDL's "a" Bottom Button on every
controller, but on a Switch Pro Controller "a" is the A on the right.
Cause: SDL2 names face buttons by letter on Nintendo's layout (SDL_HINT_GAMECONTROLLER_USE_BUTTON_LABELS is on by
default, SDL_hidapi_switch.c), and the launchers start the game without changing it.
Fix: `ControllerButton(sdlSource:on:)` swaps A and B, X and Y for the Nintendo and 8BitDo families.
Not checked yet with a real controller.
Rule: an SDL button name means a place only once you know the controller's family.

## 2026-12-23 Monitor isolation crash, analog trigger drift, HID enumeration, and 8BitDo Xbox layout

Symptom:
- `ControllerMonitor` called `MainActor.assumeIsolated` directly in timer/gamepad callbacks and never cleaned up `batteryTimer` or `valueChangedHandler` on `deinit`.
- Analog triggers (`l2`/`r2`) reported phantom presses from small resting drift (`isPressed` becomes true at `value > 0`).
- `ControllerButtonPicker` stayed stuck in listening mode when the controller disconnected or a menu item was picked, and had no Escape cancel.
- `ControllerHardware.connected()` called `IOHIDManagerCopyDevices` without opening the manager and dropped unknown `kIOHIDTransportKey` devices (such as 2.4 GHz dongles).
- 8BitDo Xbox-edition controllers (`"for Xbox"`) were classified as `.eightBitDo`, inverting A/B and X/Y.
- `"Not set"` in French was `"Aucune"` instead of masculine `"Non défini"`.

Fix:
- Set `pad.handlerQueue = .main`, guard `MainActor` dispatch safely, clean up timers/handlers/observers in `stopWatchingPresses()` and `deinit`, cache per-pad inputs on connect, and refresh only batteries on the 60s timer.
- Gate `l2`/`r2` on `value >= triggerThreshold` (default `0.5`, configurable on `ControllerMonitor`).
- Reset `ControllerButtonPicker` on disconnect, menu selection, and Escape via `LocalKeyMonitor`.
- Open/close `IOHIDManager`, map unknown transports to `.other`, add trimmed/case-insensitive fallback in `match(names:in:)`, and use VID/PID + `"xbox"` detection in `ControllerFamily.detect`.

Rule: Never assume main-actor isolation in framework callbacks; open HID managers before querying devices; check `"xbox"` before defaulting a brand to Nintendo layout.
