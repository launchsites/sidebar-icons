import Foundation
import Observation

@MainActor
@Observable
final class EntryStore {
    private(set) var entries: [SidebarIconEntry] = []
    var selectedID: SidebarIconEntry.ID?

    private let fileManager = FileManager.default
    private let encoder: JSONEncoder
    private let decoder = JSONDecoder()

    init() {
        encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
        load()
    }

    func bindingEntry(for id: SidebarIconEntry.ID) -> SidebarIconEntry? {
        entries.first { $0.id == id }
    }

    func update(_ entry: SidebarIconEntry) {
        guard let index = entries.firstIndex(where: { $0.id == entry.id }) else { return }
        entries[index] = entry
    }

    func addEntry() {
        let entry = SidebarIconEntry.newEntry(existingBundleIDs: Set(entries.map(\.bundleID)))
        entries.append(entry)
        selectedID = entry.id
        save()
    }

    func deleteSelectedEntry() {
        guard let selectedID else { return }
        entries.removeAll { $0.id == selectedID }
        self.selectedID = entries.first?.id
        save()
    }

    @discardableResult
    func save() -> Bool {
        do {
            try fileManager.createDirectory(at: Self.dataDirectory, withIntermediateDirectories: true)
            try encoder.encode(entries).write(to: Self.dataFile, options: .atomic)
            return true
        } catch {
            return false
        }
    }

    private func load() {
        do {
            let data = try Data(contentsOf: Self.dataFile)
            entries = try decoder.decode([SidebarIconEntry].self, from: data)
        } catch {
            entries = [.example]
            save()
        }
        selectedID = entries.first?.id
    }

    private static var dataDirectory: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appending(path: "Library/Application Support/Sidebar Icons", directoryHint: .isDirectory)
    }

    private static var dataFile: URL {
        dataDirectory.appending(path: "entries.json", directoryHint: .notDirectory)
    }
}
