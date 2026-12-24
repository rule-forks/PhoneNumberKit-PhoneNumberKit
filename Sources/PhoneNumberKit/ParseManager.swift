//
//  ParseManager.swift
//  PhoneNumberKit
//
//  Created by Roy Marmelstein on 01/11/2015.
//  Copyright © 2021 Roy Marmelstein. All rights reserved.
//

import Foundation

struct ParseManager {
    let metadataManager: MetadataManager
    let parser: PhoneNumberParser
    let regexManager: RegexManager

    init(metadataManager: MetadataManager, regexManager: RegexManager) {
        self.metadataManager = metadataManager
        self.parser = PhoneNumberParser(regex: regexManager, metadata: metadataManager)
        self.regexManager = regexManager
    }
}

extension ParseManager {
    struct Attempt {
        var nationalNumber: String
        var countryCode: UInt64
        var numberString: String
        var numberExtension: String?
        var ignoreType: Bool
        var ignorePrefixValidation: Bool
    }

    func parse(
        _ numberString: String,
        withRegion region: String,
        ignoreType: Bool,
        ignorePrefixValidation: Bool = false
    ) throws -> PhoneNumber {
        guard numberString.count <= PhoneNumberConstants.maxInputStringLength else { throw PhoneNumberError.tooLong }
        var nationalNumber = regexManager.stringByReplacingOccurrences(
            try regexManager.phoneDataDetectorMatch(numberString),
            map: PhoneNumberPatterns.allNormalizationMappings,
            keepUnmapped: true
        )
        let numberExtension = parser.stripExtension(&nationalNumber).map(parser.normalizePhoneNumber)
        guard let home = metadataManager.filterTerritories(byCountry: region) else {
            throw PhoneNumberError.invalidCountryCode
        }

        let countryCode = try extractCountryCode(&nationalNumber, metadata: home)
        let attempt = Attempt(
            nationalNumber: parser.normalizePhoneNumber(nationalNumber),
            countryCode: countryCode == 0 ? home.countryCode : countryCode,
            numberString: numberString,
            numberExtension: numberExtension,
            ignoreType: ignoreType,
            ignorePrefixValidation: ignorePrefixValidation
        )
        var metadata = home
        if countryCode == 0 {
            if let national = withoutRepeatedCountryCode(attempt.nationalNumber, metadata: home) {
                var corrected = attempt
                corrected.nationalNumber = national
                corrected.numberString = national
                if let result = try validPhoneNumber(corrected, using: home) { return result }
            }
        } else if countryCode != home.countryCode, let main = metadataManager.mainTerritory(forCode: countryCode) {
            metadata = main
        }
        if let result = try validPhoneNumber(attempt, using: metadata) { return result }
        return try tryTerritories(attempt, excludingRegion: metadata.codeID)
    }

    func extractCountryCode(_ nationalNumber: inout String, metadata: MetadataTerritory) throws -> UInt64 {
        do {
            return try parser.extractCountryCode(nationalNumber, nationalNumber: &nationalNumber, metadata: metadata)
        } catch {
            let withoutPlus = nationalNumber.withoutLeadingPlus
            return try parser.extractCountryCode(withoutPlus, nationalNumber: &nationalNumber, metadata: metadata)
        }
    }

    func withoutRepeatedCountryCode(_ nationalNumber: String, metadata: MetadataTerritory) -> String? {
        let code = String(metadata.countryCode)
        guard nationalNumber.hasPrefix(code), let general = metadata.generalDesc,
            general.nationalNumberPattern?.hasValue == true
        else { return nil }
        let rest = String(nationalNumber.dropFirst(code.count))
        guard parser.isNumberMatchingDesc(rest, numberDesc: general),
            !parser.isNumberMatchingDesc(nationalNumber, numberDesc: general)
        else { return nil }
        return rest
    }

    func parseMultiple(
        _ numberStrings: [String],
        withRegion region: String,
        ignoreType: Bool,
        shouldReturnFailedEmptyNumbers: Bool = false,
        ignorePrefixValidation: Bool = false
    ) -> [PhoneNumber] {
        numberStrings.compactMap { numberString in
            do {
                return try parse(
                    numberString,
                    withRegion: region,
                    ignoreType: ignoreType,
                    ignorePrefixValidation: ignorePrefixValidation
                )
            } catch {
                return shouldReturnFailedEmptyNumbers ? .notPhoneNumber() : nil
            }
        }
    }

    func getRegionCode(of nationalNumber: UInt64, countryCode: UInt64, leadingZero: Bool) -> String? {
        guard let regions = metadataManager.filterTerritories(byCode: countryCode) else { return nil }
        if regions.count == 1 { return regions[0].codeID }
        let number = String(nationalNumber)
        return regions.first { region in
            if let leadingDigits = region.leadingDigits, regexManager.prefix(leadingDigits, of: number) != nil {
                return true
            }
            if leadingZero, parser.checkNumberType("0" + number, metadata: region) != .unknown { return true }
            return parser.checkNumberType(number, metadata: region) != .unknown
        }?.codeID
    }

    func tryTerritories(_ attempt: Attempt, excludingRegion: String) throws -> PhoneNumber {
        var results: Set<PhoneNumber> = []
        for metadata in metadataManager.filterTerritories(byCode: attempt.countryCode) ?? []
        where metadata.codeID != excludingRegion {
            if let result = try validPhoneNumber(attempt, using: metadata) { results.insert(result) }
        }
        guard let result = results.first else { throw PhoneNumberError.invalidNumber }
        guard results.count == 1 else { throw PhoneNumberError.ambiguousNumber(phoneNumbers: results) }
        return result
    }

    func validPhoneNumber(_ attempt: Attempt, using metadata: MetadataTerritory) throws -> PhoneNumber? {
        var nationalNumber = attempt.nationalNumber
        parser.stripNationalPrefix(&nationalNumber, metadata: metadata)
        if attempt.ignorePrefixValidation {
            guard isPossibleNumber(nationalNumber, using: metadata) else { return nil }
        } else if let general = metadata.generalDesc {
            guard general.nationalNumberPattern?.hasValue == true,
                parser.isNumberMatchingDesc(nationalNumber, numberDesc: general)
            else { return nil }
        }
        guard let value = UInt64(nationalNumber) else { throw PhoneNumberError.invalidNumber }

        let leadingZero = nationalNumber.hasPrefix("0")
        var region = metadata
        var type: PhoneNumberType = .unknown
        if !attempt.ignoreType, !attempt.ignorePrefixValidation {
            if let code = getRegionCode(of: value, countryCode: attempt.countryCode, leadingZero: leadingZero),
                let found = metadataManager.filterTerritories(byCountry: code)
            {
                region = found
            }
            type = parser.checkNumberType(nationalNumber, metadata: region, leadingZero: leadingZero)
            guard type != .unknown else { throw PhoneNumberError.invalidNumber }
        }
        return PhoneNumber(
            numberString: attempt.numberString,
            countryCode: attempt.countryCode,
            leadingZero: leadingZero,
            nationalNumber: value,
            numberExtension: attempt.numberExtension,
            type: type,
            regionID: region.codeID
        )
    }

    func isPossibleNumber(_ nationalNumber: String, using metadata: MetadataTerritory) -> Bool {
        if let pattern = metadata.generalDesc?.possibleNumberPattern {
            return regexManager.matchesEntirely(pattern, string: nationalNumber)
        }
        let kinds = [
            metadata.fixedLine, metadata.mobile, metadata.pager, metadata.personalNumber, metadata.premiumRate,
            metadata.sharedCost, metadata.tollFree, metadata.voicemail, metadata.voip, metadata.uan,
        ]
        return kinds.contains { kind in
            MetadataPossibleLengths.lengths(kind?.possibleLengths?.national).contains(nationalNumber.count)
        }
    }
}
