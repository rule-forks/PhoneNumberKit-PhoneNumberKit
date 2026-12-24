//
//  PhoneNumberUtility.swift
//  PhoneNumberKit
//
//  Created by Roy Marmelstein on 03/10/2015.
//  Copyright © 2021 Roy Marmelstein. All rights reserved.
//

public import Foundation

public typealias MetadataCallback = () throws -> Data?

public final class PhoneNumberUtility {
    let metadataManager: MetadataManager
    let parseManager: ParseManager
    let regexManager: RegexManager

    public init(metadataCallback: @escaping MetadataCallback = defaultMetadataCallback) {
        let regexManager = RegexManager()
        let metadataManager = MetadataManager(metadataCallback: metadataCallback)
        self.regexManager = regexManager
        self.metadataManager = metadataManager
        self.parseManager = ParseManager(metadataManager: metadataManager, regexManager: regexManager)
    }
}

extension PhoneNumberUtility {
    public static var canUseContactsFramework: Bool {
        get { unsafe Settings.canUseContactsFramework }
        set { unsafe Settings.canUseContactsFramework = newValue }
    }

    public func parse(
        _ numberString: String,
        withRegion region: String = defaultRegionCode(),
        ignoreType: Bool = false,
        ignorePrefixValidation: Bool = false
    ) throws -> PhoneNumber {
        try parseManager.parse(
            numberString,
            withRegion: region,
            ignoreType: ignoreType,
            ignorePrefixValidation: ignorePrefixValidation
        )
    }

    public func parse(
        _ numberStrings: [String],
        withRegion region: String = defaultRegionCode(),
        ignoreType: Bool = false,
        shouldReturnFailedEmptyNumbers: Bool = false,
        ignorePrefixValidation: Bool = false
    ) -> [PhoneNumber] {
        parseManager.parseMultiple(
            numberStrings,
            withRegion: region,
            ignoreType: ignoreType,
            shouldReturnFailedEmptyNumbers: shouldReturnFailedEmptyNumbers,
            ignorePrefixValidation: ignorePrefixValidation
        )
    }

    public func isValidPhoneNumber(
        _ numberString: String,
        withRegion region: String = defaultRegionCode(),
        ignoreType: Bool = false,
        ignorePrefixValidation: Bool = false
    ) -> Bool {
        do {
            _ = try parse(
                numberString,
                withRegion: region,
                ignoreType: ignoreType,
                ignorePrefixValidation: ignorePrefixValidation
            )
            return true
        } catch {
            return false
        }
    }

    public func format(
        _ phoneNumber: PhoneNumber,
        toType formatType: PhoneNumberFormat,
        withPrefix prefix: Bool = true
    ) -> String {
        if formatType == .e164 {
            let nationalNumber = phoneNumber.adjustedNationalNumber()
            return prefix ? "+\(phoneNumber.countryCode)\(nationalNumber)" : nationalNumber
        }
        let formatted = Formatter(regexManager: regexManager).format(
            phoneNumber: phoneNumber,
            formatType: formatType,
            regionMetadata: metadataManager.mainTerritory(forCode: phoneNumber.countryCode)
        )
        return formatType == .international && prefix ? "+\(phoneNumber.countryCode) \(formatted)" : formatted
    }
}

extension PhoneNumberUtility {
    public func allCountries() -> [String] {
        metadataManager.territories.map(\.codeID)
    }

    public func countries(withCode countryCode: UInt64) -> [String]? {
        metadataManager.filterTerritories(byCode: countryCode)?.map(\.codeID)
    }

    public func mainCountry(forCode countryCode: UInt64) -> String? {
        metadataManager.mainTerritory(forCode: countryCode)?.codeID
    }

    public func countryCode(for country: String) -> UInt64? {
        metadata(for: country)?.countryCode
    }

    public func leadingDigits(for country: String) -> String? {
        metadata(for: country)?.leadingDigits
    }

    public func getRegionCode(of phoneNumber: PhoneNumber) -> String? {
        parseManager.getRegionCode(
            of: phoneNumber.nationalNumber,
            countryCode: phoneNumber.countryCode,
            leadingZero: phoneNumber.leadingZero
        )
    }

    public func metadata(for country: String) -> MetadataTerritory? {
        metadataManager.filterTerritories(byCountry: .init(matching: country))
    }

    public func metadata(forCode countryCode: UInt64) -> [MetadataTerritory]? {
        metadataManager.filterTerritories(byCode: countryCode)
    }
}

extension PhoneNumberUtility {
    public func getExampleNumber(
        forCountry countryCode: String,
        ofType type: PhoneNumberType = .mobile
    ) -> PhoneNumber? {
        let kind = type == .fixedOrMobile ? .mobile : type
        guard let example = metadata(for: countryCode)?.description(of: kind)?.exampleNumber else { return nil }
        do {
            return try parse(example, withRegion: countryCode, ignoreType: false)
        } catch {
            print("[PhoneNumberKit] Failed to parse example number for \(countryCode) region")
            return nil
        }
    }

    public func getFormattedExampleNumber(
        forCountry countryCode: String,
        ofType type: PhoneNumberType = .mobile,
        withFormat format: PhoneNumberFormat = .international,
        withPrefix prefix: Bool = true
    ) -> String? {
        getExampleNumber(forCountry: countryCode, ofType: type)
            .map { self.format($0, toType: format, withPrefix: prefix) }
    }

    public func possiblePhoneNumberLengths(
        forCountry country: String,
        phoneNumberType: PhoneNumberType,
        lengthType: PossibleLengthType
    ) -> [Int] {
        let lengths = metadata(for: country)?.description(of: phoneNumberType)?.possibleLengths
        return switch lengthType {
        case .national: MetadataPossibleLengths.lengths(lengths?.national)
        case .localOnly: MetadataPossibleLengths.lengths(lengths?.localOnly)
        }
    }
}

extension PhoneNumberUtility {
    public static func defaultMetadataCallback() throws -> Data? {
        guard
            let path = Bundle.phoneNumberKit.path(forResource: "PhoneNumberMetadata", ofType: "json"),
            let handle = FileHandle(forReadingAtPath: path)
        else { throw PhoneNumberError.metadataNotFound }
        defer { try? handle.close() }
        return handle.readDataToEndOfFile()
    }
}
