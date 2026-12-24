//
//  PhoneNumber+Codable.swift
//  PhoneNumberKit
//
//  Created by David Roman on 16/11/2021.
//  Copyright © 2021 Roy Marmelstein. All rights reserved.
//

public import Foundation

public enum PhoneNumberDecodingStrategy {
    case properties
    case e164
}

public enum PhoneNumberEncodingStrategy {
    case properties
    case e164
}

public typealias PhoneNumberUtilityProvider = () -> PhoneNumberUtility

public enum PhoneNumberDecodingUtils {
}

public enum PhoneNumberEncodingUtils {
}

extension JSONDecoder {
    public var phoneNumberDecodingStrategy: PhoneNumberDecodingStrategy {
        get {
            return userInfo[.phoneNumberDecodingStrategy] as? PhoneNumberDecodingStrategy ?? .default
        }
        set {
            userInfo[.phoneNumberDecodingStrategy] = uncheckedSendable(newValue)
        }
    }

    public var phoneNumberUtility: PhoneNumberUtilityProvider {
        get {
            return userInfo[.phoneNumberUtility] as? PhoneNumberUtilityProvider ?? PhoneNumberDecodingUtils.defaultUtility
        }
        set {
            userInfo[.phoneNumberUtility] = uncheckedSendable(newValue)
        }
    }
}

extension JSONEncoder {
    public var phoneNumberEncodingStrategy: PhoneNumberEncodingStrategy {
        get {
            return userInfo[.phoneNumberEncodingStrategy] as? PhoneNumberEncodingStrategy ?? .default
        }
        set {
            userInfo[.phoneNumberEncodingStrategy] = uncheckedSendable(newValue)
        }
    }

    public var phoneNumberUtility: PhoneNumberUtilityProvider {
        get {
            return userInfo[.phoneNumberUtility] as? PhoneNumberUtilityProvider ?? PhoneNumberEncodingUtils.defaultUtility
        }
        set {
            userInfo[.phoneNumberUtility] = uncheckedSendable(newValue)
        }
    }
}

extension PhoneNumber: Codable {
    public init(from decoder: any Decoder) throws {
        let strategy = decoder.userInfo[.phoneNumberDecodingStrategy] as? PhoneNumberDecodingStrategy ?? .default
        switch strategy {
        case .properties:
            let container = try decoder.container(keyedBy: CodingKeys.self)
            try self.init(
                numberString: container.decode(String.self, forKey: .numberString),
                countryCode: container.decode(UInt64.self, forKey: .countryCode),
                leadingZero: container.decode(Bool.self, forKey: .leadingZero),
                nationalNumber: container.decode(UInt64.self, forKey: .nationalNumber),
                numberExtension: container.decodeIfPresent(String.self, forKey: .numberExtension),
                type: container.decode(PhoneNumberType.self, forKey: .type),
                regionID: container.decodeIfPresent(String.self, forKey: .regionID)
            )

        case .e164:
            let container = try decoder.singleValueContainer()
            let e164String = try container.decode(String.self)
            let utility = decoder.userInfo[.phoneNumberUtility] as? PhoneNumberUtilityProvider ?? PhoneNumberDecodingUtils.defaultUtility
            self = try utility().parse(e164String, ignoreType: true)
        }
    }

    public func encode(to encoder: any Encoder) throws {
        let strategy = encoder.userInfo[.phoneNumberEncodingStrategy] as? PhoneNumberEncodingStrategy ?? .default
        switch strategy {
        case .properties:
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(numberString, forKey: .numberString)
            try container.encode(countryCode, forKey: .countryCode)
            try container.encode(leadingZero, forKey: .leadingZero)
            try container.encode(nationalNumber, forKey: .nationalNumber)
            try container.encode(numberExtension, forKey: .numberExtension)
            try container.encode(type, forKey: .type)
            try container.encode(regionID, forKey: .regionID)

        case .e164:
            var container = encoder.singleValueContainer()
            let utility = encoder.userInfo[.phoneNumberUtility] as? PhoneNumberUtilityProvider ?? PhoneNumberEncodingUtils.defaultUtility
            let e164String = utility().format(self, toType: .e164)
            try container.encode(e164String)
        }
    }

    private enum CodingKeys: String, CodingKey {
        case numberString
        case countryCode
        case leadingZero
        case nationalNumber
        case numberExtension
        case type
        case regionID
    }
}

extension CodingUserInfoKey {
    public static let phoneNumberDecodingStrategy = key("com.roymarmelstein.PhoneNumberKit.decoding-strategy")

    public static let phoneNumberEncodingStrategy = key("com.roymarmelstein.PhoneNumberKit.encoding-strategy")

    public static let phoneNumberUtility = key("com.roymarmelstein.PhoneNumberKit.instance")
}

extension CodingUserInfoKey {
    static func key(_ name: String) -> Self {
        guard let key = Self(rawValue: name) else { preconditionFailure("Every text is a key") }
        return key
    }
}

func uncheckedSendable(_ value: Any) -> any Sendable {
    // SAFETY: a marker protocol adds nothing to the value's layout; the coder only hands the setting back, as in the original.
    unsafe unsafeBitCast(value as Any, to: (any Sendable).self)
}

extension PhoneNumberDecodingStrategy {

    public static var `default`: PhoneNumberEncodingStrategy {
        get { unsafe Settings.decoding }
        set { unsafe Settings.decoding = newValue }
    }
}

extension PhoneNumberEncodingStrategy {

    public static var `default`: PhoneNumberEncodingStrategy {
        get { unsafe Settings.encoding }
        set { unsafe Settings.encoding = newValue }
    }
}

extension PhoneNumberDecodingUtils {
    public static var defaultUtility: PhoneNumberUtilityProvider {
        get { unsafe Settings.decodingUtility }
        set { unsafe Settings.decodingUtility = newValue }
    }
}

extension PhoneNumberEncodingUtils {
    public static var defaultUtility: PhoneNumberUtilityProvider {
        get { unsafe Settings.encodingUtility }
        set { unsafe Settings.encodingUtility = newValue }
    }
}
