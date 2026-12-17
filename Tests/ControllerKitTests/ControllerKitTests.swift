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
        ("8BitDo Ultimate Wireless / Pro 2 Wired Controller for Xbox", .eightBitDo),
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
}

struct TranslationTests {
    /// Words spelled the same in both languages.
    private let same: Set<String> = ["Menu", "Plus", "Triangle"]

    // Reads the catalog itself: Swift 6.3 on the CI runner copies the .xcstrings as it is, with no fr.lproj.
    @Test func everyStringHasFrench() throws {
        let sources = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: "Sources/ControllerKit")
        let catalog = try JSONSerialization.jsonObject(with: Data(contentsOf: sources.appending(path: "Resources/Localizable.xcstrings"))) as? [String: Any]
        let strings = try #require(catalog?["strings"] as? [String: [String: Any]])
        let pattern = try Regex(#"String\(localized: "((?:[^"\\]|\\.)*)",\s*bundle: \.module"#)
        var used: Set<String> = []
        for name in try FileManager.default.contentsOfDirectory(atPath: sources.path) where name.hasSuffix(".swift") {
            let text = try String(contentsOf: sources.appending(path: name), encoding: .utf8)
            for match in text.matches(of: pattern) { used.insert(String(try #require(match.output[1].substring))) }
        }
        #expect(used.count >= 20, "found only \(used.count) strings: the pattern no longer matches")
        for key in used {
            let french = (strings[key]?["localizations"] as? [String: Any])?["fr"] as? [String: Any]
            let value = (french?["stringUnit"] as? [String: Any])?["value"] as? String ?? ""
            #expect(!value.isEmpty && (value != key || same.contains(key)), "no French for: \(key)")
        }
    }
}
