//
//  MetadataTypes.swift
//  PhoneNumberKit
//
//  Created by Roy Marmelstein on 02/11/2015.
//  Copyright © 2021 Roy Marmelstein. All rights reserved.
//

import Foundation

extension MetadataPossibleLengths {
    static func lengths(_ text: String?) -> [Int] {
        text?.components(separatedBy: ",").flatMap(component) ?? []
    }

    static func component(_ text: String) -> [Int] {
        if let length = Int(text) { return [length] }
        let limits = text.trimmingCharacters(in: CharacterSet(charactersIn: "[]")).components(separatedBy: "-")
            .compactMap { Int($0) }
        guard limits.count == 2 else { return [] }
        return Array(limits[0]...limits[1])
    }
}
