#if canImport(ObjectiveC)
    import Foundation
    import PhoneNumberKit
    import Testing

    @Suite struct `PhoneNumberFormatter Tests` {
        let formatter = PhoneNumberFormatter(defaultRegion: "NL")

        func edit(_ original: String, _ selection: NSRange, to typed: String, cursor: Int) -> (Bool, String, NSRange) {
            var text = typed as NSString
            var range = NSRange(location: cursor, length: 0)
            let isValid = formatter.isPartialStringValid(
                &text,
                proposedSelectedRange: &range,
                originalString: original,
                originalSelectedRange: selection,
                errorDescription: nil
            )
            return (isValid, text as String, range)
        }

        @Test func `a text and a number are both written`() throws {
            let number = try formatter.utility.parse("0612345678", withRegion: "NL")
            #expect(formatter.string(for: "0612345678") == "06 12345678")
            #expect(formatter.string(for: number) == "+31 6 12345678")
            formatter.withPrefix = false
            #expect(formatter.string(for: number) == "06 12345678")
            #expect(formatter.string(for: 6) == nil)
        }

        @Test func `a digit typed at the end keeps the cursor at the end`() {
            let result = edit("06123", NSRange(location: 5, length: 0), to: "061234", cursor: 6)
            #expect(result == (false, "06 1234", NSRange(location: 7, length: 0)))
        }

        @Test func `a digit typed in the middle keeps the cursor before the digit that followed it`() {
            let result = edit("061234", NSRange(location: 2, length: 0), to: "0651234", cursor: 3)
            #expect(result == (false, "06 51234", NSRange(location: 4, length: 0)))
        }

        @Test func `a space may be typed and deleted`() {
            #expect(edit("06123", NSRange(location: 2, length: 0), to: "06 123", cursor: 3).0)
            #expect(edit("06 123", NSRange(location: 2, length: 1), to: "06123", cursor: 2).0)
        }

        @Test func `an object is a number only when asked for`() {
            var object: AnyObject?
            #expect(formatter.getObjectValue(&object, for: "+31612345678", errorDescription: nil))
            #expect(object as? String == "+31612345678")
            formatter.generatesPhoneNumber = true
            #expect(formatter.getObjectValue(&object, for: "+31612345678", errorDescription: nil))
            #expect((object as? PhoneNumber)?.nationalNumber == 612_345_678)
            var message: NSString?
            #expect(!formatter.getObjectValue(&object, for: "nothing", errorDescription: &message))
            #expect(message == "The number provided is invalid.")
        }
    }
#endif
