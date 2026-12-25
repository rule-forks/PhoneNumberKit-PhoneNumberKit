import PhoneNumberKit

var operations: [(name: String, run: (Input) throws -> String)] = [
    ("parse", { try Reading.parsed($0) }),
    ("parse without the type", { try Reading.parsed($0, ignoreType: true) }),
    ("parse without prefix validation", { try Reading.parsed($0, ignorePrefixValidation: true) }),
    ("valid, and parse several", { Reading.several($0) }),
    ("format as it is typed", { Reading.typed($0) }),
    ("code and decode", { try Reading.coded($0) }),
    ("what is known of the region", { Reading.region($0) }),
]

#if canImport(ObjectiveC)
    operations.append(("format in a text field", { Reading.field($0) }))
#endif

Same(make: Input.init, show: \.shown, operations: operations).run()
