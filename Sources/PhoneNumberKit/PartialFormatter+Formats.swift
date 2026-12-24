//
//  PartialFormatter.swift
//  PhoneNumberKit
//
//  Created by Roy Marmelstein on 29/11/2015.
//  Copyright © 2021 Roy Marmelstein. All rights reserved.
//

import Foundation

extension PartialFormatter {
    var usesInternationalFormats: Bool {
        hasInternationalPrefix && currentMetadata?.countryCode != 1
    }

    func formatRule(of format: MetadataPhoneNumberFormat) -> String? {
        if usesInternationalFormats, let intlFormat = format.intlFormat, intlFormat != "NA" { return intlFormat }
        return format.format
    }

    func isFormatEligible(_ format: MetadataPhoneNumberFormat) -> Bool {
        guard let rule = formatRule(of: format) else { return false }
        return regexManager.matchesExist(PhoneNumberPatterns.eligibleAsYouTypePattern, string: rule)
    }

    func leadingDigitsPattern(of format: MetadataPhoneNumberFormat, for rawNumber: String) -> String? {
        guard let patterns = format.leadingDigitsPatterns, !patterns.isEmpty else { return nil }
        guard usesInternationalFormats else { return patterns.last }
        return patterns[min(max(rawNumber.count - Self.minLeadingDigitsLength, 0), patterns.count - 1)]
    }

    func availableFormats(_ rawNumber: String) -> [MetadataPhoneNumberFormat]? {
        guard let metadata = currentMetadata else { return nil }
        let isInternational = usesInternationalFormats
        let formats =
            metadata.numberFormats.isEmpty
            ? metadataManager.mainTerritory(forCode: metadata.countryCode)?.numberFormats ?? [] : metadata.numberFormats
        let eligible = formats.filter { !(isInternational && $0.intlFormat == "NA") && isFormatEligible($0) }
        let possible = eligible.filter { format in
            if let leading = leadingDigitsPattern(of: format, for: rawNumber) {
                return regexManager.prefix(leading, of: rawNumber) != nil
            }
            return regexManager.matchesEntirely(format.pattern, string: rawNumber)
        }
        guard possible.isEmpty else { return possible }
        return isInternational && rawNumber.count >= Self.minLeadingDigitsLength ? nil : eligible
    }

    func applyFormat(_ rawNumber: String, formats: [MetadataPhoneNumberFormat]) -> String? {
        for format in formats {
            guard let pattern = format.pattern, let rule = formatRule(of: format),
                regexManager.matchesEntirely(pattern, string: rawNumber)
            else { continue }
            addSpaceAfterNationalPrefix(of: format)
            return regexManager.replaceAll(pattern, in: rawNumber, template: rule)
        }
        return nil
    }

    func addSpaceAfterNationalPrefix(of format: MetadataPhoneNumberFormat) {
        if format.nationalPrefixFormattingRule?.contains(where: { $0 == "-" || $0 == " " }) == true {
            shouldAddSpaceAfterNationalPrefix = true
        }
    }

    func fillTemplate(_ rawNumber: String, formats: [MetadataPhoneNumberFormat]) -> String {
        for format in formats {
            guard let template = createFormattingTemplate(format, rawNumber: rawNumber) else { continue }
            addSpaceAfterNationalPrefix(of: format)
            return applyFormattingTemplate(template, rawNumber: rawNumber)
        }
        return rawNumber
    }

    func createFormattingTemplate(_ format: MetadataPhoneNumberFormat, rawNumber: String) -> String? {
        guard var pattern = format.pattern, let rule = formatRule(of: format), !pattern.contains("|") else { return nil }
        for part in [PhoneNumberPatterns.characterClassPattern, PhoneNumberPatterns.standaloneDigitPattern] {
            pattern = regexManager.replaceExpression(part, in: pattern, template: #"\\d"#)
        }
        guard let match = regexManager.prefix(pattern, of: PhoneNumberConstants.longPhoneNumber),
            match.text.count >= rawNumber.count
        else { return nil }
        return regexManager.replaceAll(pattern, in: match.text, template: rule)
            .replacing("9", with: PhoneNumberConstants.digitPlaceholder)
    }

    func applyFormattingTemplate(_ template: String, rawNumber: String) -> String {
        guard rawNumber.count > PhoneNumberConstants.minLengthForNSN else { return rawNumber }
        var rest = rawNumber[...]
        var result = ""
        for character in template {
            guard !rest.isEmpty else { break }
            if String(character) == PhoneNumberConstants.digitPlaceholder {
                result.append(rest.removeFirst())
            } else {
                result.append(character)
            }
        }
        return (result + rest).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
