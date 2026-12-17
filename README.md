# ControllerKit

Game controllers in my Mac apps: which one is connected, what its buttons are called, and what they look like.

- **ControllerButton**: a button by where it sits (`bottom`, `l1`, `dpadUp`…), the same on every controller. Reads and
  writes SDL2's names (`init(sdlSource:on:)`, `sdlSource(on:)`).
- **ControllerFamily**: Xbox, PlayStation 4 and 5, Nintendo Switch, Stadia, 8BitDo, guessed from the controller's name.
- **Names**: `button.name(on: family)` gives what's printed on it ("Cross", "LB", "ZL"), or where it sits ("Bottom
  Button") without a family. English and French.
- **ControllerIcons**: 67 pictures (256 px HEIC with transparency, about 600 KB in all), and an SF Symbol for every
  button (`button.symbol(on:)`) when there's no picture.
- **ControllerMonitor**: the connected controllers and the one in use, observable. `init(sample:)` for previews.
  Between `startWatchingPresses()` and `stopWatchingPresses()`, `pressed` has the buttons held down and
  `leftStick` the directions the stick is pushed.
- **ControllerKitUI** (a second library): `ControllerButtonIcon` and `ControllerButtonLabel`.
- **controller-probe**: `swift run controller-probe` prints what macOS says about a controller and each press.

```swift
@State private var controllers = ControllerMonitor()

let family = controllers.current?.family
if let button = ControllerButton(sdlSource: "a", on: family) {
    ControllerButtonLabel(button, on: family)   // Xbox: A, at the bottom. Switch: A, on the right.
}
```

macOS 14 or later.

## SDL and Nintendo's layout

SDL2 names the face buttons of a Switch controller by their letter, not their place: `a` is the A on the right, where
Xbox has B. `init(sdlSource:on:)` follows that. Pass `byLabel: false` for a program that sets
`SDL_GAMECONTROLLER_USE_BUTTON_LABELS` to 0.

## Icons

From [Universal Dynamic Input](https://github.com/Venomalia/UniversalDynamicInput) by Venomalia, released under CC0 1.0,
at commit 72e77b5. The DualSense's Create and Options are our own drawings in the same style. The logo buttons (Xbox,
PS, Stadia) are trademarks and aren't included. `tools/import-icons.sh <checkout>` makes them again.

Please credit Venomalia in your app's About: `ControllerIcons.creditName`, `creditURL` and `creditLicense`.

## License

MIT for the code. The icons are CC0 1.0.
