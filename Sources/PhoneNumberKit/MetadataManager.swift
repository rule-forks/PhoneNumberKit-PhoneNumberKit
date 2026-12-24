//
//  MetadataManager.swift
//  PhoneNumberKit
//
//  Created by Roy Marmelstein on 03/10/2015.
//  Copyright © 2021 Roy Marmelstein. All rights reserved.
//

import Foundation

final class MetadataManager {
    let territories: [MetadataTerritory]
    let territoriesByCode: [UInt64: [MetadataTerritory]]
    let territoriesByCountry: [MetadataTerritory.Identifier: MetadataTerritory]

    init(metadataCallback: MetadataCallback) {
        let territories = Self.populateTerritories(metadataCallback: metadataCallback)
        var byCode: [UInt64: [MetadataTerritory]] = [:]
        var byCountry: [MetadataTerritory.Identifier: MetadataTerritory] = [:]
        for item in territories {
            if item.mainCountryForCode {
                byCode[item.countryCode, default: []].insert(item, at: 0)
            } else {
                byCode[item.countryCode, default: []].append(item)
            }
            byCountry[MetadataTerritory.Identifier(of: item)] = item
        }
        self.territories = territories
        self.territoriesByCode = byCode
        self.territoriesByCountry = byCountry
    }
}

extension MetadataManager {
    static func populateTerritories(metadataCallback: MetadataCallback) -> [MetadataTerritory] {
        do {
            guard let jsonData = try metadataCallback() else { return [] }
            return (try? JSONDecoder().decode(PhoneNumberMetadata.self, from: jsonData))?.territories ?? []
        } catch {
            debugPrint("ERROR: Unable to load PhoneNumberMetadata.json resource: \(error.localizedDescription)")
            return []
        }
    }

    func filterTerritories(byCode code: UInt64) -> [MetadataTerritory]? {
        territoriesByCode[code]
    }

    func filterTerritories(byCountry country: MetadataTerritory.Identifier) -> MetadataTerritory? {
        territoriesByCountry[country]
    }

    func mainTerritory(forCode code: UInt64) -> MetadataTerritory? {
        territoriesByCode[code]?.first
    }
}
