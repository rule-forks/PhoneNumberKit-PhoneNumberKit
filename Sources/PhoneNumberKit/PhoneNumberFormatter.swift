//
//  PhoneNumberFormatter.swift
//  PhoneNumberKit
//
//  Created by Jean-Daniel.
//  Copyright © 2019 Xenonium. All rights reserved.
//

#if canImport(ObjectiveC)
    public import Foundation

    open class PhoneNumberFormatter: Foundation.Formatter {
        public let utility: PhoneNumberUtility
        private let partialFormatter: PartialFormatter

        @objc public dynamic var generatesPhoneNumber = false

        @objc public dynamic var defaultRegion = PhoneNumberUtility.defaultRegionCode() {
            didSet { partialFormatter.defaultRegion = defaultRegion }
        }

        @objc public dynamic var withPrefix: Bool = true {
            didSet { partialFormatter.withPrefix = withPrefix }
        }

        @objc public dynamic var currentRegion: String { partialFormatter.currentRegion }

        public init(
            utility: PhoneNumberUtility = PhoneNumberUtility(),
            defaultRegion: String = PhoneNumberUtility.defaultRegionCode(),
            withPrefix: Bool = true
        ) {
            self.utility = utility
            self.partialFormatter = PartialFormatter(utility: utility, defaultRegion: defaultRegion, withPrefix: withPrefix)
            super.init()
        }

        public required init?(coder aDecoder: NSCoder) {
            self.utility = PhoneNumberUtility()
            self.partialFormatter = PartialFormatter(
                utility: utility,
                defaultRegion: defaultRegion,
                withPrefix: withPrefix
            )
            super.init(coder: aDecoder)
        }
    }

    extension PhoneNumberFormatter {
        override open func string(for obj: Any?) -> String? {
            if let number = obj as? PhoneNumber {
                return utility.format(number, toType: withPrefix ? .international : .national)
            }
            return (obj as? String).map(partialFormatter.formatPartial)
        }

        override open func getObjectValue(
            _ obj: AutoreleasingUnsafeMutablePointer<AnyObject?>?,
            for string: String,
            errorDescription error: AutoreleasingUnsafeMutablePointer<NSString?>?
        ) -> Bool {
            guard generatesPhoneNumber else {
                unsafe obj?.pointee = string as NSString
                return true
            }
            do {
                let number = try utility.parse(string)
                unsafe obj?.pointee = number as AnyObject?
                return true
            } catch let failure {
                unsafe error?.pointee = failure.localizedDescription as NSString
                return false
            }
        }

        override open func isPartialStringValid(
            _ partialStringPtr: AutoreleasingUnsafeMutablePointer<NSString>,
            proposedSelectedRange proposedSelRangePtr: NSRangePointer?,
            originalString origString: String,
            originalSelectedRange origSelRange: NSRange,
            errorDescription error: AutoreleasingUnsafeMutablePointer<NSString?>?
        ) -> Bool {
            guard let proposedSelRangePtr = unsafe proposedSelRangePtr else { return true }
            let original = origString as NSString
            let partial = unsafe partialStringPtr.pointee
            let isDeletion = origSelRange.length > 0 && original.length - origSelRange.length == partial.length
            let changed =
                isDeletion
                ? original.isWhiteSpace(in: origSelRange)
                : partial.isWhiteSpace(
                    in: NSRange(
                        location: origSelRange.location,
                        length: partial.length - original.length + origSelRange.length
                    )
                )
            if changed { return true }

            let text = partial as String
            let formatted = partialFormatter.formatPartial(text)
            guard formatted != text else { return true }
            let result = formatted as NSString
            if let cursor = unsafe Cursor(in: partial, selection: proposedSelRangePtr.pointee) {
                if let location = cursor.location(in: result) {
                    unsafe proposedSelRangePtr.pointee = NSRange(location: location, length: 0)
                }
            } else {
                unsafe proposedSelRangePtr.pointee = NSRange(location: result.length, length: 0)
            }
            unsafe partialStringPtr.pointee = result
            return false
        }
    }

    extension NSString {
        func isWhiteSpace(in range: NSRange) -> Bool {
            rangeOfCharacter(from: .whitespacesAndNewlines.inverted, options: [.literal], range: range).location == NSNotFound
        }
    }
#endif
