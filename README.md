# ControllerKit

Game controllers in my Mac apps: which one is connected, what its buttons are called, and what they look like.

- **ControllerButton**: a button by where it sits (`bottom`, `l1`, `dpadUp`…), the same on every controller. Reads and
  writes SDL2's names (`init(sdlSource:on:)`, `sdlSource(on:)`).
- **ControllerFamily**: Xbox, PlayStation 4 and 5, Nintendo Switch, Stadia, 8BitDo, guessed from the controller's name.
- **Names**: `button.name(on: family)` gives what's printed on it ("Cross", "LB", "ZL"), or where it sits ("Bottom
  Button") without a family. English and French.
- **ControllerIcons**: 67 pictures (256 px HEIC with transparency, about 700 KB in all), white outlines with an even
  edge that `ControllerButtonIcon` draws as a template, in the text's color, and an SF Symbol for every button
  (`button.symbol(on:)`) when there's no picture. `controllerImage(for:)` is the controller itself, for lists: the
  DualShock 4, the Switch Pro Controller, or a generic one (Xbox's carries its logo).
- **ControllerMonitor**: the connected controllers, with their batteries, and the one used last, observable. One per
  app. `init(sample:)` for previews and tests.
  - Between `startWatchingPresses()` and `stopWatchingPresses()`: `pressed` and `leftStick` for the controller in
    use, `pressed(on:)` for any. `listen(_:_:)` hears each new press.
  - `assignPlayers(2)` numbers the controllers in the order they connect and lights their player lights;
    `setPlayer(_:for:)` trades places. This is the app's own numbering: a game or an emulator has its own, so an app
    that starts one must pass the order on.
  - `chosenIcons` shows another family's icons, for a controller that passes for another. Use `iconFamily` for names
    and icons, `layoutFamily` to read SDL's names.
- **ButtonLayout**: which face button confirms and which goes back, `classic` (Xbox, PlayStation) or `nintendo`;
  `native(for:)` gives a family's own.
- **ControllerHardware**: a controller's vendor and product IDs and how it's connected, read from macOS's HID
  registry (no permission needed); `ConnectedController.hardware` has it. `sdlName` is the name SDL 3 gives it
  ("PS4 Controller" for what macOS calls "DUALSHOCK 4 Wireless Controller"), which Dolphin and other SDL programs
  save in their bindings; `sdlDeviceID` is the "0x045e/0x0b13" SDL's ignore-devices hints take, and
  `sdlEnvironment(only:)` makes an SDL program see only the controllers given, so the one in use is its first.
  `tools/import-sdl-names.py` makes SDL's list of known controllers again from its source.
- **PerController**: a value for each controller model, with a shared one for the rest, Codable. `trade(_:to:)` on a
  dictionary assigns a button and gives the old one to whoever had it.
- **For a game's own drawing**: `ControllerIcons.pixels(for:on:side:)` gives an icon at an exact size, as
  premultiplied 0xAARRGGBB.
- **ControllerKitUI** (a second library): `ControllerButtonIcon` and `ControllerButtonLabel`; `ControllerPicture`;
  `ControllerButtonPicker` (click it and press a button, or use its menu); `ConnectedControllersList` (name, battery,
  player); `ControllerIconsPicker`; `pressedHighlight(_:accent:)`; `KeyCap`, a Mac key drawn to match the icons.
- **Settings › Controls, the same everywhere**: `ControllersSection` (what's connected, the button icons) comes
  first, then `ButtonMappingSection` (the game's buttons with the key and controller button for each, player tabs,
  Swap at the bottom left and Restore Defaults at the bottom right), then the app's own options.
  `ControllerButtonPicker(…, source:)` takes presses from an app that reads its controllers itself
  (`ControllerPressSource`).
- **controller-probe**: `swift run controller-probe` prints what macOS says about a controller and each press.

```swift
@State private var controllers = ControllerMonitor()

let family = controllers.current?.family
if let button = ControllerButton(sdlSource: "a", on: family) {
    ControllerButtonLabel(button, on: family)   // Xbox: A, at the bottom. Switch: A, on the right.
}
```

macOS 14 or later.

## Add it to an app

SwiftPM (`Package.swift`):

```swift
.package(url: "https://github.com/matguitarist/ControllerKit", from: "0.9.0"),
// core target (no SwiftUI):
.product(name: "ControllerKit", package: "ControllerKit"),
// app target (SwiftUI):
.product(name: "ControllerKitUI", package: "ControllerKit"),
```

## SDL and Nintendo's layout

SDL2 names the face buttons of a Switch controller by their letter, not their place: `a` is the A on the right, where
Xbox has B. `init(sdlSource:on:)` follows that. Pass `byLabel: false` for a program that sets
`SDL_GAMECONTROLLER_USE_BUTTON_LABELS` to 0.

## Icons

From [Universal Dynamic Input](https://github.com/Venomalia/UniversalDynamicInput) by Venomalia, released under CC0 1.0,
at commit 72e77b5, its Simple-Default style: the default style's white edge is thick along the bottom and thin at the
top, so on a dark background its black buttons looked cut off. The DualSense's Create and Options are our own drawings
in the same style. The logo buttons (Xbox,
PS, Stadia) are trademarks and aren't included. `tools/import-icons.sh <checkout>` makes them again.

Please credit Venomalia in your app's About: `ControllerIcons.creditName`, `creditURL` and `creditLicense`.

## SDL's names

`SDLControllerList.swift` and the naming rules come from [SDL](https://github.com/libsdl-org/SDL) 3.4
(`src/joystick/controller_list.h`, `SDL_CreateDeviceName` and its controller drivers), under the zlib license.

## License

MIT for the code. The icons are CC0 1.0.
