import Foundation

enum BuildStatus: String, Codable, CaseIterable, Sendable {
    case notBuilt
    case built
    case installed
    case error

    var title: String {
        switch self {
        case .notBuilt: "Not Built"
        case .built: "Built"
        case .installed: "Installed"
        case .error: "Error"
        }
    }
}

struct SidebarIconEntry: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var displayName: String
    var folderPath: String
    var symbolName: String
    var bundleID: String
    var helperAppName: String
    var buildStatus: BuildStatus
    var createdAt: Date
    var updatedAt: Date

    static let example = SidebarIconEntry(
        id: UUID(),
        displayName: "Vault",
        folderPath: "~/Vault",
        symbolName: "server.rack",
        bundleID: "com.example.SidebarIcons.Helper.Vault",
        helperAppName: "SidebarIconVault",
        buildStatus: .notBuilt,
        createdAt: Date(),
        updatedAt: Date()
    )

    static func newEntry(existingBundleIDs: Set<String>) -> SidebarIconEntry {
        let id = UUID()
        let suffix = String(id.uuidString.replacingOccurrences(of: "-", with: "").prefix(8))
        var bundleID = "com.example.SidebarIcons.Helper.Folder\(suffix)"
        var counter = 2

        while existingBundleIDs.contains(bundleID) {
            bundleID = "com.example.SidebarIcons.Helper.Folder\(suffix)\(counter)"
            counter += 1
        }

        return SidebarIconEntry(
            id: id,
            displayName: "New Folder",
            folderPath: "",
            symbolName: "folder",
            bundleID: bundleID,
            helperAppName: "SidebarIconFolder\(suffix)",
            buildStatus: .notBuilt,
            createdAt: Date(),
            updatedAt: Date()
        )
    }

    nonisolated mutating func normalize() {
        displayName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        folderPath = NSString(string: folderPath.trimmingCharacters(in: .whitespacesAndNewlines)).expandingTildeInPath
        symbolName = symbolName.trimmingCharacters(in: .whitespacesAndNewlines)
        bundleID = Self.sanitizeBundleID(bundleID)
        helperAppName = Self.sanitizeHelperName(helperAppName.isEmpty ? displayName : helperAppName)
        updatedAt = Date()
    }

    var validationMessage: String? {
        if folderPath.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "Folder path is required."
        }
        if symbolName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "SF Symbol name is required."
        }
        if bundleID.isEmpty || !bundleID.contains(".") {
            return "Enter a valid reverse-DNS bundle identifier."
        }
        if helperAppName.isEmpty {
            return "Helper app name is required."
        }
        return nil
    }

    nonisolated static func sanitizeHelperName(_ value: String) -> String {
        let allowed = CharacterSet.alphanumerics
        let result = value.unicodeScalars.filter { allowed.contains($0) }.map(String.init).joined()
        return result.isEmpty ? "SidebarIconHelper" : result
    }

    nonisolated static func sanitizeBundleID(_ value: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: ".-"))
        return value.unicodeScalars.filter { allowed.contains($0) }.map(String.init).joined()
    }
}
