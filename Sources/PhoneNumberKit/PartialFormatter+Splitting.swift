//
//  PartialFormatter.swift
//  PhoneNumberKit
//
//  Created by Roy Marmelstein on 29/11/2015.
//  Copyright © 2021 Roy Marmelstein. All rights reserved.
//

extension PartialFormatter {
    func isValidRawNumber(_ rawNumber: String) -> Bool {
        guard rawNumber.count <= PhoneNumberConstants.maxInputStringLength else { return false }
        return regexManager.matchesExist(PhoneNumberPatterns.validPartialPattern, string: rawNumber)
            && regexManager.matchesExist("^(?:\(PhoneNumberPatterns.validStartPattern))", string: rawNumber)
    }

    func splitNumberAndPausesOrWaits(_ rawNumber: String) -> (number: String, pausesOrWaits: String) {
        guard let start = rawNumber.firstIndex(where: { $0 == "," || $0 == ";" }) else { return (rawNumber, "") }
        return (String(rawNumber[..<start]), String(rawNumber[start...]))
    }

    func splitNationalNumber(from rawNumber: String) -> (nationalNumber: String, digitsToFormat: String) {
        guard rawNumber.count <= PhoneNumberConstants.maxInputStringLength else { return (rawNumber, rawNumber) }
        let withoutPrefix = extractIDD(rawNumber)
        hasInternationalPrefix = withoutPrefix != rawNumber
        var digitsToFormat = parser.normalizePhoneNumber(withoutPrefix)
        if !prefixBeforeNationalNumber.isEmpty { digitsToFormat = extractCountryCallingCode(digitsToFormat) }

        var nationalNumber: String
        if hasInternationalPrefix {
            nationalNumber = removeNationalPrefixAfterCountryCode(digitsToFormat)
        } else {
            digitsToFormat = extractNationalPrefix(digitsToFormat)
            nationalNumber = digitsToFormat
        }
        if let maxDigits, nationalNumber.count > maxDigits {
            let extra = nationalNumber.count - maxDigits
            nationalNumber = String(nationalNumber.dropLast(extra))
            digitsToFormat = String(digitsToFormat.dropLast(extra))
        }
        return (nationalNumber, digitsToFormat)
    }

    func extractIDD(_ rawNumber: String) -> String {
        guard let internationalPrefix = currentMetadata?.internationalPrefix else { return rawNumber }
        let prefix = rawNumber.utf8.first == UInt8(ascii: "+") ? "+" : regexManager.prefix(internationalPrefix, of: rawNumber)?.text
        guard let prefix else { return rawNumber }
        prefixBeforeNationalNumber = String(rawNumber.prefix(prefix.count))
        return String(rawNumber.dropFirst(prefix.count))
    }

    func isNanpaNumberWithNationalPrefix(_ rawNumber: String) -> Bool {
        guard currentMetadata?.countryCode == 1, rawNumber.count > 3, rawNumber.first == "1" else { return false }
        let second = rawNumber.dropFirst().first
        return second != "0" && second != "1"
    }

    func extractNationalPrefix(_ rawNumber: String) -> String {
        if isNanpaNumberWithNationalPrefix(rawNumber) {
            prefixBeforeNationalNumber += "1 "
            return String(rawNumber.dropFirst())
        }
        guard let nationalPrefix = currentMetadata?.nationalPrefixForParsing,
            let match = regexManager.prefix(nationalPrefix, of: rawNumber)
        else { return rawNumber }
        prefixBeforeNationalNumber += match.text
        return String(rawNumber.dropFirst(match.text.count))
    }

    func removeNationalPrefixAfterCountryCode(_ rawNumber: String) -> String {
        guard let nationalPrefix = currentMetadata?.nationalPrefixForParsing,
            let general = currentMetadata?.generalDesc?.nationalNumberPattern,
            let match = regexManager.prefix(nationalPrefix, of: rawNumber), !match.text.isEmpty
        else { return rawNumber }
        let rest = String(rawNumber.dropFirst(match.text.count))
        let limit = maxDigits ?? Int.max
        guard !regexManager.matchesEntirely(general, string: String(rawNumber.prefix(limit))),
            regexManager.matchesEntirely(general, string: String(rest.prefix(limit)))
        else { return rawNumber }
        return rest
    }

    func extractCountryCallingCode(_ rawNumber: String) -> String {
        guard !rawNumber.isEmpty else { return rawNumber }
        if prefixBeforeNationalNumber.first != "+" {
            prefixBeforeNationalNumber += PhoneNumberConstants.separatorBeforeNationalNumber
        }
        var rest = rawNumber
        let countryCode = parser.extractPotentialCountryCode(rawNumber, nationalNumber: &rest)
        guard countryCode != 0 else { return rawNumber }
        currentMetadata = metadataManager.mainTerritory(forCode: countryCode)
        prefixBeforeNationalNumber += "\(countryCode) "
        return rest
    }
}
