//
//  Constants.swift
//  PhoneNumberKit
//
//  Created by Roy Marmelstein on 25/10/2015.
//  Copyright © 2021 Roy Marmelstein. All rights reserved.
//

public import Foundation

public enum PhoneNumberError: Swift.Error, Equatable, Sendable {
    case generalError
    case invalidCountryCode
    case invalidNumber
    case tooLong
    case tooShort
    case deprecated
    case metadataNotFound
    case ambiguousNumber(phoneNumbers: Set<PhoneNumber>)
}

extension PhoneNumberError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .generalError: NSLocalizedString("An error occurred while validating the phone number.", comment: "")
        case .invalidCountryCode: NSLocalizedString("The country code is invalid.", comment: "")
        case .invalidNumber: NSLocalizedString("The number provided is invalid.", comment: "")
        case .tooLong: NSLocalizedString("The number provided is too long.", comment: "")
        case .tooShort: NSLocalizedString("The number provided is too short.", comment: "")
        case .deprecated: NSLocalizedString("This function is deprecated.", comment: "")
        case .metadataNotFound: NSLocalizedString("Valid metadata is missing.", comment: "")
        case .ambiguousNumber: NSLocalizedString("Phone number is ambiguous.", comment: "")
        }
    }
}
