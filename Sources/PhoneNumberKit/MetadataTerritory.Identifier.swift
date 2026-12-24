extension MetadataTerritory {
    struct Identifier: Hashable {
        private let text: String

        init(of territory: MetadataTerritory) {
            text = territory.codeID
        }

        init(matching region: String) {
            text = region.uppercased()
        }
    }
}
