//
//  RegexManager.swift
//  PhoneNumberKit
//
//  Created by Roy Marmelstein on 04/10/2015.
//  Copyright © 2021 Roy Marmelstein. All rights reserved.
//

import Foundation
import Google_Libphonenumber
import Lock

final class RegexManager {
    let expressions = Lock<[String: NSRegularExpression]>([:])
    let digitPatterns = Lock<[String: Google.Libphonenumber.Pattern?]>([:])
}

extension RegexManager {
    func regexWithPattern(_ pattern: String) throws -> NSRegularExpression {
        do {
            return try expressions.withLock { pool in
                if let cached = pool[pattern] { return cached }
                let regex = try NSRegularExpression(pattern: pattern, options: .caseInsensitive)
                pool[pattern] = regex
                return regex
            }
        } catch {
            throw PhoneNumberError.generalError
        }
    }

    func digitPattern(_ pattern: String) -> Google.Libphonenumber.Pattern? {
        digitPatterns.withLock { pool in
            if let cached = pool[pattern] { return cached }
            let compiled = try? Google.Libphonenumber.Pattern(pattern.replacing(#"\\"#, with: #"[]\"#))
            pool[pattern] = .some(compiled)
            return compiled
        }
    }

    func phoneDataDetectorMatch(_ string: String) throws -> String {
        let regex = try regexWithPattern(PhoneNumberPatterns.validPhoneNumberPattern)
        guard let match = regex.firstMatch(in: string, range: string.wholeRange) else {
            throw PhoneNumberError.invalidNumber
        }
        return string.substring(with: match.range)
    }

    func matchesExist(_ pattern: String, string: String) -> Bool {
        guard let regex = try? regexWithPattern(pattern) else { return false }
        return regex.firstMatch(in: string, range: string.wholeRange) != nil
    }

    func stringByReplacingOccurrences(_ string: String, map: [String: String], keepUnmapped: Bool = false) -> String {
        var targetString = String()
        for char in string {
            let keyString = String(char).uppercased()
            if let mappedValue = map[keyString] {
                targetString.append(mappedValue)
            } else if keepUnmapped {
                targetString.append(keyString)
            }
        }
        return targetString
    }
}
