import Foundation

/// Recover independent, well-formed rows without silently replacing the
/// original when a legacy array contains a damaged or unknown record.
enum FocusCollectionStorage {
    private struct Row<Element: Decodable>: Decodable {
        let value: Element?
        init(from decoder: Decoder) throws {
            value = try? Element(from: decoder)
        }
    }

    static func read<Element: Decodable & Identifiable>(_ type: Element.Type, from source: String)
        -> (values: [Element], damaged: String?) {
        let decoder = JSONDecoder()
        guard let rows = try? decoder.decode([Row<Element>].self, from: Data(source.utf8)) else {
            return ([], source)
        }
        var seen = Set<Element.ID>()
        let values = rows.compactMap { row -> Element? in
            guard let value = row.value, seen.insert(value.id).inserted else { return nil }
            return value
        }
        return (values, values.count == rows.count ? nil : source)
    }

    /// Preserve the exact original bytes before the first replacement. Keep
    /// tasks and history independent, including across interrupted recoveries.
    static func preserve(_ source: String?, key: String, defaults: UserDefaults = .standard) -> Bool {
        guard let source else { return true }
        let bytes = Data(source.utf8)
        let base = key + ".unreadable.v1"
        var slot = base
        var index = 0
        while defaults.object(forKey: slot) != nil {
            if defaults.data(forKey: slot) == bytes { return true }
            index += 1
            slot = base + "." + String(index)
        }
        defaults.set(bytes, forKey: slot)
        return defaults.data(forKey: slot) == bytes
    }
}
