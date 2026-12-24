//
//  PhoneNumberFormatter.swift
//  PhoneNumberKit
//
//  Created by Jean-Daniel.
//  Copyright © 2019 Xenonium. All rights reserved.
//

#if canImport(ObjectiveC)
    import Foundation

    extension PhoneNumberFormatter {
        struct Cursor {
            let character: unichar
            let repetitionsAfter: Int

            init?(in text: NSString, selection: NSRange) {
                var end = selection.location + selection.length
                guard end < text.length else { return nil }
                var character: unichar
                repeat {
                    character = text.character(at: end)
                    end += 1
                } while !(0x30...0x39 ~= character) && end < text.length
                guard end < text.length else { return nil }
                self.character = character
                self.repetitionsAfter = (end..<text.length).count { text.character(at: $0) == character }
            }
        }
    }

    extension PhoneNumberFormatter.Cursor {
        func location(in text: NSString) -> Int? {
            let places = (0..<text.length).filter { text.character(at: $0) == character }
            return places.dropLast(repetitionsAfter).last
        }
    }
#endif
