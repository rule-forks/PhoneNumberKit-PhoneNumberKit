extension ParseManager {
    struct Attempt {
        var nationalNumber: String
        var countryCode: UInt64
        var numberString: String
        var numberExtension: String?
        var ignoreType: Bool
        var ignorePrefixValidation: Bool
    }
}
