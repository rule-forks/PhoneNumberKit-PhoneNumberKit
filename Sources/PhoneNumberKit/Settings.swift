enum Settings {
}

extension Settings {
    // SAFETY: the original's global settings, which a program sets once before it uses the library.
    nonisolated(unsafe) static var canUseContactsFramework = true
    // SAFETY: as above.
    nonisolated(unsafe) static var decoding = PhoneNumberDecodingStrategy.properties
    // SAFETY: as above.
    nonisolated(unsafe) static var encoding = PhoneNumberEncodingStrategy.properties
    // SAFETY: as above.
    nonisolated(unsafe) static var decodingUtility: PhoneNumberUtilityProvider = { .init() }
    // SAFETY: as above.
    nonisolated(unsafe) static var encodingUtility: PhoneNumberUtilityProvider = { .init() }
}
