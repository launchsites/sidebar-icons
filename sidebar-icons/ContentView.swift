import AppKit
import SwiftUI

private enum AppPalette {
    static let blue = Color(red: 0.16, green: 0.48, blue: 0.96)
    static let lightBlue = Color(red: 0.70, green: 0.84, blue: 1.00)
    static let surface = Color(nsColor: .controlBackgroundColor)
    static let canvas = Color(nsColor: .windowBackgroundColor)

    static func accent(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? lightBlue : blue
    }

    static func accentFill(for colorScheme: ColorScheme) -> Color {
        accent(for: colorScheme).opacity(colorScheme == .dark ? 0.24 : 0.13)
    }

    static func neutralFill(for colorScheme: ColorScheme) -> Color {
        Color.primary.opacity(colorScheme == .dark ? 0.13 : 0.07)
    }
}

private enum SetupPhase: Equatable {
    case idle
    case preparing
    case building
    case installed
    case failed

    var title: String {
        switch self {
        case .idle: "Ready"
        case .preparing: "Preparing folder…"
        case .building: "Building Finder extension…"
        case .installed: "Ready to enable"
        case .failed: "Setup failed"
        }
    }
}

struct ContentView: View {
    @State private var store = EntryStore()
    @State private var buildLog = "Build details appear here when needed."
    @State private var operationMessage: String?
    @State private var rootFolderCommands = ""
    @State private var setupPhase: SetupPhase = .idle
    @State private var showingBuildLog = false
    @State private var showingRootFolderInstructions = false
    @State private var showingActivationGuide = false
    @State private var showingDeleteConfirmation = false
    @State private var showingOnboarding = false
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @Environment(\.colorScheme) private var colorScheme

    private let generator = HelperGenerator()

    private var accent: Color {
        AppPalette.accent(for: colorScheme)
    }

    var body: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 240, ideal: 270, max: 320)
        } detail: {
            detail
        }
        .frame(minWidth: 980, minHeight: 650)
        .tint(accent)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: addEntry) {
                    Label("New Sidebar Icon", systemImage: "plus")
                }
                .help("Create a new sidebar icon")
            }
        }
        .sheet(isPresented: onboardingPresented) {
            OnboardingView {
                hasCompletedOnboarding = true
                showingOnboarding = false
            }
            .interactiveDismissDisabled()
        }
        .sheet(isPresented: $showingActivationGuide) {
            ActivationGuideView(
                onOpenSettings: openExtensionsSettings,
                onRestartFinder: restartFinder
            )
        }
        .alert("This folder needs administrator access", isPresented: $showingRootFolderInstructions) {
            Button("Copy Terminal Commands") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(rootFolderCommands, forType: .string)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Sidebar Icons never requests administrator privileges. Run these commands in Terminal, then select Apply Sidebar Icon again:\n\n\(rootFolderCommands)")
        }
        .confirmationDialog(
            "Delete this sidebar icon?",
            isPresented: $showingDeleteConfirmation
        ) {
            Button("Delete", role: .destructive) {
                store.deleteSelectedEntry()
                operationMessage = nil
                setupPhase = .idle
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The saved configuration will be removed. Any installed helper remains until you delete it manually.")
        }
    }

    private var onboardingPresented: Binding<Bool> {
        Binding(
            get: { !hasCompletedOnboarding || showingOnboarding },
            set: {
                if !$0 {
                    hasCompletedOnboarding = true
                    showingOnboarding = false
                }
            }
        )
    }

    private var sidebar: some View {
        VStack(spacing: 0) {
            List(store.entries, selection: $store.selectedID) { entry in
                SidebarEntryRow(entry: entry)
                    .tag(entry.id)
                    .contextMenu {
                        Button("Open Folder") { openFolder(entry) }
                        Button("Reveal Helper") { revealHelper(entry) }
                            .disabled(entry.buildStatus != .installed)
                        Divider()
                        Button("Delete", role: .destructive) {
                            store.selectedID = entry.id
                            showingDeleteConfirmation = true
                        }
                    }
            }
            .listStyle(.sidebar)
            .scrollContentBackground(.hidden)

            Divider()

            HStack {
                Label("\(store.entries.count) configured", systemImage: "sidebar.left")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    showingOnboarding = true
                } label: {
                    Image(systemName: "questionmark.circle")
                }
                .buttonStyle(.borderless)
                .help("Show welcome guide")
                Button {
                    showingDeleteConfirmation = true
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
                .disabled(store.selectedID == nil)
                .help("Delete selected sidebar icon")
            }
            .padding(.horizontal, 12)
            .frame(height: 38)
        }
        .background(accent.opacity(colorScheme == .dark ? 0.025 : 0.045))
        .navigationTitle("Sidebar Icons")
    }

    @ViewBuilder
    private var detail: some View {
        if let selectedID = store.selectedID,
           store.bindingEntry(for: selectedID) != nil {
            EntryDetailView(
                entry: entryBinding(for: selectedID),
                phase: setupPhase,
                message: operationMessage,
                buildLog: buildLog,
                showingBuildLog: $showingBuildLog,
                onApply: applySidebarIcon,
                onChooseFolder: chooseFolder,
                onOpenFolder: openFolder,
                onRevealHelper: revealHelper,
                onOpenSettings: openExtensionsSettings,
                onRestartFinder: restartFinder
            )
            .id(selectedID)
        } else {
            EmptyStateView(onAdd: addEntry)
        }
    }

    private func entryBinding(for id: SidebarIconEntry.ID) -> Binding<SidebarIconEntry> {
        Binding(
            get: { store.bindingEntry(for: id) ?? .example },
            set: { entry in
                var updated = entry
                if updated.buildStatus == .installed {
                    updated.buildStatus = .notBuilt
                }
                store.update(updated)
                store.save()
                if setupPhase == .installed || setupPhase == .failed {
                    setupPhase = .idle
                    operationMessage = nil
                }
            }
        )
    }

    private func addEntry() {
        store.addEntry()
        setupPhase = .idle
        operationMessage = nil
    }

    private func chooseFolder(_ entry: SidebarIconEntry) {
        let panel = NSOpenPanel()
        panel.title = "Choose a Folder for Finder’s Sidebar"
        panel.prompt = "Choose Folder"
        panel.message = "Choose the folder whose sidebar icon you want to customize."
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false

        guard panel.runModal() == .OK, let url = panel.url else { return }

        var updated = entry
        let folderName = url.lastPathComponent
        updated.folderPath = url.path
        if updated.displayName == "New Folder" || updated.displayName.isEmpty {
            updated.displayName = folderName
        }

        let sanitizedName = SidebarIconEntry.sanitizeHelperName(folderName)
        if updated.helperAppName.hasPrefix("SidebarIconFolder") || updated.helperAppName.isEmpty {
            updated.helperAppName = "SidebarIcon\(sanitizedName)"
        }
        if updated.bundleID.contains(".Folder") || updated.bundleID.isEmpty {
            let suffix = String(updated.id.uuidString.replacingOccurrences(of: "-", with: "").prefix(8))
            updated.bundleID = "com.example.SidebarIcons.Helper.\(sanitizedName)\(suffix)"
        }

        updated.buildStatus = .notBuilt
        updated.updatedAt = Date()
        store.update(updated)
        store.save()
        setupPhase = .idle
        operationMessage = nil
    }

    private func applySidebarIcon(_ sourceEntry: SidebarIconEntry) {
        guard setupPhase != .preparing, setupPhase != .building else { return }

        var entry = sourceEntry
        entry.normalize()

        if let validationMessage = entry.validationMessage {
            setupPhase = .failed
            operationMessage = validationMessage
            return
        }
        if store.entries.contains(where: { $0.id != entry.id && $0.bundleID == entry.bundleID }) {
            setupPhase = .failed
            operationMessage = "This bundle identifier is already in use. Open Advanced Options and choose a unique value."
            return
        }

        setupPhase = .preparing
        operationMessage = nil

        let folderURL = URL(fileURLWithPath: entry.folderPath, isDirectory: true)
        if !FileManager.default.fileExists(atPath: folderURL.path) {
            if folderURL.path != "/" && folderURL.deletingLastPathComponent().path == "/" {
                rootFolderCommands = "sudo mkdir -p \(shellQuoted(folderURL.path))\nsudo chown \"$USER\":staff \(shellQuoted(folderURL.path))"
                showingRootFolderInstructions = true
                setupPhase = .idle
                return
            }

            do {
                try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
            } catch {
                setupPhase = .failed
                operationMessage = "The folder could not be created: \(error.localizedDescription)"
                return
            }
        }

        entry.buildStatus = .notBuilt
        store.update(entry)
        guard store.save() else {
            setupPhase = .failed
            operationMessage = "Your configuration could not be saved."
            return
        }

        setupPhase = .building
        buildLog = "Generating the helper project and running xcodebuild…"

        Task {
            let result = await generator.generateAndBuild(entry)
            var updated = store.bindingEntry(for: entry.id) ?? entry
            updated.buildStatus = result.succeeded ? .installed : .error
            updated.updatedAt = Date()
            store.update(updated)
            store.save()
            buildLog = result.log

            if result.succeeded {
                setupPhase = .installed
                operationMessage = "The helper is installed. One final approval in System Settings is required by macOS."
                showingActivationGuide = true
            } else {
                setupPhase = .failed
                operationMessage = "The helper could not be built. Open Technical Details for the exact error."
                showingBuildLog = true
            }
        }
    }

    private func revealHelper(_ entry: SidebarIconEntry) {
        let installedURL = HelperGenerator.installedAppURL(for: entry)
        let projectURL = HelperGenerator.projectDirectory(for: entry)
        let url = FileManager.default.fileExists(atPath: installedURL.path) ? installedURL : projectURL

        guard FileManager.default.fileExists(atPath: url.path) else {
            setupPhase = .failed
            operationMessage = "Apply the sidebar icon first."
            return
        }
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    private func openFolder(_ entry: SidebarIconEntry) {
        let path = NSString(string: entry.folderPath).expandingTildeInPath
        guard !path.isEmpty, FileManager.default.fileExists(atPath: path) else {
            setupPhase = .failed
            operationMessage = "Choose or create the folder first."
            return
        }
        NSWorkspace.shared.open(URL(fileURLWithPath: path, isDirectory: true))
    }

    private func restartFinder() {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/killall")
        process.arguments = ["Finder"]
        do {
            try process.run()
            operationMessage = "Finder restarted. If needed, remove and re-add the folder in Favorites."
        } catch {
            setupPhase = .failed
            operationMessage = "Finder could not be restarted: \(error.localizedDescription)"
        }
    }

    private func openExtensionsSettings() {
        let candidates = [
            "x-apple.systempreferences:com.apple.LoginItems-Settings.extension",
            "x-apple.systempreferences:com.apple.ExtensionsPreferences"
        ]
        for candidate in candidates {
            if let url = URL(string: candidate), NSWorkspace.shared.open(url) {
                return
            }
        }
        operationMessage = "Open System Settings → General → Login Items & Extensions → Finder Extensions."
    }

    private func shellQuoted(_ value: String) -> String {
        "'\(value.replacingOccurrences(of: "'", with: "'\\''"))'"
    }
}

private struct SidebarEntryRow: View {
    let entry: SidebarIconEntry
    @Environment(\.colorScheme) private var colorScheme

    private var accent: Color {
        AppPalette.accent(for: colorScheme)
    }

    var body: some View {
        HStack(spacing: 11) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        entry.buildStatus == .installed
                            ? AppPalette.accentFill(for: colorScheme)
                            : AppPalette.neutralFill(for: colorScheme)
                    )
                Image(systemName: entry.symbolName.isEmpty ? "folder" : entry.symbolName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(entry.buildStatus == .installed ? accent : Color.primary)
            }
            .frame(width: 32, height: 32)
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(Color.primary.opacity(colorScheme == .dark ? 0.14 : 0.06))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(entry.displayName.isEmpty ? "Untitled Folder" : entry.displayName)
                    .fontWeight(.medium)
                    .lineLimit(1)
                Text(entry.folderPath.isEmpty ? "Choose a folder" : URL(fileURLWithPath: entry.folderPath).lastPathComponent)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            if entry.buildStatus == .installed {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(accent)
                    .help("Helper installed")
            } else if entry.buildStatus == .error {
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundStyle(.red)
                    .help("Setup needs attention")
            }
        }
        .padding(.vertical, 3)
    }
}

private struct EntryDetailView: View {
    @Binding var entry: SidebarIconEntry
    let phase: SetupPhase
    let message: String?
    let buildLog: String
    @Binding var showingBuildLog: Bool
    let onApply: (SidebarIconEntry) -> Void
    let onChooseFolder: (SidebarIconEntry) -> Void
    let onOpenFolder: (SidebarIconEntry) -> Void
    let onRevealHelper: (SidebarIconEntry) -> Void
    let onOpenSettings: () -> Void
    let onRestartFinder: () -> Void

    @State private var showingSymbolPicker = false
    @State private var showingAdvancedOptions = false
    @Environment(\.colorScheme) private var colorScheme

    private var accent: Color {
        AppPalette.accent(for: colorScheme)
    }

    private var isWorking: Bool {
        phase == .preparing || phase == .building
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [AppPalette.canvas, accent.opacity(colorScheme == .dark ? 0.035 : 0.07)],
                startPoint: .top,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    hero
                    setupCard
                    statusArea
                    installedActions
                    technicalDetails
                }
                .frame(maxWidth: 760)
                .padding(.horizontal, 42)
                .padding(.vertical, 34)
                .frame(maxWidth: .infinity)
            }
        }
        .navigationTitle(entry.displayName.isEmpty ? "New Sidebar Icon" : entry.displayName)
    }

    private var hero: some View {
        HStack(spacing: 20) {
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                accent.opacity(colorScheme == .dark ? 0.22 : 0.30),
                                accent.opacity(colorScheme == .dark ? 0.10 : 0.14)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Image(systemName: entry.symbolName.isEmpty ? "folder" : entry.symbolName)
                    .font(.system(size: 44, weight: .medium))
                    .foregroundStyle(accent)
                    .symbolEffect(.pulse, isActive: isWorking)
            }
            .frame(width: 88, height: 88)
            .shadow(color: accent.opacity(colorScheme == .dark ? 0.05 : 0.10), radius: 16, y: 8)

            VStack(alignment: .leading, spacing: 6) {
                Text(entry.displayName.isEmpty ? "Choose a folder and icon" : entry.displayName)
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                Text("Give this folder a recognizable icon in Finder’s sidebar.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var setupCard: some View {
        VStack(spacing: 0) {
            SettingRow(
                number: "1",
                title: "Folder",
                subtitle: entry.folderPath.isEmpty ? "Choose the folder to customize" : entry.folderPath
            ) {
                Button(entry.folderPath.isEmpty ? "Choose Folder…" : "Change…") {
                    onChooseFolder(entry)
                }
                .controlSize(.large)
            }

            Divider().padding(.leading, 58)

            SettingRow(
                number: "2",
                title: "Sidebar Icon",
                subtitle: "Choose a symbol that is easy to recognize"
            ) {
                Button {
                    showingSymbolPicker = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: entry.symbolName.isEmpty ? "folder" : entry.symbolName)
                            .font(.title3)
                            .frame(width: 24)
                        Text("Choose Icon…")
                    }
                }
                .controlSize(.large)
                .popover(isPresented: $showingSymbolPicker, arrowEdge: .bottom) {
                    SymbolPickerView(selection: $entry.symbolName)
                }
            }

            Divider().padding(.leading, 58)

            VStack(spacing: 14) {
                HStack {
                    Text("Name")
                        .foregroundStyle(.secondary)
                    TextField("Vault", text: $entry.displayName)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: 320)
                }

                DisclosureGroup("Advanced Options", isExpanded: $showingAdvancedOptions) {
                    Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 10) {
                        GridRow {
                            Text("Bundle Identifier")
                                .foregroundStyle(.secondary)
                            TextField("com.example.SidebarIcons.Helper.Name", text: $entry.bundleID)
                        }
                        GridRow {
                            Text("Helper Name")
                                .foregroundStyle(.secondary)
                            TextField("SidebarIconVault", text: $entry.helperAppName)
                        }
                    }
                    .padding(.top, 10)
                }
                .font(.callout)
            }
            .padding(18)
        }
        .background(AppPalette.surface.opacity(0.88), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.primary.opacity(0.08))
        }
        .shadow(color: .black.opacity(0.04), radius: 18, y: 8)
    }

    private var statusArea: some View {
        VStack(spacing: 12) {
            Button {
                onApply(entry)
            } label: {
                HStack(spacing: 10) {
                    if isWorking {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Image(systemName: entry.buildStatus == .installed ? "arrow.clockwise" : "wand.and.sparkles")
                    }
                    Text(entry.buildStatus == .installed ? "Reapply Sidebar Icon" : "Apply Sidebar Icon")
                }
                .frame(minWidth: 190)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(isWorking)
            .keyboardShortcut(.return, modifiers: .command)

            if isWorking {
                Text(phase.title)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .transition(.opacity)
            } else if let message {
                Label(message, systemImage: phase == .failed ? "exclamationmark.circle.fill" : "checkmark.circle.fill")
                    .font(.callout)
                    .foregroundStyle(phase == .failed ? Color.red : accent)
                    .multilineTextAlignment(.center)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            } else {
                Text("This saves your setup, creates the folder if needed, and installs the Finder helper.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .animation(.easeInOut(duration: 0.2), value: phase)
    }

    @ViewBuilder
    private var installedActions: some View {
        if entry.buildStatus == .installed {
            HStack(spacing: 10) {
                Button("Enable Extension", systemImage: "switch.2") { onOpenSettings() }
                Button("Restart Finder", systemImage: "arrow.clockwise") { onRestartFinder() }
                Spacer()
                Button("Open Folder", systemImage: "folder") { onOpenFolder(entry) }
                Button("Reveal Helper", systemImage: "magnifyingglass") { onRevealHelper(entry) }
            }
            .buttonStyle(.borderless)
            .foregroundStyle(accent)
            .padding(.horizontal, 4)
        }
    }

    private var technicalDetails: some View {
        DisclosureGroup("Technical Details", isExpanded: $showingBuildLog) {
            ScrollView(.horizontal) {
                Text(buildLog)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
            }
            .background(Color.black.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
            .padding(.top, 8)
        }
        .font(.callout)
        .foregroundStyle(.secondary)
    }
}

private struct SettingRow<Accessory: View>: View {
    let number: String
    let title: String
    let subtitle: String
    @ViewBuilder let accessory: () -> Accessory
    @Environment(\.colorScheme) private var colorScheme

    private var accent: Color {
        AppPalette.accent(for: colorScheme)
    }

    var body: some View {
        HStack(spacing: 14) {
            Text(number)
                .font(.caption.bold())
                .foregroundStyle(accent)
                .frame(width: 26, height: 26)
                .background(AppPalette.accentFill(for: colorScheme), in: Circle())

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .fontWeight(.medium)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()
            accessory()
        }
        .padding(18)
    }
}

private struct EmptyStateView: View {
    let onAdd: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    AppPalette.canvas,
                    AppPalette.accent(for: colorScheme).opacity(colorScheme == .dark ? 0.035 : 0.08)
                ],
                startPoint: .top,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ContentUnavailableView {
                Label("Create Your First Sidebar Icon", systemImage: "sidebar.left")
            } description: {
                Text("Choose a folder and an SF Symbol. Sidebar Icons handles the rest.")
            } actions: {
                Button("New Sidebar Icon", systemImage: "plus", action: onAdd)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
            }
        }
    }
}

private struct OnboardingView: View {
    let onContinue: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    private var accent: Color {
        AppPalette.accent(for: colorScheme)
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    AppPalette.canvas,
                    accent.opacity(colorScheme == .dark ? 0.10 : 0.16)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 28) {
                VStack(spacing: 12) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 96, height: 96)
                        .shadow(color: accent.opacity(0.18), radius: 18, y: 10)
                    Text("Make Finder’s sidebar yours")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .multilineTextAlignment(.center)
                    Text("Give important folders distinct, familiar icons in a few clicks.")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }

                HStack(alignment: .top, spacing: 14) {
                    OnboardingFeature(icon: "folder", title: "Choose", detail: "Pick any folder you use in Finder.")
                    OnboardingFeature(icon: "sparkles", title: "Personalize", detail: "Choose from hundreds of SF Symbols.")
                    OnboardingFeature(icon: "sidebar.left", title: "Apply", detail: "We build and install the Finder helper.")
                }

                VStack(spacing: 12) {
                    Button("Get Started", action: onContinue)
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .keyboardShortcut(.defaultAction)
                    Text("You’ll approve each Finder extension in System Settings. Sidebar Icons never bypasses macOS security.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: 520)
                }
            }
            .padding(42)
        }
        .frame(width: 780, height: 580)
        .tint(accent)
    }
}

private struct OnboardingFeature: View {
    let icon: String
    let title: String
    let detail: String
    @Environment(\.colorScheme) private var colorScheme

    private var accent: Color {
        AppPalette.accent(for: colorScheme)
    }

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(accent)
                .frame(width: 62, height: 62)
                .background(AppPalette.accentFill(for: colorScheme), in: RoundedRectangle(cornerRadius: 17))
                .overlay {
                    RoundedRectangle(cornerRadius: 17)
                        .stroke(Color.primary.opacity(colorScheme == .dark ? 0.16 : 0.07))
                }
            Text(title)
                .font(.headline)
            Text(detail)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 154, alignment: .top)
        .padding(.horizontal, 16)
        .padding(.vertical, 20)
        .background(AppPalette.surface.opacity(colorScheme == .dark ? 0.72 : 0.88), in: RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.primary.opacity(colorScheme == .dark ? 0.14 : 0.06))
        }
    }
}

private struct ActivationGuideView: View {
    @Environment(\.dismiss) private var dismiss
    let onOpenSettings: () -> Void
    let onRestartFinder: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            ZStack {
                Circle().fill(AppPalette.blue.opacity(0.13))
                Image(systemName: "checkmark")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(AppPalette.blue)
            }
            .frame(width: 74, height: 74)

            VStack(spacing: 8) {
                Text("Helper Installed")
                    .font(.title.bold())
                Text("macOS requires one final approval before Finder can use the icon.")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            VStack(alignment: .leading, spacing: 14) {
                GuideStep(number: 1, text: "Open Finder Extensions in System Settings.")
                GuideStep(number: 2, text: "Turn on the newly generated extension.")
                GuideStep(number: 3, text: "Drag the folder into Finder’s Favorites sidebar, then restart Finder if needed.")
            }
            .padding(18)
            .background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 14))

            HStack {
                Button("Done") { dismiss() }
                Spacer()
                Button("Open System Settings") {
                    onOpenSettings()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }

            Button("Restart Finder") {
                onRestartFinder()
            }
            .buttonStyle(.link)
        }
        .padding(30)
        .frame(width: 520)
        .tint(AppPalette.blue)
    }
}

private struct GuideStep: View {
    let number: Int
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.caption.bold())
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(AppPalette.blue, in: Circle())
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct SymbolPickerView: View {
    @Binding var selection: String
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var customSymbolName = ""

    private let columns = [GridItem(.adaptive(minimum: 76, maximum: 92), spacing: 8)]

    private var filteredSymbols: [String] {
        guard !searchText.isEmpty else { return SymbolCatalog.names }
        return SymbolCatalog.names.filter { $0.localizedCaseInsensitiveContains(searchText) }
    }

    private var customSymbolExists: Bool {
        NSImage(systemSymbolName: customSymbolName, accessibilityDescription: nil) != nil
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Search icons", text: $searchText).textFieldStyle(.plain)
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(9)
            .background(Color.secondary.opacity(0.10), in: RoundedRectangle(cornerRadius: 9))

            ScrollView {
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(filteredSymbols, id: \.self) { symbolName in
                        Button {
                            selection = symbolName
                            dismiss()
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: symbolName)
                                    .font(.system(size: 24))
                                    .frame(height: 28)
                                Text(symbolName)
                                    .font(.system(size: 9))
                                    .lineLimit(2)
                                    .multilineTextAlignment(.center)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, minHeight: 66)
                            .padding(4)
                            .background(
                                selection == symbolName ? AppPalette.blue.opacity(0.16) : Color.clear,
                                in: RoundedRectangle(cornerRadius: 9)
                            )
                        }
                        .buttonStyle(.plain)
                        .help(symbolName)
                    }
                }
                .padding(2)

                if filteredSymbols.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                        .padding(.vertical, 30)
                }
            }

            Divider()

            HStack {
                TextField("Enter another SF Symbol name", text: $customSymbolName)
                if customSymbolExists {
                    Image(systemName: customSymbolName).frame(width: 24)
                }
                Button("Use") {
                    selection = customSymbolName
                    dismiss()
                }
                .disabled(customSymbolName.isEmpty || !customSymbolExists)
            }

            Text("Only symbols available on this Mac are shown.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .frame(width: 540, height: 500)
        .tint(AppPalette.blue)
        .onAppear { customSymbolName = selection }
    }
}

#Preview("Editor") {
    EntryDetailView(
        entry: .constant(.example),
        phase: .idle,
        message: nil,
        buildLog: "Build details appear here when needed.",
        showingBuildLog: .constant(false),
        onApply: { _ in },
        onChooseFolder: { _ in },
        onOpenFolder: { _ in },
        onRevealHelper: { _ in },
        onOpenSettings: {},
        onRestartFinder: {}
    )
    .frame(width: 760, height: 680)
}
