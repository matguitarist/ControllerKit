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
