//
//  RegexManager.swift
//  PhoneNumberKit
//
//  Created by Roy Marmelstein on 04/10/2015.
//  Copyright © 2021 Roy Marmelstein. All rights reserved.
//

import Foundation
import Google_Libphonenumber

extension RegexManager {
    struct Prefix {
        let text: String
        let lastGroup: String?
    }

    func prefix(_ pattern: String, of string: String) -> Prefix? {
        if string.isASCII, let digits = digitPattern(pattern) {
            return digits.prefixMatch(of: string).map { match in
                Prefix(text: match.text, lastGroup: match.groups.last ?? match.text)
            }
        }
        guard let match = expressionPrefix(pattern, of: string) else { return nil }
        let group = match.range(at: match.numberOfRanges - 1)
        return Prefix(
            text: string.substring(with: match.range),
            lastGroup: group.location == NSNotFound ? nil : string.substring(with: group)
        )
    }

    func matchesEntirely(_ pattern: String?, string: String) -> Bool {
        guard let pattern else { return false }
        if string.isASCII, let digits = digitPattern(pattern) { return digits.matches(string) }
        return matchesExist("^(\(pattern))$", string: string)
    }

    func replacePrefix(_ pattern: String, of string: String, template: String) -> String {
        if string.isASCII, template.isPlainTemplate, let digits = digitPattern(pattern) {
            guard let match = digits.prefixMatch(of: string) else { return string }
            return match.filled(template) + string.dropFirst(match.text.count)
        }
        guard let match = expressionPrefix(pattern, of: string), let regex = try? regexWithPattern("^(?:\(pattern))") else {
            return string
        }
        return regex.stringByReplacingMatches(in: string, range: match.range, withTemplate: template)
    }

    func replaceAll(_ pattern: String, in string: String, template: String) -> String {
        if string.isASCII, template.isPlainTemplate,
            let match = digitPattern(pattern)?.prefixMatch(of: string), match.text == string
        {
            return match.filled(template)
        }
        return replaceExpression(pattern, in: string, template: template)
    }

    func replaceExpression(_ pattern: String, in string: String, template: String) -> String {
        guard let regex = try? regexWithPattern(pattern) else { return string }
        return regex.stringByReplacingMatches(in: string, range: string.wholeRange, withTemplate: template)
    }

    func expressionPrefix(_ pattern: String, of string: String) -> NSTextCheckingResult? {
        guard let regex = try? regexWithPattern("^(?:\(pattern))") else { return nil }
        return regex.firstMatch(in: string, range: string.wholeRange)
    }
}
