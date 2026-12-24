//
//  NSRegularExpression+Swift.swift
//  PhoneNumberKit
//
//  Created by David Beck on 8/15/16.
//  Copyright © 2016 Roy Marmelstein. All rights reserved.
//

import Foundation

extension String {
    var wholeRange: NSRange { NSRange(location: 0, length: utf16.count) }

    var isASCII: Bool { utf8.allSatisfy { $0 < 0x80 } }

    var isPlainTemplate: Bool { !contains("\\") && !contains("$0") }

    var hasValue: Bool { !allSatisfy(\.isWhitespace) }

    func substring(with range: NSRange) -> String {
        (self as NSString).substring(with: range)
    }
}

extension String {
    var withoutLeadingPlus: String {
        String(String.UnicodeScalarView(unicodeScalars.drop { $0 == "+" || $0 == "\u{FF0B}" }))
    }
}
