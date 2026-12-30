# PhoneNumberKit-PhoneNumberKit

A fork of [PhoneNumberKit/PhoneNumberKit](https://github.com/PhoneNumberKit/PhoneNumberKit) 5.1.1: its API over rule.codes' packages. Not affiliated with PhoneNumberKit.

The original is the work of PhoneNumberKit, under the MIT licence, and is available at the link above. Its code in this fork keeps that licence and its notice (`LICENSE-MIT`). A part of it is under the Apache 2.0 licence (`LICENSE-APACHE`). rule.codes' own code is under the AGPL 3.0 only, so the package as a whole is under the AGPL 3.0 (`LICENSE`), or under the [commercial licence](https://rule.codes/licence), which is not on sale yet.

The API of [PhoneNumberKit](https://github.com/PhoneNumberKit/PhoneNumberKit) 5.1.1, over rule.codes.

Code that is written against the original builds against this package when its manifest changes the lines below. The module is still `PhoneNumberKit`, and the original's own tests pass against it.

| The original's name | What gives it here |
|---|---|
| The patterns of the metadata: which numbers are valid, of which type and region, and how each is grouped | `Google.Libphonenumber.Pattern` of rule.codes' [google-libphonenumber](https://github.com/rule-codes/google-libphonenumber). A pattern of your own metadata that needs a full regular expression goes to Foundation's `NSRegularExpression`, as in the original |
| `PhoneNumberUtility`, `PartialFormatter` | the original's order of steps and its errors, over those patterns and the lock of rule.codes' [lock](https://github.com/rule-codes/lock) |
| `MetadataTerritory` and the other metadata types, `defaultMetadataCallback()` | the original's types and its file `PhoneNumberMetadata.json`, unchanged, so that the numbering plans are those of 5.1.1 (libphonenumber 9.0.46) and your own metadata still works |
| `PhoneNumber`, its coding, and `PhoneNumberFormatter` (Apple platforms only) | the original's code |

```swift
// The original
.package(url: "https://github.com/PhoneNumberKit/PhoneNumberKit", from: "5.1.1")
.product(name: "PhoneNumberKit", package: "PhoneNumberKit")

// This fork
.package(url: "https://github.com/rule-forks/PhoneNumberKit-PhoneNumberKit", branch: "main")
.product(name: "PhoneNumberKit", package: "PhoneNumberKit-PhoneNumberKit")
```

On Apple platforms the manifest also declares at least version 27 for each platform it builds for, because this package does:

```swift
platforms: [.macOS("27.0"), .iOS("27.0")]
```

SwiftPM names a package by the last part of its URL, so the `package:` name changes in every product the manifest takes from it. A target that takes the original by the name `"PhoneNumberKit"` alone also changes to `.product(…)` as above: SwiftPM accepts the short name only where the package has the product's name. The products `PhoneNumberKit-Static` and `PhoneNumberKit-Dynamic` change in the same way.

Where another dependency still takes the original, the root package also sets a mirror, with the original's URL exactly as that dependency writes it:

```sh
swift package config set-mirror --original https://github.com/PhoneNumberKit/PhoneNumberKit --mirror https://github.com/rule-forks/PhoneNumberKit-PhoneNumberKit
```

This works for a dependency that writes `.product(name: "PhoneNumberKit", package: "PhoneNumberKit")`. Without a mirror SwiftPM refuses two packages with the same module.

On Apple platforms a mirror helps only where the package that takes the original declares version 27 too: SwiftPM refuses a package that depends on one with a higher minimum version than its own. Most libraries declare a lower one, and such a library needs a fork of its own before it can stand beside this one there. Linux has no such limit.

Name the branch `main`: there are no version tags until rule.codes' packages have theirs. It builds with Swift 6.4 for Linux and for macOS, iOS, tvOS, watchOS and visionOS 27.

The fork's own tests, in `Tests/PhoneNumberKit Adapter Tests`, cover what the original's tests do not reach: metadata of your own, coding settings, invisible characters and use on several threads.

The program in `Tests/Same Input` gives the original and this package the same numbers, made from a seed, and compares what comes out and what it costs: `rule codes fork input`.

No rule.codes package depends on this one.

## Notice

The names, the tests and the code marked above as the original's are Roy Marmelstein's, Bruno Guidolim's and the contributors', under the MIT licence in `LICENSE-MIT`. Each file that comes from the original keeps its header.

`Sources/PhoneNumberKit/Resources/PhoneNumberMetadata.json` is the original's conversion of `PhoneNumberMetadata.xml` of [google/libphonenumber](https://github.com/google/libphonenumber) 9.0.46, Copyright (C) 2009 The Libphonenumber Authors, under the Apache License 2.0 in `LICENSE-APACHE`. This package is not affiliated with Google.

## License

- rule.codes' own code: the AGPL 3.0 only (`LICENSE`), or the [commercial licence](https://rule.codes/licence), which is not on sale yet.
- The original's code: the MIT licence (`LICENSE-MIT`).
- A part of the original: the Apache 2.0 licence (`LICENSE-APACHE`).
