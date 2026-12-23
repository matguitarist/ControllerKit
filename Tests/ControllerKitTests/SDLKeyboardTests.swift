import Testing
@testable import ControllerKit

struct SDLKeyboardTests {
    @Test func mapsMacKeyCodesToSDLNamesAndScancodes() {
        #expect(SDLKeyboard.keyName(forMacKeyCode: 0) == "A")
        #expect(SDLKeyboard.scancode(forMacKeyCode: 0) == 4)
        #expect(SDLKeyboard.keyName(forMacKeyCode: 36) == "Return")
        #expect(SDLKeyboard.scancode(forMacKeyCode: 36) == 40)
        #expect(SDLKeyboard.keyName(forMacKeyCode: 49) == "Space")
        #expect(SDLKeyboard.scancode(forMacKeyCode: 49) == 44)
        #expect(SDLKeyboard.keyName(forMacKeyCode: 53) == "Escape")
        #expect(SDLKeyboard.scancode(forMacKeyCode: 53) == 41)
        #expect(SDLKeyboard.keyName(forMacKeyCode: 126) == "Up")
        #expect(SDLKeyboard.scancode(forMacKeyCode: 126) == 82)
        #expect(SDLKeyboard.keyName(forMacKeyCode: 55) == "Left GUI")
        #expect(SDLKeyboard.scancode(forMacKeyCode: 55) == 227)
        #expect(SDLKeyboard.keyName(forMacKeyCode: 113) == "F15")
        #expect(SDLKeyboard.scancode(forMacKeyCode: 113) == 106)
        #expect(SDLKeyboard.keyName(forMacKeyCode: 81) == "Keypad =")
        #expect(SDLKeyboard.scancode(forMacKeyCode: 81) == 103)
    }

    @Test func roundTripsNamesAndScancodes() {
        for macCode in UInt16(0)...UInt16(130) {
            let name = SDLKeyboard.keyName(forMacKeyCode: macCode)
            let scancode = SDLKeyboard.scancode(forMacKeyCode: macCode)
            #expect((name == nil) == (scancode == nil))
            if let name, let scancode {
                #expect(SDLKeyboard.keyName(forScancode: scancode) == name)
                #expect(SDLKeyboard.scancode(forKeyName: name) == scancode)
                #expect(SDLKeyboard.scancode(forKeyName: name.lowercased()) == scancode)
            }
        }
        #expect(SDLKeyboard.keyName(forMacKeyCode: 9999) == nil)
        #expect(SDLKeyboard.scancode(forMacKeyCode: 9999) == nil)
        #expect(SDLKeyboard.keyName(forScancode: -1) == nil)
        #expect(SDLKeyboard.scancode(forKeyName: "NonExistentKey") == nil)
        #expect(SDLKeyboard.modifierKeyCodes == [54, 55, 56, 57, 58, 59, 60, 61, 62])
    }
}
