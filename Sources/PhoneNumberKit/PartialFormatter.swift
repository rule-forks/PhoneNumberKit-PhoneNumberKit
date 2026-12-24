//
//  PartialFormatter.swift
//  PhoneNumberKit
//
//  Created by Roy Marmelstein on 29/11/2015.
//  Copyright © 2021 Roy Marmelstein. All rights reserved.
//

import Foundation

public final class PartialFormatter {

    let utility: PhoneNumberUtility
    var defaultMetadata: MetadataTerritory?
    var currentMetadata: MetadataTerritory?
    var prefixBeforeNationalNumber = String()
    var shouldAddSpaceAfterNationalPrefix = false
    var hasInternationalPrefix = false
    let ignoreIntlNumbers: Bool

    public var defaultRegion: String {
        didSet { updateMetadataForDefaultRegion() }
    }
    public var maxDigits: Int?
    public var withPrefix: Bool

    init(utility: PhoneNumberUtility, region: String, withPrefix: Bool, maxDigits: Int?, ignoreIntlNumbers: Bool) {
        self.utility = utility
        self.defaultRegion = region
        self.withPrefix = withPrefix
        self.maxDigits = maxDigits
        self.ignoreIntlNumbers = ignoreIntlNumbers
        updateMetadataForDefaultRegion()
    }
}

extension PartialFormatter {
    public convenience init(
        utility: PhoneNumberUtility = PhoneNumberUtility(),
        defaultRegion: String = PhoneNumberUtility.defaultRegionCode(),
        withPrefix: Bool = true,
        maxDigits: Int? = nil,
        ignoreIntlNumbers: Bool = false
    ) {
        self.init(
            utility: utility,
            region: defaultRegion,
            withPrefix: withPrefix,
            maxDigits: maxDigits,
            ignoreIntlNumbers: ignoreIntlNumbers
        )
    }

    var metadataManager: MetadataManager { utility.metadataManager }

    var parser: PhoneNumberParser { utility.parseManager.parser }

    var regexManager: RegexManager { utility.regexManager }

    func updateMetadataForDefaultRegion() {
        defaultMetadata = metadataManager.filterTerritories(byCountry: .init(matching: defaultRegion))
        currentMetadata = defaultMetadata
    }

    public var currentRegion: String {
        if ignoreIntlNumbers, currentMetadata?.codeID == "001" { return defaultRegion }
        guard utility.countryCode(for: defaultRegion) == 1 else { return currentMetadata?.codeID ?? "US" }
        return currentMetadata?.countryCode == 1 ? defaultRegion : currentMetadata?.codeID ?? defaultRegion
    }

    public func nationalNumber(from rawNumber: String) -> String {
        splitNationalNumber(from: rawNumber).nationalNumber
    }

    public func formatPartial(_ rawNumber: String) -> String {
        resetVariables()
        guard isValidRawNumber(rawNumber) else { return rawNumber }

        let split = splitNumberAndPausesOrWaits(rawNumber)
        var nationalNumber = splitNationalNumber(from: split.number).digitsToFormat
        if let formats = availableFormats(nationalNumber) {
            nationalNumber = applyFormat(nationalNumber, formats: formats) ?? fillTemplate(nationalNumber, formats: formats)
        } else if usesInternationalFormats, nationalNumber.count >= Self.minLeadingDigitsLength {
            let prefix = withPrefix ? prefixBeforeNationalNumber.filter { $0 != " " } : ""
            return prefix + nationalNumber + split.pausesOrWaits
        }

        var result = ""
        if withPrefix, !prefixBeforeNationalNumber.isEmpty {
            result = prefixBeforeNationalNumber
            if shouldAddSpaceAfterNationalPrefix, !result.hasSuffix(PhoneNumberConstants.separatorBeforeNationalNumber) {
                result += PhoneNumberConstants.separatorBeforeNationalNumber
            }
        }
        result += nationalNumber
        if result.last == " " { result.removeLast() }
        return result + split.pausesOrWaits
    }

    func resetVariables() {
        currentMetadata = defaultMetadata
        prefixBeforeNationalNumber = ""
        shouldAddSpaceAfterNationalPrefix = false
        hasInternationalPrefix = false
    }
}

extension PartialFormatter {
    static let minLeadingDigitsLength = 3
}
