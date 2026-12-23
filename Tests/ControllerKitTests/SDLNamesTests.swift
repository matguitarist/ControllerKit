import Testing
@testable import ControllerKit

struct SDLNamesTests {
    // Checked against SDL 3.4.22 with the controllers connected over Bluetooth.
    @Test func namesTheControllersLikeSDL() {
        let dualShock = ControllerHardware(vendorID: 0x054c, productID: 0x09cc, transport: .bluetooth,
                                           productName: "DUALSHOCK 4 Wireless Controller")
        let xbox = ControllerHardware(vendorID: 0x045e, productID: 0x0b13, version: 0x0523, transport: .bluetooth,
                                      productName: "Xbox Wireless Controller")
        #expect(dualShock.sdlName == "PS4 Controller")
        #expect(xbox.sdlName == "Xbox Series X Controller")
        #expect(xbox.sdlDeviceID == "0x045e/0x0b13")
    }

    @Test func driversNameTheirOwn() {
        #expect(ControllerHardware(vendorID: 0x054c, productID: 0x0ce6).sdlName == "DualSense Wireless Controller")
        #expect(ControllerHardware(vendorID: 0x054c, productID: 0x0df2).sdlName == "DualSense Edge Wireless Controller")
        #expect(ControllerHardware(vendorID: 0x057e, productID: 0x2009, productName: "Pro Controller").sdlName == "Nintendo Switch Pro Controller")
        #expect(ControllerHardware(vendorID: 0x18d1, productID: 0x9400).sdlName == "Google Stadia Controller")
        #expect(ControllerHardware(vendorID: 0x2dc8, productID: 0x6006).sdlName == "8BitDo Pro 2")
    }

    @Test func unknownControllersKeepTheirOwnNameTidied() {
        let pad = ControllerHardware(vendorID: 0x1234, productID: 0x5678, productName: "  Some  Pad  ", manufacturer: "Unknown Maker")
        #expect(pad.sdlName == "Some Pad")
        #expect(SDLNames.deviceName(vendor: 1, product: 2, manufacturer: "Razer", productName: "Razer Raiju") == "Razer Raiju")
        #expect(SDLNames.deviceName(vendor: 1, product: 2, manufacturer: "HORI CO.,LTD.", productName: "Pad") == "HORI Pad")
        #expect(SDLNames.deviceName(vendor: 0x1234, product: 0x5678, manufacturer: nil, productName: nil) == "0x1234/0x5678")
    }

    @Test func eachControllerGetsItsOwnHardware() {
        let a = ControllerHardware(vendorID: 1, productID: 1, productName: "Pad")
        let b = ControllerHardware(vendorID: 1, productID: 2, productName: "Pad")
        let c = ControllerHardware(vendorID: 2, productID: 1, productName: "Other")
        #expect(ControllerHardware.match(names: ["Pad", "Other", "Pad", "Pad", nil], in: [a, b, c]) == [a, c, b, nil, nil])
    }

    @Test func matchingFallsBackToTrimmedAndCaseInsensitiveWithExactPriority() {
        let exact = ControllerHardware(vendorID: 1, productID: 1, productName: "Pad")
        let lower = ControllerHardware(vendorID: 1, productID: 2, productName: "pad")
        let spaced = ControllerHardware(vendorID: 1, productID: 3, productName: "  DUALSHOCK 4 Wireless Controller ")
        #expect(ControllerHardware.match(names: ["Pad", "pad"], in: [lower, exact]) == [exact, lower])
        #expect(ControllerHardware.match(names: ["dualshock 4 wireless controller"], in: [spaced]) == [spaced])
        #expect(ControllerHardware.match(names: ["   ", ""], in: [ControllerHardware(vendorID: 1, productID: 4, productName: "")]) == [nil, nil])
    }

    @Test func unknownHIDTransportsMapToOther() {
        #expect(ControllerHardware.transport(for: "USB") == .usb)
        #expect(ControllerHardware.transport(for: "Bluetooth") == .bluetooth)
        #expect(ControllerHardware.transport(for: "Bluetooth Low Energy") == .bluetooth)
        #expect(ControllerHardware.transport(for: "2.4G") == .other)
        #expect(ControllerHardware.transport(for: "SPI") == .other)
        #expect(ControllerHardware.transport(for: nil) == .other)
    }

    @Test func sdlSeesOnlyTheControllersGiven() {
        let xbox = ControllerHardware(vendorID: 0x045e, productID: 0x0b13)
        let dualShock = ControllerHardware(vendorID: 0x054c, productID: 0x09cc)
        #expect(ControllerHardware.sdlEnvironment(only: [xbox]) == ["SDL_GAMECONTROLLER_IGNORE_DEVICES_EXCEPT": "0x045e/0x0b13"])
        #expect(ControllerHardware.sdlEnvironment(only: [xbox, dualShock, xbox])["SDL_GAMECONTROLLER_IGNORE_DEVICES_EXCEPT"] == "0x045e/0x0b13,0x054c/0x09cc")
        #expect(ControllerHardware.sdlEnvironment(only: []).isEmpty)
    }

    @Test func aControllerWithoutHardwareGoesByItsName() {
        #expect(ConnectedController(name: "Luna Gamepad").sdlName == "Luna Gamepad")
    }
}
