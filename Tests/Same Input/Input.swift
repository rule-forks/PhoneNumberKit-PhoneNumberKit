import Foundation
import PhoneNumberKit

/// A region as the metadata states it, read from the file both sides hold, so that both make the same inputs.
struct Territory {
    let id: String
    let code: String
    let internationalPrefix: String
    let nationalPrefix: String
    let examples: [String]

    static let all: [Territory] = {
        guard let data = try? PhoneNumberUtility.defaultMetadataCallback(),
            let file = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let metadata = file["phoneNumberMetadata"] as? [String: Any],
            let territories = metadata["territories"] as? [String: Any],
            let list = territories["territory"] as? [[String: Any]]
        else { return [] }
        let kinds = [
            "fixedLine", "mobile", "pager", "tollFree", "premiumRate", "sharedCost", "personalNumber", "voip", "uan",
            "voicemail", "noInternationalDialling",
        ]
        return list.map { territory in
            Territory(
                id: territory["id"] as? String ?? "",
                code: territory["countryCode"] as? String ?? "",
                internationalPrefix: territory["internationalPrefix"] as? String ?? "00",
                nationalPrefix: territory["nationalPrefix"] as? String ?? "0",
                examples: kinds.compactMap { (territory[$0] as? [String: Any])?["exampleNumber"] as? String }
            )
        }
    }()
}

/// One number as a person might write it, the region it is read in, and the options of the formatter.
struct Input {
    let text: String
    let region: String
    let withPrefix: Bool
    let maxDigits: Int?
    let ignoreIntlNumbers: Bool

    var shown: String {
        "\(text.debugDescription) in \(region), withPrefix \(withPrefix), maxDigits \(maxDigits.map(String.init) ?? "none"), "
            + "ignoreIntlNumbers \(ignoreIntlNumbers)"
    }

    init(_ random: inout Random) {
        let territory = random.pick(Territory.all)
        withPrefix = random.chance(80)
        maxDigits = random.chance(10) ? random.number(0...15) : nil
        ignoreIntlNumbers = random.chance(15)

        var digits = territory.examples.isEmpty ? Self.digits(&random, random.number(3...12)) : random.pick(territory.examples)
        for _ in 0..<random.pick([0, 0, 0, 1, 1, 2, 3]) { digits = Self.altered(digits, &random) }

        var home = territory.id
        var written: String
        switch random.number(0...9) {
        case 0, 1: written = digits
        case 2: written = territory.nationalPrefix + digits
        case 3, 4, 5: written = "+" + territory.code + digits
        case 6: written = territory.code + digits
        case 7: written = "+" + territory.code + territory.nationalPrefix + digits
        case 8:
            let from = random.pick(Territory.all)
            home = from.id
            let prefix =
                from.internationalPrefix.allSatisfy(\.isNumber) ? from.internationalPrefix : random.pick(["00", "011", "0011", "810"])
            written = prefix + territory.code + digits
        default:
            home = random.pick(Territory.all).id
            written = random.pick(["+", "00", "011", "", "++", "＋", "+ "]) + territory.code + digits
        }
        if random.chance(10) { home = random.pick(Territory.all).id }
        if random.chance(4) { home = random.pick(["ZZ", "001", "", home.lowercased(), "USA"]) }
        region = home

        if random.chance(30) { written = Self.spaced(written, &random) }
        if random.chance(10) { written = Self.otherScript(written, &random) }
        if random.chance(12) { written += Self.extensionText(&random) }
        if random.chance(8) { written = Self.surrounded(written, &random) }
        if random.chance(5) {
            for _ in 0..<random.number(1...3) { written = Self.broken(written, &random) }
        }
        if random.chance(1) { written = String(repeating: written.isEmpty ? "1" : written, count: random.number(2...30)) }
        if random.chance(2) { written = (0..<random.number(0...12)).map { _ in random.pick(Self.pieces) }.joined() }
        text = written
    }

    static let pieces = [
        "0", "1", "2", "5", "9", "+", "＋", " ", "-", "(", ")", ".", "/", "*", "#", ",", ";", "x", "ext", "ext.", ";ext=",
        "a", "Z", "١", "۹", "５", "\u{00A0}", "\u{2013}", "\u{3000}", "\u{200B}", "\u{202D}", "\u{202C}", "\n", "\t",
        "é", "e\u{0301}", "🙂", "½", "²", "tel:", "[", "]", "~",
    ]

    static func digits(_ random: inout Random, _ count: Int) -> String {
        String((0..<count).map { _ in random.pick(Array("0123456789")) })
    }

    static func altered(_ digits: String, _ random: inout Random) -> String {
        var list = Array(digits)
        switch random.number(0...3) {
        case 0 where !list.isEmpty: list[random.number(0...list.count - 1)] = random.pick(Array("0123456789"))
        case 1 where !list.isEmpty: list.remove(at: random.number(0...list.count - 1))
        case 2 where !list.isEmpty: list.removeLast(random.number(1...list.count))
        default: list.insert(random.pick(Array("0123456789")), at: random.number(0...list.count))
        }
        return String(list)
    }

    static func spaced(_ text: String, _ random: inout Random) -> String {
        let mark = random.pick([" ", " ", "-", ".", "/", "\u{00A0}", "\u{2011}", "  ", " - "])
        var result = ""
        for character in text {
            result.append(character)
            if character != "+", random.chance(25) { result += mark }
        }
        if random.chance(30), result.count > 4 {
            var list = Array(result)
            list.insert(")", at: random.number(3...list.count - 1))
            list.insert("(", at: random.number(0...2))
            result = String(list)
        }
        return result
    }

    static func otherScript(_ text: String, _ random: inout Random) -> String {
        let zero: UInt32 = random.pick([0x0660, 0x06F0, 0xFF10, 0x0966, 0x09E6])
        let all = random.chance(70)
        var result = String.UnicodeScalarView()
        for scalar in text.unicodeScalars {
            if ("0"..."9").contains(scalar), all || random.chance(40), let other = Unicode.Scalar(zero + scalar.value - 48) {
                result.append(other)
            } else {
                result.append(scalar)
            }
        }
        return String(result)
    }

    static func extensionText(_ random: inout Random) -> String {
        let mark = random.pick([
            " ext. ", " ext ", "x", " x", ";ext=", ",", "#", " extension ", " extensión ", " int. ", " anexo ", " - ", ",,",
            ";", " ｘ ", "~", " EXT: ", "w", "p",
        ])
        return mark + digits(&random, random.number(0...9)) + random.pick(["", "", "#", " "])
    }

    static func surrounded(_ text: String, _ random: inout Random) -> String {
        let before = random.pick(["Tel: ", " ", "tel:", "Call ", "(", "\u{202D}", "\n", "a", "No. "])
        let after = random.pick(["", " ", ")", " now", "\u{202C}", "\n", ".", "abc", ";", ","])
        return random.chance(50) ? before + text + after : (random.chance(50) ? before + text : text + after)
    }

    static func broken(_ text: String, _ random: inout Random) -> String {
        var list = Array(text.unicodeScalars)
        let piece = Array(random.pick(pieces).unicodeScalars)
        let at = random.number(0...list.count)
        if random.chance(50), at < list.count { list.remove(at: at) }
        list.insert(contentsOf: piece, at: at)
        var view = String.UnicodeScalarView()
        view.append(contentsOf: list)
        return String(view)
    }
}
