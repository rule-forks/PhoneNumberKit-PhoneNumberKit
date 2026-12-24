//
//  MetadataTypes.swift
//  PhoneNumberKit
//
//  Created by Roy Marmelstein on 02/11/2015.
//  Copyright © 2021 Roy Marmelstein. All rights reserved.
//

public struct MetadataPossibleLengths: Decodable, Sendable {
    let national: String?
    let localOnly: String?
}
