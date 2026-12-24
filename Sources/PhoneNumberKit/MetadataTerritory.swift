//
//  MetadataTypes.swift
//  PhoneNumberKit
//
//  Created by Roy Marmelstein on 02/11/2015.
//  Copyright © 2021 Roy Marmelstein. All rights reserved.
//

public struct MetadataTerritory: Decodable, Sendable {
    public let codeID: String
    public let countryCode: UInt64
    public let internationalPrefix: String?
    public let mainCountryForCode: Bool
    public let nationalPrefix: String?
    public let nationalPrefixFormattingRule: String?
    public let nationalPrefixForParsing: String?
    public let nationalPrefixTransformRule: String?
    public let preferredExtnPrefix: String?
    public let emergency: MetadataPhoneNumberDesc?
    public let fixedLine: MetadataPhoneNumberDesc?
    public let generalDesc: MetadataPhoneNumberDesc?
    public let mobile: MetadataPhoneNumberDesc?
    public let pager: MetadataPhoneNumberDesc?
    public let personalNumber: MetadataPhoneNumberDesc?
    public let premiumRate: MetadataPhoneNumberDesc?
    public let sharedCost: MetadataPhoneNumberDesc?
    public let tollFree: MetadataPhoneNumberDesc?
    public let voicemail: MetadataPhoneNumberDesc?
    public let voip: MetadataPhoneNumberDesc?
    public let uan: MetadataPhoneNumberDesc?
    public let numberFormats: [MetadataPhoneNumberFormat]
    public let leadingDigits: String?
}

extension MetadataTerritory {
    func description(of type: PhoneNumberType) -> MetadataPhoneNumberDesc? {
        switch type {
        case .fixedLine: fixedLine
        case .mobile: mobile
        case .pager: pager
        case .personalNumber: personalNumber
        case .premiumRate: premiumRate
        case .sharedCost: sharedCost
        case .tollFree: tollFree
        case .voicemail: voicemail
        case .voip: voip
        case .uan: uan
        case .fixedOrMobile, .unknown, .notParsed: nil
        }
    }
}
