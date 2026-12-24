//
//  Formatter.swift
//  PhoneNumberKit
//
//  Created by Roy Marmelstein on 03/11/2015.
//  Copyright © 2021 Roy Marmelstein. All rights reserved.
//

import Foundation

struct Formatter {
    let regexManager: RegexManager
}

extension Formatter {
    func format(phoneNumber: PhoneNumber, formatType: PhoneNumberFormat, regionMetadata: MetadataTerritory?) -> String {
        let nationalNumber = phoneNumber.adjustedNationalNumber()
        guard let regionMetadata else { return nationalNumber }
        let formatted = formatNationalNumber(nationalNumber, regionMetadata: regionMetadata, formatType: formatType)
        guard let numberExtension = phoneNumber.numberExtension else { return formatted }
        return formatted + (regionMetadata.preferredExtnPrefix ?? PhoneNumberConstants.defaultExtnPrefix) + numberExtension
    }

    func formatNationalNumber(
        _ nationalNumber: String,
        regionMetadata: MetadataTerritory,
        formatType: PhoneNumberFormat
    ) -> String {
        let selected = regionMetadata.numberFormats.first { format in
            if let leading = format.leadingDigitsPatterns?.last, regexManager.prefix(leading, of: nationalNumber) == nil {
                return false
            }
            return regexManager.matchesEntirely(format.pattern, string: nationalNumber)
        }
        guard let selected, let pattern = selected.pattern,
            let rule = formatType == .international ? selected.intlFormat ?? selected.format : selected.format
        else { return nationalNumber }
        let template = formatType == .national ? prefixed(rule, by: selected, in: regionMetadata) : rule
        return regexManager.replaceAll(pattern, in: nationalNumber, template: template)
    }

    func prefixed(_ rule: String, by format: MetadataPhoneNumberFormat, in regionMetadata: MetadataTerritory) -> String {
        guard let prefixRule = format.nationalPrefixFormattingRule, let nationalPrefix = regionMetadata.nationalPrefix else {
            return rule
        }
        let filled = prefixRule.replacing("$NP", with: nationalPrefix).replacing("$FG", with: "$1")
        guard filled.hasValue, let group = rule.firstRange(of: /\$[0-9]/) else { return rule }
        return rule.replacingCharacters(in: group, with: filled.replacing("$1", with: rule[group]))
    }
}

extension PhoneNumber {
    public func adjustedNationalNumber() -> String {
        leadingZero ? "0" + String(nationalNumber) : String(nationalNumber)
    }
}
