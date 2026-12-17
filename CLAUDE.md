# ControllerKit

Connected controllers, their buttons' names and icons, for my Mac apps. See README.md.

Shared rules for how every project is laid out and named:
@~/.claude/project-layout.md

- `Sources/ControllerKit` has no SwiftUI; `Sources/ControllerKitUI` has the views.
- `ControllerButton` is by place, never by letter. Only `init(sdlSource:on:)` and `name(on:)` deal in letters.
  Its raw values match Attic's `PhysicalButton`, so saved setups can move over.
- `Icons/` is made by `tools/import-icons.sh`: change the script, never the files. No logo buttons (trademarks),
  no Nintendo art; only art whose license allows it, credited in the README.
- A new family needs its names, symbols, pictures (or a family to borrow them from) and a detection case in the tests.
- Every string has its French in its target's `Resources/Localizable.xcstrings`, checked by a test.
- Check: `swift build && swift test` with no warnings. Check a real controller with `swift run controller-probe`.
  Bug fixes go in `docs/FIXLOG.md`.
- Repo: matguitarist/ControllerKit. Release: tag X.Y.Z and `gh release create`; apps take it `from:` a tag.
