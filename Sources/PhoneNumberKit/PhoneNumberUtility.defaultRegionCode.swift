//
//  PhoneNumberUtility.swift
//  PhoneNumberKit
//
//  Created by Roy Marmelstein on 03/10/2015.
//  Copyright © 2021 Roy Marmelstein. All rights reserved.
//

import Foundation

#if canImport(Contacts)
    import Contacts
#endif

extension PhoneNumberUtility {
    public class func defaultRegionCode() -> String {
        #if canImport(Contacts)
            if canUseContactsFramework {
                let countryCode = CNContactsUserDefaults.shared().countryCode.uppercased()
                #if targetEnvironment(macCatalyst)
                    if countryCode == "KO" { return "KR" }
                #endif
                if isRegionCode(countryCode) { return countryCode }
            }
        #endif

        let locale = Locale.current
        #if !os(Linux)
            if let regionCode = locale.region?.identifier, isRegionCode(regionCode) { return regionCode.uppercased() }
        #endif
        if let countryCode = (locale as NSLocale).object(forKey: .countryCode) as? String, isRegionCode(countryCode) {
            return countryCode.uppercased()
        }
        return PhoneNumberConstants.defaultCountry
    }

    static func isRegionCode(_ text: String) -> Bool {
        text.utf8.count == 2 && text.utf8.allSatisfy { UInt8(ascii: "a")...UInt8(ascii: "z") ~= $0 | 0x20 }
    }
}
