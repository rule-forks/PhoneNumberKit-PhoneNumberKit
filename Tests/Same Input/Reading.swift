import Foundation
import PhoneNumberKit

/// An error as text: the numbers of an ambiguous one come in no order of their own.
struct Told: Error, CustomStringConvertible {
    let description: String

    init(_ error: any Error) {
        if case PhoneNumberError.ambiguousNumber(let numbers) = error {
            description = "ambiguousNumber " + numbers.map(Reading.fields).sorted().joined(separator: " | ")
        } else {
            description = "\(error): \(error.localizedDescription)"
        }
    }
}

enum Reading {
    nonisolated(unsafe) static let utility = PhoneNumberUtility()

    static func fields(_ number: PhoneNumber) -> String {
        "numberString \(number.numberString.debugDescription), countryCode \(number.countryCode), leadingZero "
            + "\(number.leadingZero), nationalNumber \(number.nationalNumber), extension "
            + "\(number.numberExtension?.debugDescription ?? "none"), type \(number.type), region \(number.regionID ?? "none")"
    }

    static func all(_ number: PhoneNumber) -> String {
        var lines = [fields(number)]
        lines.append("region code \(utility.getRegionCode(of: number) ?? "none"), url \(number.url?.absoluteString ?? "none")")
        for format in [PhoneNumberFormat.e164, .international, .national] {
            lines.append("\(format): \(utility.format(number, toType: format).debugDescription)")
            lines.append("\(format) without prefix: \(utility.format(number, toType: format, withPrefix: false).debugDescription)")
        }
        return lines.joined(separator: "\n")
    }

    static func parsed(_ input: Input, ignoreType: Bool = false, ignorePrefixValidation: Bool = false) throws -> String {
        do {
            return all(
                try utility.parse(
                    input.text,
                    withRegion: input.region,
                    ignoreType: ignoreType,
                    ignorePrefixValidation: ignorePrefixValidation
                )
            )
        } catch {
            throw Told(error)
        }
    }

    static func several(_ input: Input) -> String {
        let texts = [input.text, "+" + input.text, String(input.text.dropLast())]
        let numbers = utility.parse(texts, withRegion: input.region, shouldReturnFailedEmptyNumbers: true)
        let valid = texts.map { utility.isValidPhoneNumber($0, withRegion: input.region) }
        return "valid \(valid)\n" + numbers.map(fields).joined(separator: "\n")
    }

    static func typed(_ input: Input) -> String {
        let formatter = PartialFormatter(
            utility: utility,
            defaultRegion: input.region,
            withPrefix: input.withPrefix,
            maxDigits: input.maxDigits,
            ignoreIntlNumbers: input.ignoreIntlNumbers
        )
        var lines: [String] = []
        var typed = String.UnicodeScalarView()
        for scalar in input.text.unicodeScalars.prefix(40) {
            typed.append(scalar)
            lines.append("\(formatter.formatPartial(String(typed)).debugDescription) \(formatter.currentRegion)")
        }
        lines.append("whole \(formatter.formatPartial(input.text).debugDescription) \(formatter.currentRegion)")
        lines.append("national number \(formatter.nationalNumber(from: input.text).debugDescription) \(formatter.currentRegion)")
        return lines.joined(separator: "\n")
    }

    static func coded(_ input: Input) throws -> String {
        do {
            let number = try utility.parse(input.text, withRegion: input.region)
            var lines: [String] = []
            for properties in [true, false] {
                let encoder = JSONEncoder()
                encoder.outputFormatting = .sortedKeys
                encoder.phoneNumberEncodingStrategy = properties ? .properties : .e164
                encoder.phoneNumberUtility = { utility }
                let data = try encoder.encode([number])
                lines.append(String(decoding: data, as: UTF8.self))
                let decoder = JSONDecoder()
                decoder.phoneNumberDecodingStrategy = properties ? .properties : .e164
                decoder.phoneNumberUtility = { utility }
                do {
                    lines.append(try decoder.decode([PhoneNumber].self, from: data).map(fields).joined())
                } catch let error as PhoneNumberError {
                    lines.append(Told(error).description)
                }
            }
            return lines.joined(separator: "\n")
        } catch {
            throw Told(error)
        }
    }

    static func region(_ input: Input) -> String {
        let region = input.region
        let code = utility.countryCode(for: region)
        let main = code.flatMap { utility.mainCountry(forCode: $0) } ?? "none"
        var lines = [
            "code \(code.map(String.init) ?? "none"), leading digits \(utility.leadingDigits(for: region) ?? "none")",
            "main \(main), countries \(code.flatMap { utility.countries(withCode: $0) } ?? [])",
        ]
        let types: [PhoneNumberType] = [
            .fixedLine, .mobile, .fixedOrMobile, .pager, .personalNumber, .premiumRate, .sharedCost, .tollFree,
            .voicemail, .voip, .uan, .unknown,
        ]
        let type = types[input.text.utf8.count % types.count]
        let national = utility.possiblePhoneNumberLengths(forCountry: region, phoneNumberType: type, lengthType: .national)
        let local = utility.possiblePhoneNumberLengths(forCountry: region, phoneNumberType: type, lengthType: .localOnly)
        lines.append("\(type): lengths \(national), local \(local)")
        lines.append("example \(utility.getFormattedExampleNumber(forCountry: region, ofType: type) ?? "none")")
        return lines.joined(separator: "\n")
    }

    static func field(_ input: Input) -> String {
        #if canImport(ObjectiveC)
            let formatter = PhoneNumberFormatter(utility: utility, defaultRegion: input.region, withPrefix: input.withPrefix)
            var lines = [formatter.string(for: input.text) ?? "none", formatter.currentRegion]
            if let number = try? utility.parse(input.text, withRegion: input.region) {
                lines.append(formatter.string(for: number) ?? "none")
            }
            return lines.joined(separator: "\n")
        #else
            return "Apple platforms only"
        #endif
    }
}
