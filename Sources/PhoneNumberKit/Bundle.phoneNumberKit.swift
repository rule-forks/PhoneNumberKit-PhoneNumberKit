import Foundation

extension Bundle {
    static let phoneNumberKit: Bundle = {
        #if DEBUG && canImport(ObjectiveC)
            let resources = Bundle(for: PhoneNumberUtility.self).resourceURL
            let candidates = [
                Bundle.main.resourceURL,
                resources,
                Bundle.main.bundleURL,
                resources?.deletingLastPathComponent().deletingLastPathComponent(),
                resources?.deletingLastPathComponent(),
            ]
            for candidate in candidates {
                let url = candidate?.appendingPathComponent("PhoneNumberKit-PhoneNumberKit_PhoneNumberKit.bundle")
                if let bundle = url.flatMap(Bundle.init(url:)) { return bundle }
            }
        #endif
        return Bundle.module
    }()
}
