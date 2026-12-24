//
//  PhoneNumberParser.swift
//  PhoneNumberKit
//
//  Created by Roy Marmelstein on 26/09/2015.
//  Copyright © 2021 Roy Marmelstein. All rights reserved.
//

import Foundation

struct PhoneNumberParser {
    let regex: RegexManager
    let metadata: MetadataManager
}

extension PhoneNumberParser {
    func normalizePhoneNumber(_ number: String) -> String {
        regex.stringByReplacingOccurrences(number, map: PhoneNumberPatterns.allNormalizationMappings)
    }

    func extractCountryCode(
        _ number: String,
        nationalNumber: inout String,
        metadata: MetadataTerritory
    ) throws -> UInt64 {
        guard let internationalPrefix = metadata.internationalPrefix else { return 0 }
        var fullNumber = number
        guard stripInternationalPrefixAndNormalize(&fullNumber, internationalPrefix: internationalPrefix) else {
            return countryCodeWithoutPrefix(fullNumber, nationalNumber: &nationalNumber, metadata: metadata)
        }
        guard fullNumber.count > PhoneNumberConstants.minLengthForNSN else { throw PhoneNumberError.tooShort }
        return extractPotentialCountryCode(fullNumber, nationalNumber: &nationalNumber)
    }

    func countryCodeWithoutPrefix(
        _ fullNumber: String,
        nationalNumber: inout String,
        metadata: MetadataTerritory
    ) -> UInt64 {
        let countryCode = String(metadata.countryCode)
        guard fullNumber.hasPrefix(countryCode),
            let valid = metadata.generalDesc?.nationalNumberPattern,
            let possible = metadata.generalDesc?.possibleNumberPattern
        else { return 0 }
        var potential = String(fullNumber.dropFirst(countryCode.count))
        stripNationalPrefix(&potential, metadata: metadata)
        let isBetter =
            !regex.matchesEntirely(valid, string: fullNumber) && regex.matchesEntirely(valid, string: potential)
        guard isBetter || !regex.matchesEntirely(possible, string: fullNumber) else { return 0 }
        nationalNumber = potential
        return metadata.countryCode
    }

    func extractPotentialCountryCode(_ fullNumber: String, nationalNumber: inout String) -> UInt64 {
        let number = fullNumber as NSString
        guard number.length > 0, number.substring(to: 1) != "0" else { return 0 }
        let start = fullNumber.hasPrefix("+") ? 1 : 0
        guard number.length > start else { return 0 }
        for length in 1...min(number.length - start, PhoneNumberConstants.maxLengthCountryCode) {
            let digits = number.substring(with: NSRange(location: start, length: length))
            if let code = UInt64(digits), metadata.filterTerritories(byCode: code) != nil {
                nationalNumber = number.substring(from: length)
                return code
            }
        }
        return 0
    }

    func checkNumberType(
        _ nationalNumber: String,
        metadata: MetadataTerritory,
        leadingZero: Bool = false
    ) -> PhoneNumberType {
        if leadingZero {
            let type = checkNumberType("0" + nationalNumber, metadata: metadata)
            if type != .unknown { return type }
        }
        guard let general = metadata.generalDesc, general.nationalNumberPattern?.hasValue == true,
            isNumberMatchingDesc(nationalNumber, numberDesc: general)
        else { return .unknown }
        let kinds: [(MetadataPhoneNumberDesc?, PhoneNumberType)] = [
            (metadata.pager, .pager),
            (metadata.premiumRate, .premiumRate),
            (metadata.tollFree, .tollFree),
            (metadata.sharedCost, .sharedCost),
            (metadata.voip, .voip),
            (metadata.personalNumber, .personalNumber),
            (metadata.uan, .uan),
            (metadata.voicemail, .voicemail),
            (metadata.fixedLine, .fixedLine),
            (metadata.mobile, .mobile),
        ]
        let type = kinds.first { isNumberMatchingDesc(nationalNumber, numberDesc: $0.0) }?.1 ?? .unknown
        guard type == .fixedLine, isNumberMatchingDesc(nationalNumber, numberDesc: metadata.mobile) else { return type }
        return .fixedOrMobile
    }

    func isNumberMatchingDesc(_ nationalNumber: String, numberDesc: MetadataPhoneNumberDesc?) -> Bool {
        regex.matchesEntirely(numberDesc?.nationalNumberPattern, string: nationalNumber)
    }

    func stripExtension(_ number: inout String) -> String? {
        guard let extensionRegex = try? regex.regexWithPattern(PhoneNumberPatterns.extnPattern),
            let match = extensionRegex.firstMatch(in: number, range: number.wholeRange)
        else { return nil }
        let range = NSRange(location: match.range.location + 1, length: match.range.length - 1)
        let numberExtension = number.substring(with: range)
        number = number.substring(with: NSRange(location: 0, length: match.range.location))
        return numberExtension
    }

    func stripInternationalPrefixAndNormalize(_ number: inout String, internationalPrefix: String) -> Bool {
        let withoutPlus = number.withoutLeadingPlus
        if withoutPlus != number {
            number = withoutPlus
            return true
        }
        number = normalizePhoneNumber(number)
        guard let match = regex.prefix(internationalPrefix, of: number) else { return false }
        let rest = String(number.dropFirst(match.text.count))
        guard rest.first(where: \.isWholeNumber) != "0" else { return false }
        number = rest
        return true
    }

    func stripNationalPrefix(_ number: inout String, metadata: MetadataTerritory) {
        guard let nationalPrefix = metadata.nationalPrefixForParsing,
            let match = regex.prefix(nationalPrefix, of: number)
        else { return }
        let transformed =
            if let rule = metadata.nationalPrefixTransformRule, match.lastGroup?.hasValue == true {
                regex.replacePrefix(nationalPrefix, of: number, template: rule)
            } else {
                String(number.dropFirst(match.text.count))
            }
        if let valid = metadata.generalDesc?.nationalNumberPattern, valid.hasValue,
            regex.matchesEntirely(valid, string: number), !regex.matchesEntirely(valid, string: transformed)
        {
            return
        }
        number = transformed
    }
}
