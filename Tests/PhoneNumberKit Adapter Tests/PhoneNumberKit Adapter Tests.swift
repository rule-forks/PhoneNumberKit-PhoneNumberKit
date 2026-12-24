import Foundation
import PhoneNumberKit
import Testing

@Suite struct `PhoneNumberKit Adapter Tests` {
    static func territory(general: String, mobile: String, rest: String = "") -> PhoneNumberUtility {
        let json = """
            {"phoneNumberMetadata": {"territories": {"territory": [{"id": "ZZ", "countryCode": "999", "internationalPrefix": "00",
            "nationalPrefix": "0", "generalDesc": {"nationalNumberPattern": "\(general)"},
            "mobile": {"possibleLengths": {"national": "[6-7]"}, "exampleNumber": "712345", "nationalNumberPattern": "\(mobile)"}\(rest)}]}}}
            """
        return PhoneNumberUtility { Data(json.utf8) }
    }

    @Test func `a pattern of a user's own metadata may use what only a full regular expression has`() throws {
        let utility = Self.territory(general: "(?!70)7[0-9]+", mobile: "7(?=[1-9])[0-9]{5}")
        #expect(utility.allCountries() == ["ZZ"])
        #expect(try utility.parse("0712345", withRegion: "zz").nationalNumber == 712345)
        #expect(!utility.isValidPhoneNumber("0702345", withRegion: "ZZ"))
        #expect(utility.possiblePhoneNumberLengths(forCountry: "ZZ", phoneNumberType: .mobile, lengthType: .national) == [6, 7])
    }

    @Test func `a format of a user's own metadata is applied`() throws {
        let format = """
            , "availableFormats": {"numberFormat": {"pattern": "(\\\\d{2})(\\\\d{4,5})", "leadingDigits": "7",
            "nationalPrefixFormattingRule": "($NP$FG)", "format": "$1 $2"}}
            """
        let utility = Self.territory(general: "7\\\\d{5,6}", mobile: "7\\\\d{5,6}", rest: format)
        let number = try utility.parse("+999 712345", withRegion: "ZZ")
        #expect(utility.format(number, toType: .national) == "(071) 2345")
        #expect(utility.format(number, toType: .international) == "+999 71 2345")
    }

    @Test func `metadata that cannot be read leaves no territories`() {
        #expect(PhoneNumberUtility { nil }.allCountries().isEmpty)
        #expect(PhoneNumberUtility { Data("{}".utf8) }.allCountries().isEmpty)
        #expect(throws: PhoneNumberError.invalidCountryCode) {
            try PhoneNumberUtility { nil }.parse("0612345678", withRegion: "NL")
        }
    }

    @Test func `metadata with a country code that is no number leaves no territories`() {
        let json = #"{"phoneNumberMetadata": {"territories": {"territory": [{"id": "ZZ", "countryCode": "x"}]}}}"#
        #expect(PhoneNumberUtility { Data(json.utf8) }.allCountries().isEmpty)
    }

    @Test func `the national prefix pattern of the metadata keeps its doubled backslash`() {
        let utility = PhoneNumberUtility()
        #expect(utility.metadata(for: "AG")?.nationalPrefixForParsing == #"([457]\\d{6})$|1"#)
        #expect(!utility.isValidPhoneNumber("4641234", withRegion: "AG"))
        #expect(utility.isValidPhoneNumber("12684641234", withRegion: "AG"))
    }

    @Test func `invisible characters in a typed number are accepted`() throws {
        let number = try PhoneNumberUtility().parse("+31\u{200B}6\u{AD}12\u{2060}34\u{3000}5678", withRegion: "US")
        #expect(number.nationalNumber == 612_345_678)
        #expect(number.type == .mobile)
        #expect(number.regionID == "NL")
    }

    @Test func `a coder hands back the strategy and the utility it was given`() throws {
        let utility = PhoneNumberUtility()
        let encoder = JSONEncoder()
        #expect(encoder.phoneNumberEncodingStrategy == .properties)
        encoder.phoneNumberEncodingStrategy = .e164
        encoder.phoneNumberUtility = { utility }
        #expect(encoder.phoneNumberEncodingStrategy == .e164)
        #expect(encoder.phoneNumberUtility() === utility)
        let decoder = JSONDecoder()
        decoder.userInfo[.phoneNumberDecodingStrategy] = PhoneNumberDecodingStrategy.e164
        let data = try encoder.encode([try utility.parse("0612345678", withRegion: "NL")])
        #expect(String(decoding: data, as: UTF8.self) == #"["+31612345678"]"#)
        #expect(try decoder.decode([PhoneNumber].self, from: data).first?.nationalNumber == 612_345_678)
    }

    @Test func `one utility parses on several threads at once`() async {
        let count = await withTaskGroup(of: Int.self) { group in
            nonisolated(unsafe) let utility = PhoneNumberUtility()
            for region in ["NL", "DE", "US", "BR", "JP", "IT", "FR", "GB"] {
                group.addTask {
                    utility.allCountries().count { country in
                        utility.getExampleNumber(forCountry: country) != nil && !region.isEmpty
                    }
                }
            }
            return await group.reduce(into: Set<Int>()) { $0.insert($1) }.count
        }
        #expect(count == 1)
    }
}
