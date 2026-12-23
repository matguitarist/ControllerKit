import CoreGraphics
import Foundation
import SwiftUI
import Testing
@testable import ControllerKit
@testable import ControllerKitUI

struct ControllerFamilyTests {
    @Test(arguments: [
        ("Xbox Wireless Controller", ControllerFamily.xbox),
        ("Amazon Luna Controller", .xbox),
        ("Some Generic Pad", .xbox),
        ("DualSense Wireless Controller", .playStation5),
        ("DUALSHOCK 4 Wireless Controller", .playStation),
        ("Wireless Controller", .playStation),
        ("Pro Controller", .nintendo),
        ("Joy-Con (L/R)", .nintendo),
        ("8BitDo Pro 2", .eightBitDo),
        ("8BitDo SN30 Pro", .eightBitDo),
        ("8BitDo Ultimate Wireless Controller", .eightBitDo),
        ("8BitDo Ultimate Wireless / Pro 2 Wired Controller for Xbox", .xbox),
        ("8BitDo Pro 2 Wired Controller for Xbox", .xbox),
        ("8BitDo Ultimate 2C Wireless Controller for Xbox", .xbox),
        ("Stadia Controller rev. A", .stadia),
    ])
    func detectsFromTheName(name: String, family: ControllerFamily) {
        #expect(ControllerFamily.detect(name: name) == family)
    }

    @Test func detectsFromGameControllersCategory() {
        #expect(ControllerFamily.detect(name: "Controller", category: "DualShock 4") == .playStation)
        #expect(ControllerFamily.detect(name: nil, category: "Switch Pro Controller") == .nintendo)
        #expect(ControllerFamily.detect(name: nil) == .xbox)
    }

    @Test func detectsFromHardwareVIDPID() {
        #expect(ControllerFamily.detect(name: nil, hardware: ControllerHardware(vendorID: 0x054c, productID: 0x09cc)) == .playStation)
        #expect(ControllerFamily.detect(name: nil, hardware: ControllerHardware(vendorID: 0x054c, productID: 0x0ce6)) == .playStation5)
        #expect(ControllerFamily.detect(name: nil, hardware: ControllerHardware(vendorID: 0x054c, productID: 0x0df2)) == .playStation5)
        #expect(ControllerFamily.detect(name: nil, hardware: ControllerHardware(vendorID: 0x054c, productID: 0x1234)) == .playStation)
        #expect(ControllerFamily.detect(name: nil, hardware: ControllerHardware(vendorID: 0x057e, productID: 0x2009)) == .nintendo)
        #expect(ControllerFamily.detect(name: nil, hardware: ControllerHardware(vendorID: 0x045e, productID: 0x0b13)) == .xbox)
        #expect(ControllerFamily.detect(name: nil, hardware: ControllerHardware(vendorID: 0x2dc8, productID: 0x6006)) == .eightBitDo)
        #expect(ControllerFamily.detect(
            name: nil,
            hardware: ControllerHardware(vendorID: 0x2dc8, productID: 0x2002, productName: "8BitDo Pro 2 Wired Controller for Xbox")
        ) == .xbox)
        #expect(ConnectedController(name: nil, hardware: ControllerHardware(vendorID: 0x057e, productID: 0x2009)).family == .nintendo)
    }
}

struct ControllerButtonTests {
    @Test func everySDLSourceComesBackTheSame() {
        for family in [nil] + ControllerFamily.allCases.map(Optional.some) {
            for byLabel in [true, false] {
                for button in ControllerButton.allCases {
                    let source = button.sdlSource(on: family, byLabel: byLabel)
                    #expect(ControllerButton(sdlSource: source, on: family, byLabel: byLabel) == button)
                }
            }
        }
        #expect(ControllerButton(sdlSource: "none") == nil)
        #expect(ControllerButton(sdlSource: "leftx-") == nil)
    }

    @Test func sdlNamesNintendosFaceButtonsByTheirLetter() {
        #expect(ControllerButton(sdlSource: "a", on: .xbox) == .bottom)
        #expect(ControllerButton(sdlSource: "a", on: .nintendo) == .right)
        #expect(ControllerButton(sdlSource: "a", on: .nintendo, byLabel: false) == .bottom)
        for (source, letter) in [("a", "A"), ("b", "B"), ("x", "X"), ("y", "Y")] {
            #expect(ControllerButton(sdlSource: source, on: .nintendo)?.name(on: .nintendo) == letter)
        }
    }

    @Test func buttonsHaveTheNamesPrintedOnThem() {
        #expect(ControllerButton.bottom.name(on: .xbox) == "A")
        #expect(ControllerButton.bottom.name(on: .nintendo) == "B")
        #expect(ControllerButton.l1.name(on: .xbox) == "LB")
        #expect(ControllerButton.l2.name(on: .nintendo) == "ZL")
        #expect(ControllerButton.select.name(on: .playStation5) == "Create")
        for family in [nil] + ControllerFamily.allCases.map(Optional.some) {
            let names = ControllerButton.allCases.map { $0.name(on: family) }
            #expect(Set(names).count == names.count, "two buttons share a name on \(family?.title ?? "any")")
            #expect(!names.contains(""))
        }
    }

    @Test func everySymbolExists() {
        for family in [nil] + ControllerFamily.allCases.map(Optional.some) {
            for button in ControllerButton.allCases {
                let name = button.symbol(on: family)
                #expect(NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil, "no SF Symbol \(name)")
            }
        }
    }
}

struct ControllerIconsTests {
    @Test func everyButtonButTheLogosHasAPicture() throws {
        for family in ControllerFamily.allCases {
            for button in ControllerButton.allCases where button != .home {
                let image = try #require(ControllerIcons.image(for: button, on: family), "no picture: \(family) \(button)")
                #expect(max(image.width, image.height) <= 256)
                #expect(![.none, .noneSkipFirst, .noneSkipLast].contains(image.alphaInfo), "no transparency: \(family) \(button)")
            }
        }
        #expect(ControllerIcons.url(for: .home, on: .nintendo) != nil)
        for family in [ControllerFamily.xbox, .playStation, .playStation5, .stadia] {
            #expect(ControllerIcons.url(for: .home, on: family) == nil)
        }
    }

    @MainActor @Test func noIconIsBlank() throws {
        for family in ControllerFamily.allCases {
            for button in ControllerButton.allCases where ControllerIcons.url(for: button, on: family) != nil {
                let icon = try #require(IconCache.shared.image(button, family, 18))
                let image = try #require(icon.cgImage(forProposedRect: nil, context: nil, hints: nil))
                let bitmap = NSBitmapImageRep(cgImage: image)
                var opaque = 0
                for x in 0..<bitmap.pixelsWide {
                    for y in 0..<bitmap.pixelsHigh where (bitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.5 { opaque += 1 }
                }
                #expect(opaque > 100, "blank: \(family) \(button)")
            }
        }
    }

    @MainActor @Test func iconsAreSizedForAMenu() throws {
        let image = try #require(IconCache.shared.image(.l1, .xbox, 18))
        #expect(image.size == NSSize(width: 18, height: 18))
        #expect(IconCache.shared.image(.home, .xbox, 18) == nil)
    }

    @MainActor @Test func iconsRespectDisplayScale() throws {
        let oneX = try #require(IconCache.shared.image(.l1, .xbox, 18, scale: 1))
        let twoX = try #require(IconCache.shared.image(.l1, .xbox, 18, scale: 2))
        #expect(oneX.size == NSSize(width: 18, height: 18))
        #expect(twoX.size == NSSize(width: 18, height: 18))
        #expect(oneX.cgImage(forProposedRect: nil, context: nil, hints: nil)?.width == 18)
        #expect(twoX.cgImage(forProposedRect: nil, context: nil, hints: nil)?.width == 36)

        let pad1x = try #require(IconCache.shared.controller(.playStation, 16, scale: 1))
        let pad2x = try #require(IconCache.shared.controller(.playStation, 16, scale: 2))
        #expect(pad1x.size == pad2x.size)
        #expect(pad1x.cgImage(forProposedRect: nil, context: nil, hints: nil)?.height == 16)
        #expect(pad2x.cgImage(forProposedRect: nil, context: nil, hints: nil)?.height == 32)
    }
}

struct GamepadButtonTests {
    @Test func aStickReadsAsDirections() {
        #expect(ControllerButton.directions(x: 0.1, y: -0.1).isEmpty)
        #expect(ControllerButton.directions(x: 0, y: 1) == [.dpadUp])
        #expect(ControllerButton.directions(x: -0.7, y: -0.7) == [.dpadLeft, .dpadDown])
    }

    @Test func nintendosFaceButtonsGoByTheirLetter() {
        #expect(ControllerButton.face(symbol: "a.circle", place: .bottom, on: .nintendo) == .right)
        #expect(ControllerButton.face(symbol: "a.circle", place: .right, on: .nintendo) == .right)
        #expect(ControllerButton.face(symbol: "y.circle.fill", place: .top, on: .eightBitDo) == .left)
        #expect(ControllerButton.face(symbol: nil, place: .bottom, on: .nintendo) == .bottom)
        #expect(ControllerButton.face(symbol: "a.circle", place: .bottom, on: .xbox) == .bottom)
        #expect(ControllerButton.face(symbol: "xmark.circle", place: .bottom, on: .playStation) == .bottom)
    }

    @Test func analogTriggerRequiresThreshold() {
        #expect(!ControllerButton.isInputPressed(.l2, value: 0.1, isPressed: true))
        #expect(!ControllerButton.isInputPressed(.r2, value: 0.49, isPressed: true))
        #expect(ControllerButton.isInputPressed(.l2, value: 0.5, isPressed: true))
        #expect(ControllerButton.isInputPressed(.r2, value: 1.0, isPressed: true))
        #expect(!ControllerButton.isInputPressed(.l2, value: 0.24, isPressed: true, triggerThreshold: 0.25))
        #expect(ControllerButton.isInputPressed(.l2, value: 0.25, isPressed: true, triggerThreshold: 0.25))
        #expect(!ControllerButton.isInputPressed(.r2, value: 0.0, isPressed: true, triggerThreshold: 0.0))
        #expect(ControllerButton.isInputPressed(.bottom, value: 0.0, isPressed: true))
        #expect(!ControllerButton.isInputPressed(.bottom, value: 1.0, isPressed: false))
    }
}

struct ControllerMonitorTests {
    @MainActor @Test func aSamplesPressesStayPut() {
        let monitor = ControllerMonitor(sample: [.init(name: "Pro Controller")], pressed: [.right])
        monitor.startWatchingPresses()
        monitor.stopWatchingPresses()
        #expect(monitor.pressed == [.right])
    }

    @MainActor @Test func aSampleStandsInForRealControllers() {
        let monitor = ControllerMonitor(sample: [.init(name: "Pro Controller"), .init(name: "Xbox Wireless Controller")])
        #expect(monitor.current?.family == .nintendo)
        #expect(monitor.controllers.count == 2)
        #expect(ControllerMonitor(sample: []).current == nil)
    }

    @MainActor @Test func triggerThresholdAndIdentifyNoOpSafely() {
        let pad = ConnectedController(name: "Xbox Wireless Controller")
        let monitor = ControllerMonitor(sample: [pad])
        #expect(monitor.triggerThreshold == 0.5)
        monitor.triggerThreshold = 0.25
        #expect(monitor.triggerThreshold == 0.25)
        monitor.identify(pad.id)
        monitor.identify(UUID())
        monitor.identify(pad)
    }
}

struct TranslationTests {
    /// Words spelled the same in both languages.
    private let same: Set<String> = ["Menu", "Plus", "Triangle"]

    // Reads the catalogs themselves: Swift 6.3 on the CI runner copies the .xcstrings as they are, with no fr.lproj.
    @Test(arguments: [("ControllerKit", 20), ("ControllerKitUI", 9)])
    func everyStringHasFrench(target: String, atLeast: Int) throws {
        let sources = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: "Sources/\(target)")
        let catalog = try JSONSerialization.jsonObject(with: Data(contentsOf: sources.appending(path: "Resources/Localizable.xcstrings"))) as? [String: Any]
        let strings = try #require(catalog?["strings"] as? [String: [String: Any]])
        let pattern = try Regex(#"(?:String\(localized: |Text\()"((?:[^"\\]|\\.)*)",\s*bundle: \.module"#)
        var used: Set<String> = []
        for name in try FileManager.default.contentsOfDirectory(atPath: sources.path) where name.hasSuffix(".swift") {
            let text = try String(contentsOf: sources.appending(path: name), encoding: .utf8)
            for match in text.matches(of: pattern) {
                // Every value put in a string here is a whole number.
                used.insert(String(try #require(match.output[1].substring)).replacing(/\\\([^)]*\)/, with: "%lld"))
            }
        }
        #expect(used.count >= atLeast, "found only \(used.count) strings: the pattern no longer matches")
        for key in used {
            let french = (strings[key]?["localizations"] as? [String: Any])?["fr"] as? [String: Any]
            let value = (french?["stringUnit"] as? [String: Any])?["value"] as? String ?? ""
            #expect(!value.isEmpty && (value != key || same.contains(key)), "no French for: \(key)")
        }
    }

    @Test func frenchTranslationsMatchGenderAndKeyCapturePrompt() throws {
        let uiCatalogURL = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: "Sources/ControllerKitUI/Resources/Localizable.xcstrings")
        let catalog = try JSONSerialization.jsonObject(with: Data(contentsOf: uiCatalogURL)) as? [String: Any]
        let strings = try #require(catalog?["strings"] as? [String: [String: Any]])
        func frenchValue(_ key: String) -> String? {
            ((strings[key]?["localizations"] as? [String: Any])?["fr"] as? [String: Any])
                .flatMap { ($0["stringUnit"] as? [String: Any])?["value"] as? String }
        }
        #expect(frenchValue("Not set") == "Non défini")
        #expect(frenchValue("Press a key…") == "Appuyez sur une touche…")
    }
}

struct SeveralControllersTests {
    private let stadia = ConnectedController(name: "Stadia Controller"), pro = ConnectedController(name: "Pro Controller")

    @MainActor @Test func pressesFollowTheControllerUsedLast() {
        let monitor = ControllerMonitor(sample: [stadia, pro])
        monitor.setSamplePresses([.right], on: stadia)
        #expect(monitor.current?.id == stadia.id && monitor.pressed == [.right])
        monitor.setSamplePresses([.bottom], on: pro)
        #expect(monitor.current?.id == pro.id && monitor.pressed == [.bottom])
        #expect(monitor.pressed(on: stadia) == [.right])
        // Letting go isn't using it.
        monitor.setSamplePresses([], on: stadia)
        #expect(monitor.current?.id == pro.id)
    }

    @MainActor @Test func onlyNewPressesAreHeardByTheLastListener() {
        let monitor = ControllerMonitor(sample: [stadia])
        var heard: [ControllerButton] = [], other: [ControllerButton] = []
        monitor.setSamplePresses([.l1], on: stadia)
        monitor.listen("first") { button, _ in other.append(button) }
        monitor.listen("second") { button, _ in heard.append(button) }
        monitor.stopListening("first")
        monitor.setSamplePresses([.l1, .top], on: stadia)
        #expect(heard == [.top] && other.isEmpty)
        monitor.stopListening("second")
        monitor.setSamplePresses([.bottom], on: stadia)
        #expect(heard == [.top])
    }

    @MainActor @Test func chosenIconsChangeTheLookNotTheLayout() {
        let monitor = ControllerMonitor(sample: [ConnectedController(name: "Xbox Wireless Controller")])
        monitor.chosenIcons = .nintendo
        #expect(monitor.iconFamily == .nintendo && monitor.layoutFamily == .xbox)
        monitor.chosenIcons = nil
        #expect(monitor.iconFamily == .xbox)
    }

    @MainActor @Test func playersAreSeatedInOrderAndTradePlaces() {
        let extra = ConnectedController(name: "Third")
        let monitor = ControllerMonitor(sample: [stadia, pro, extra])
        #expect(monitor.controllers.allSatisfy { $0.player == nil })
        monitor.assignPlayers(2)
        #expect(monitor.controllers.map(\.player) == [1, 2, nil])
        monitor.setPlayer(1, for: pro)
        #expect(monitor.controller(forPlayer: 1)?.id == pro.id && monitor.controller(forPlayer: 2)?.id == stadia.id)
        monitor.setPlayer(2, for: extra)
        #expect(monitor.controllers.map(\.player) == [nil, 1, 2])
    }

    @Test func aPlayerKeepsTheirPlaceWhenAnotherDropsOut() {
        let (a, b, c) = (UUID(), UUID(), UUID())
        var slots = PlayerSlots(count: 2)
        slots.update(connected: [a, b, c])
        slots.update(connected: [b, c])
        #expect(slots.player(of: b) == 2 && slots.player(of: c) == 1)
        slots.move(b, to: 5)
        #expect(slots.player(of: b) == 2)
    }

    @Test func batteriesReadAsTheyAre() {
        #expect(ControllerBattery(level: 0, state: .unknown) == nil)
        #expect(ControllerBattery(level: 0.1, state: .discharging)?.isLow == true)
        #expect(ControllerBattery(level: 0.1, state: .charging)?.isLow == false)
        for level in stride(from: 0.0, through: 1, by: 0.1) {
            for charging in [true, false] {
                let symbol = ControllerBattery(level: level, isCharging: charging).symbol
                #expect(NSImage(systemSymbolName: symbol, accessibilityDescription: nil) != nil, "no SF Symbol \(symbol)")
            }
        }
    }

    @Test func aChoiceIsKeptPerModel() throws {
        var mapping = PerController(shared: "shared")
        #expect(mapping[stadia] == "shared" && !mapping.hasOwn(stadia))
        mapping[stadia] = "own"
        mapping[nil] = "new"
        #expect(mapping[stadia] == "own" && mapping[pro] == "new" && mapping.lastUsedValue == "new")
        mapping.use(stadia)
        mapping.use(nil)
        let copy = try JSONDecoder().decode(PerController<String>.self, from: JSONEncoder().encode(mapping))
        #expect(copy == mapping && copy.lastUsedValue == "own")
        #expect(copy[ConnectedController(name: "Stadia Controller")] == "own")

        let file = FileManager.default.temporaryDirectory.appending(path: "PerController-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: file) }
        #expect(PerController<String>.load(from: file) == nil)
        try mapping.save(to: file)
        #expect(PerController<String>.load(from: file) == mapping)
    }

    @MainActor @Test func anAppKeepsItsIconsAndSnapshotsAskForControllers() throws {
        let name = "ControllerKitTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let environment = ["APP_SNAPSHOT": "/tmp/x", "APP_SNAPSHOT_CONTROLLER": "Pro Controller;Stadia Controller", "APP_SNAPSHOT_PRESSED": "right,l1"]
        let monitor = ControllerMonitor.forApp(defaults: defaults, environment: environment)
        #expect(monitor.controllers.count == 2 && monitor.current?.family == .nintendo && monitor.pressed == [.right, .l1])
        #expect(monitor.chosenIcons == nil)
        monitor.chosenIcons = .playStation
        #expect(ControllerMonitor.forApp(defaults: defaults, environment: environment).iconFamily == .playStation)
        #expect(ControllerMonitor.forApp(defaults: nil, environment: environment).chosenIcons == nil)
    }

    @Test func assigningTradesButtons() {
        var keys = ["a": "bottom", "b": "right", "l": "none", "r": "none"]
        keys.trade("right", to: "a", unassigned: "none")
        #expect(keys == ["a": "right", "b": "bottom", "l": "none", "r": "none"])
        keys.trade("none", to: "a", unassigned: "none")
        #expect(keys == ["a": "none", "b": "bottom", "l": "none", "r": "none"])
        keys.trade("bottom", to: "l", unassigned: "none")
        #expect(keys["b"] == "none" && keys["l"] == "bottom")
    }

    @Test func pixelsAreASquareForAGame() throws {
        let pixels = try #require(ControllerIcons.pixels(for: .right, on: .xbox, side: 16))
        #expect(pixels.count == 256 && pixels[0] >> 24 == 0 && pixels.contains { $0 >> 24 == 255 })
        #expect(ControllerIcons.pixels(for: .right, on: .xbox, side: 0) == nil)
        #expect(ControllerIcons.pixels(for: .home, on: .xbox, side: 16) == nil)
    }

    @Test func everyFamilyHasAControllerPictureWithoutALogo() throws {
        for family in ControllerFamily.allCases {
            let image = try #require(ControllerIcons.controllerImage(for: family), "\(family)")
            #expect(image.width > image.height)
        }
        #expect(ControllerIcons.controllerURL(for: .xbox) == ControllerIcons.controllerURL(for: nil))
    }

    @Test func iconsAreWhiteOutlinesForATemplate() throws {
        for family in ControllerFamily.allCases {
            for button in ControllerButton.allCases {
                guard let pixels = ControllerIcons.pixels(for: button, on: family, side: 32) else { continue }
                // Premultiplied: a fully opaque pixel is white when its color is too.
                let colored = pixels.filter { $0 >> 24 == 255 && ($0 & 0xFF) < 0xE0 }
                #expect(colored.isEmpty, "\(family) \(button)")
            }
        }
    }

    @MainActor @Test func keysShowTheMacsSymbols() {
        #expect(KeyCap.label(for: "Left GUI") == "⌘" && KeyCap.label(for: "F5") == "F5" && KeyCap.label(for: "Keypad 7") == "7")
    }
}

struct ButtonLayoutTests {
    @Test func confirmAndBackAreTheTwoLowerFaceButtons() {
        #expect(ButtonLayout.classic.confirm == .bottom)
        #expect(ButtonLayout.classic.back == .right)
        #expect(ButtonLayout.nintendo.confirm == .right)
        #expect(ButtonLayout.nintendo.back == .bottom)
    }

    @Test func nativeFollowsTheConsole() {
        #expect(ButtonLayout.native(for: .nintendo) == .nintendo)
        #expect(ButtonLayout.native(for: .eightBitDo) == .nintendo)
        #expect(ButtonLayout.native(for: .playStation5) == .classic)
        #expect(ButtonLayout.native(for: nil) == .classic)
    }

    @Test func keepsTheRawValuesAppsSaved() {
        #expect(ButtonLayout(rawValue: "classic") == .classic)
        #expect(ButtonLayout(rawValue: "nintendo") == .nintendo)
    }
}
