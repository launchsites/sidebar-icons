import Foundation

struct HelperBuildResult: Sendable {
    let projectURL: URL
    let installedAppURL: URL?
    let log: String
    let succeeded: Bool
}

// Future work:
// TODO: Add an SF Symbol picker.
// TODO: Add automatic helper uninstall.
// TODO: Add per-entry rebuild when the folder or icon changes.
// TODO: Add signing/team selection.
// TODO: Add custom PNG support only if Finder Sync supports it reliably.
// TODO: Detect whether each generated Finder extension is enabled.
actor HelperGenerator {
    private let fileManager = FileManager.default

    func generateAndBuild(_ sourceEntry: SidebarIconEntry) -> HelperBuildResult {
        var entry = sourceEntry
        entry.normalize()

        do {
            let projectDirectory = try generateProject(for: entry)
            return try buildAndInstall(entry: entry, projectDirectory: projectDirectory)
        } catch {
            return HelperBuildResult(
                projectURL: Self.projectDirectory(for: entry),
                installedAppURL: nil,
                log: "Error: \(error.localizedDescription)",
                succeeded: false
            )
        }
    }

    static func projectDirectory(for entry: SidebarIconEntry) -> URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appending(path: "Library/Application Support/Sidebar Icons/Helpers", directoryHint: .isDirectory)
            .appending(path: entry.helperAppName, directoryHint: .isDirectory)
    }

    static func installedAppURL(for entry: SidebarIconEntry) -> URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appending(path: "Applications/Sidebar Icons Helpers", directoryHint: .isDirectory)
            .appending(path: "\(entry.helperAppName).app", directoryHint: .isDirectory)
    }

    private func generateProject(for entry: SidebarIconEntry) throws -> URL {
        let root = Self.projectDirectory(for: entry)
        let projectURL = root.appending(path: "\(entry.helperAppName).xcodeproj", directoryHint: .isDirectory)
        let appSources = root.appending(path: "HelperApp", directoryHint: .isDirectory)
        let extensionSources = root.appending(path: "FinderSyncExtension", directoryHint: .isDirectory)

        if fileManager.fileExists(atPath: root.path) {
            try fileManager.removeItem(at: root)
        }

        try fileManager.createDirectory(at: projectURL, withIntermediateDirectories: true)
        try fileManager.createDirectory(at: appSources, withIntermediateDirectories: true)
        try fileManager.createDirectory(at: extensionSources, withIntermediateDirectories: true)

        try appDelegateSource.write(
            to: appSources.appending(path: "AppDelegate.swift"),
            atomically: true,
            encoding: .utf8
        )
        try mainSource.write(
            to: appSources.appending(path: "main.swift"),
            atomically: true,
            encoding: .utf8
        )
        try appInfoPlist(for: entry).write(
            to: appSources.appending(path: "Info.plist"),
            atomically: true,
            encoding: .utf8
        )
        try finderSyncSource(for: entry).write(
            to: extensionSources.appending(path: "FinderSync.swift"),
            atomically: true,
            encoding: .utf8
        )
        try extensionInfoPlist(for: entry).write(
            to: extensionSources.appending(path: "Info.plist"),
            atomically: true,
            encoding: .utf8
        )
        try projectFile(for: entry).write(
            to: projectURL.appending(path: "project.pbxproj"),
            atomically: true,
            encoding: .utf8
        )

        return root
    }

    private func buildAndInstall(entry: SidebarIconEntry, projectDirectory: URL) throws -> HelperBuildResult {
        let projectURL = projectDirectory.appending(path: "\(entry.helperAppName).xcodeproj", directoryHint: .isDirectory)
        let derivedDataURL = projectDirectory.appending(path: "Build", directoryHint: .isDirectory)
        let process = Process()
        let outputPipe = Pipe()

        process.executableURL = URL(fileURLWithPath: "/usr/bin/xcodebuild")
        process.arguments = [
            "-project", projectURL.path,
            "-scheme", entry.helperAppName,
            "-configuration", "Debug",
            "-derivedDataPath", derivedDataURL.path,
            "CODE_SIGN_STYLE=Manual",
            "CODE_SIGN_IDENTITY=-",
            "DEVELOPMENT_TEAM=",
            "build"
        ]
        process.standardOutput = outputPipe
        process.standardError = outputPipe

        try process.run()
        let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let log = String(decoding: outputData, as: UTF8.self)

        guard process.terminationStatus == 0 else {
            return HelperBuildResult(
                projectURL: projectDirectory,
                installedAppURL: nil,
                log: log,
                succeeded: false
            )
        }

        let builtApp = derivedDataURL
            .appending(path: "Build/Products/Debug", directoryHint: .isDirectory)
            .appending(path: "\(entry.helperAppName).app", directoryHint: .isDirectory)
        let installedApp = Self.installedAppURL(for: entry)
        let installDirectory = installedApp.deletingLastPathComponent()

        guard fileManager.fileExists(atPath: builtApp.path) else {
            throw HelperGeneratorError.builtProductMissing(builtApp.path)
        }

        try fileManager.createDirectory(at: installDirectory, withIntermediateDirectories: true)
        if fileManager.fileExists(atPath: installedApp.path) {
            try fileManager.removeItem(at: installedApp)
        }
        try fileManager.copyItem(at: builtApp, to: installedApp)

        return HelperBuildResult(
            projectURL: projectDirectory,
            installedAppURL: installedApp,
            log: log + "\nInstalled helper at \(installedApp.path)",
            succeeded: true
        )
    }

    private var appDelegateSource: String {
        """
        import Cocoa

        final class AppDelegate: NSObject, NSApplicationDelegate {
            func applicationDidFinishLaunching(_ notification: Notification) {
                // The host app intentionally has no UI. Installing it makes its
                // Finder Sync extension available in System Settings.
            }
        }
        """
    }

    private var mainSource: String {
        """
        import Cocoa

        let application = NSApplication.shared
        let delegate = AppDelegate()
        application.delegate = delegate
        application.setActivationPolicy(.accessory)
        application.run()
        """
    }

    private func finderSyncSource(for entry: SidebarIconEntry) -> String {
        """
        import Cocoa
        import FinderSync

        final class FinderSync: FIFinderSync {
            override init() {
                super.init()
                FIFinderSyncController.default().directoryURLs = [
                    URL(fileURLWithPath: \(entry.folderPath.debugDescription), isDirectory: true)
                ]
            }
        }
        """
    }

    private func appInfoPlist(for entry: SidebarIconEntry) -> String {
        """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0">
        <dict>
            <key>CFBundleDevelopmentRegion</key>
            <string>$(DEVELOPMENT_LANGUAGE)</string>
            <key>CFBundleDisplayName</key>
            <string>\(xmlEscaped(entry.displayName))</string>
            <key>CFBundleIcons</key>
            <dict>
                <key>CFBundlePrimaryIcon</key>
                <dict>
                    <key>CFBundleSymbolName</key>
                    <string>\(xmlEscaped(entry.symbolName))</string>
                </dict>
            </dict>
            <key>CFBundleExecutable</key>
            <string>$(EXECUTABLE_NAME)</string>
            <key>CFBundleIdentifier</key>
            <string>$(PRODUCT_BUNDLE_IDENTIFIER)</string>
            <key>CFBundleInfoDictionaryVersion</key>
            <string>6.0</string>
            <key>CFBundleName</key>
            <string>$(PRODUCT_NAME)</string>
            <key>CFBundlePackageType</key>
            <string>APPL</string>
            <key>CFBundleShortVersionString</key>
            <string>1.0</string>
            <key>CFBundleVersion</key>
            <string>1</string>
            <key>LSMinimumSystemVersion</key>
            <string>$(MACOSX_DEPLOYMENT_TARGET)</string>
            <key>LSUIElement</key>
            <true/>
            <key>NSPrincipalClass</key>
            <string>NSApplication</string>
        </dict>
        </plist>
        """
    }

    private func extensionInfoPlist(for entry: SidebarIconEntry) -> String {
        """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0">
        <dict>
            <key>CFBundleDevelopmentRegion</key>
            <string>$(DEVELOPMENT_LANGUAGE)</string>
            <key>CFBundleDisplayName</key>
            <string>\(xmlEscaped(entry.displayName)) Finder Extension</string>
            <key>CFBundleIcons</key>
            <dict>
                <key>CFBundlePrimaryIcon</key>
                <dict>
                    <key>CFBundleSymbolName</key>
                    <string>\(xmlEscaped(entry.symbolName))</string>
                </dict>
            </dict>
            <key>CFBundleExecutable</key>
            <string>$(EXECUTABLE_NAME)</string>
            <key>CFBundleIdentifier</key>
            <string>$(PRODUCT_BUNDLE_IDENTIFIER)</string>
            <key>CFBundleInfoDictionaryVersion</key>
            <string>6.0</string>
            <key>CFBundleName</key>
            <string>$(PRODUCT_NAME)</string>
            <key>CFBundlePackageType</key>
            <string>XPC!</string>
            <key>CFBundleShortVersionString</key>
            <string>1.0</string>
            <key>CFBundleSymbolName</key>
            <string>\(xmlEscaped(entry.symbolName))</string>
            <key>CFBundleVersion</key>
            <string>1</string>
            <key>NSExtension</key>
            <dict>
                <key>NSExtensionPointIdentifier</key>
                <string>com.apple.FinderSync</string>
                <key>NSExtensionPrincipalClass</key>
                <string>$(PRODUCT_MODULE_NAME).FinderSync</string>
            </dict>
        </dict>
        </plist>
        """
    }

    private func projectFile(for entry: SidebarIconEntry) -> String {
        let appName = entry.helperAppName
        let extensionName = "\(appName)FinderSync"
        let moduleName = SidebarIconEntry.sanitizeHelperName(extensionName)

        return """
        // !$*UTF8*$!
        {
            archiveVersion = 1;
            classes = {};
            objectVersion = 56;
            objects = {

        /* Begin PBXBuildFile section */
                A10000000000000000000001 /* AppDelegate.swift in Sources */ = {isa = PBXBuildFile; fileRef = A20000000000000000000001 /* AppDelegate.swift */; };
                A10000000000000000000002 /* main.swift in Sources */ = {isa = PBXBuildFile; fileRef = A20000000000000000000002 /* main.swift */; };
                A10000000000000000000003 /* FinderSync.swift in Sources */ = {isa = PBXBuildFile; fileRef = A20000000000000000000003 /* FinderSync.swift */; };
                A10000000000000000000004 /* \(extensionName).appex in Embed App Extensions */ = {isa = PBXBuildFile; fileRef = A20000000000000000000005 /* \(extensionName).appex */; settings = {ATTRIBUTES = (RemoveHeadersOnCopy, ); }; };
        /* End PBXBuildFile section */

        /* Begin PBXContainerItemProxy section */
                A30000000000000000000001 = {isa = PBXContainerItemProxy; containerPortal = A40000000000000000000001 /* Project object */; proxyType = 1; remoteGlobalIDString = A50000000000000000000002; remoteInfo = \(quotedPBX(extensionName)); };
        /* End PBXContainerItemProxy section */

        /* Begin PBXCopyFilesBuildPhase section */
                A60000000000000000000001 /* Embed App Extensions */ = {isa = PBXCopyFilesBuildPhase; buildActionMask = 2147483647; dstPath = ""; dstSubfolderSpec = 13; files = (A10000000000000000000004, ); name = "Embed App Extensions"; runOnlyForDeploymentPostprocessing = 0; };
        /* End PBXCopyFilesBuildPhase section */

        /* Begin PBXFileReference section */
                A20000000000000000000001 /* AppDelegate.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = AppDelegate.swift; sourceTree = "<group>"; };
                A20000000000000000000002 /* main.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = main.swift; sourceTree = "<group>"; };
                A20000000000000000000003 /* FinderSync.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = FinderSync.swift; sourceTree = "<group>"; };
                A20000000000000000000004 /* \(appName).app */ = {isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = \(quotedPBX("\(appName).app")); sourceTree = BUILT_PRODUCTS_DIR; };
                A20000000000000000000005 /* \(extensionName).appex */ = {isa = PBXFileReference; explicitFileType = "wrapper.app-extension"; includeInIndex = 0; path = \(quotedPBX("\(extensionName).appex")); sourceTree = BUILT_PRODUCTS_DIR; };
                A20000000000000000000006 /* App Info.plist */ = {isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = "<group>"; };
                A20000000000000000000007 /* Extension Info.plist */ = {isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = "<group>"; };
        /* End PBXFileReference section */

        /* Begin PBXFrameworksBuildPhase section */
                A70000000000000000000001 = {isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; };
                A70000000000000000000002 = {isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; };
        /* End PBXFrameworksBuildPhase section */

        /* Begin PBXGroup section */
                A80000000000000000000001 = {isa = PBXGroup; children = (A80000000000000000000002, A80000000000000000000003, A80000000000000000000004, ); sourceTree = "<group>"; };
                A80000000000000000000002 /* HelperApp */ = {isa = PBXGroup; children = (A20000000000000000000001, A20000000000000000000002, A20000000000000000000006, ); path = HelperApp; sourceTree = "<group>"; };
                A80000000000000000000003 /* FinderSyncExtension */ = {isa = PBXGroup; children = (A20000000000000000000003, A20000000000000000000007, ); path = FinderSyncExtension; sourceTree = "<group>"; };
                A80000000000000000000004 /* Products */ = {isa = PBXGroup; children = (A20000000000000000000004, A20000000000000000000005, ); name = Products; sourceTree = "<group>"; };
        /* End PBXGroup section */

        /* Begin PBXNativeTarget section */
                A50000000000000000000001 /* \(appName) */ = {isa = PBXNativeTarget; buildConfigurationList = B10000000000000000000001; buildPhases = (A90000000000000000000001, A70000000000000000000001, A60000000000000000000001, ); buildRules = (); dependencies = (B20000000000000000000001, ); name = \(quotedPBX(appName)); productName = \(quotedPBX(appName)); productReference = A20000000000000000000004; productType = "com.apple.product-type.application"; };
                A50000000000000000000002 /* \(extensionName) */ = {isa = PBXNativeTarget; buildConfigurationList = B10000000000000000000002; buildPhases = (A90000000000000000000002, A70000000000000000000002, ); buildRules = (); dependencies = (); name = \(quotedPBX(extensionName)); productName = \(quotedPBX(extensionName)); productReference = A20000000000000000000005; productType = "com.apple.product-type.app-extension"; };
        /* End PBXNativeTarget section */

        /* Begin PBXProject section */
                A40000000000000000000001 /* Project object */ = {isa = PBXProject; attributes = {BuildIndependentTargetsInParallel = 1; LastSwiftUpdateCheck = 2600; LastUpgradeCheck = 2600; TargetAttributes = {A50000000000000000000001 = {CreatedOnToolsVersion = 26.0; }; A50000000000000000000002 = {CreatedOnToolsVersion = 26.0; }; }; }; buildConfigurationList = B10000000000000000000003; compatibilityVersion = "Xcode 14.0"; developmentRegion = en; hasScannedForEncodings = 0; knownRegions = (en, Base, ); mainGroup = A80000000000000000000001; productRefGroup = A80000000000000000000004; projectDirPath = ""; projectRoot = ""; targets = (A50000000000000000000001, A50000000000000000000002, ); };
        /* End PBXProject section */

        /* Begin PBXSourcesBuildPhase section */
                A90000000000000000000001 = {isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = (A10000000000000000000001, A10000000000000000000002, ); runOnlyForDeploymentPostprocessing = 0; };
                A90000000000000000000002 = {isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = (A10000000000000000000003, ); runOnlyForDeploymentPostprocessing = 0; };
        /* End PBXSourcesBuildPhase section */

        /* Begin PBXTargetDependency section */
                B20000000000000000000001 = {isa = PBXTargetDependency; target = A50000000000000000000002; targetProxy = A30000000000000000000001; };
        /* End PBXTargetDependency section */

        /* Begin XCBuildConfiguration section */
                B30000000000000000000001 /* Debug app */ = {isa = XCBuildConfiguration; buildSettings = {CODE_SIGN_IDENTITY = "-"; CODE_SIGN_STYLE = Manual; COMBINE_HIDPI_IMAGES = YES; CURRENT_PROJECT_VERSION = 1; DEVELOPMENT_TEAM = ""; ENABLE_APP_SANDBOX = YES; ENABLE_HARDENED_RUNTIME = YES; INFOPLIST_FILE = HelperApp/Info.plist; MACOSX_DEPLOYMENT_TARGET = 13.0; MARKETING_VERSION = 1.0; PRODUCT_BUNDLE_IDENTIFIER = \(quotedPBX(entry.bundleID)); PRODUCT_NAME = "$(TARGET_NAME)"; SDKROOT = macosx; SWIFT_VERSION = 5.0; }; name = Debug; };
                B30000000000000000000002 /* Release app */ = {isa = XCBuildConfiguration; buildSettings = {CODE_SIGN_IDENTITY = "-"; CODE_SIGN_STYLE = Manual; COMBINE_HIDPI_IMAGES = YES; CURRENT_PROJECT_VERSION = 1; DEVELOPMENT_TEAM = ""; ENABLE_APP_SANDBOX = YES; ENABLE_HARDENED_RUNTIME = YES; INFOPLIST_FILE = HelperApp/Info.plist; MACOSX_DEPLOYMENT_TARGET = 13.0; MARKETING_VERSION = 1.0; PRODUCT_BUNDLE_IDENTIFIER = \(quotedPBX(entry.bundleID)); PRODUCT_NAME = "$(TARGET_NAME)"; SDKROOT = macosx; SWIFT_VERSION = 5.0; }; name = Release; };
                B30000000000000000000003 /* Debug extension */ = {isa = XCBuildConfiguration; buildSettings = {APPLICATION_EXTENSION_API_ONLY = YES; CODE_SIGN_IDENTITY = "-"; CODE_SIGN_STYLE = Manual; CURRENT_PROJECT_VERSION = 1; DEVELOPMENT_TEAM = ""; ENABLE_APP_SANDBOX = YES; ENABLE_HARDENED_RUNTIME = YES; INFOPLIST_FILE = FinderSyncExtension/Info.plist; LD_RUNPATH_SEARCH_PATHS = ("$(inherited)", "@executable_path/../Frameworks", "@executable_path/../../../../Frameworks", ); MACOSX_DEPLOYMENT_TARGET = 13.0; MARKETING_VERSION = 1.0; PRODUCT_BUNDLE_IDENTIFIER = \(quotedPBX("\(entry.bundleID).FinderSync")); PRODUCT_MODULE_NAME = \(quotedPBX(moduleName)); PRODUCT_NAME = "$(TARGET_NAME)"; SDKROOT = macosx; SKIP_INSTALL = YES; SWIFT_VERSION = 5.0; }; name = Debug; };
                B30000000000000000000004 /* Release extension */ = {isa = XCBuildConfiguration; buildSettings = {APPLICATION_EXTENSION_API_ONLY = YES; CODE_SIGN_IDENTITY = "-"; CODE_SIGN_STYLE = Manual; CURRENT_PROJECT_VERSION = 1; DEVELOPMENT_TEAM = ""; ENABLE_APP_SANDBOX = YES; ENABLE_HARDENED_RUNTIME = YES; INFOPLIST_FILE = FinderSyncExtension/Info.plist; LD_RUNPATH_SEARCH_PATHS = ("$(inherited)", "@executable_path/../Frameworks", "@executable_path/../../../../Frameworks", ); MACOSX_DEPLOYMENT_TARGET = 13.0; MARKETING_VERSION = 1.0; PRODUCT_BUNDLE_IDENTIFIER = \(quotedPBX("\(entry.bundleID).FinderSync")); PRODUCT_MODULE_NAME = \(quotedPBX(moduleName)); PRODUCT_NAME = "$(TARGET_NAME)"; SDKROOT = macosx; SKIP_INSTALL = YES; SWIFT_VERSION = 5.0; }; name = Release; };
                B30000000000000000000005 /* Debug project */ = {isa = XCBuildConfiguration; buildSettings = {CLANG_ENABLE_MODULES = YES; MACOSX_DEPLOYMENT_TARGET = 13.0; SDKROOT = macosx; SWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG; SWIFT_OPTIMIZATION_LEVEL = "-Onone"; }; name = Debug; };
                B30000000000000000000006 /* Release project */ = {isa = XCBuildConfiguration; buildSettings = {CLANG_ENABLE_MODULES = YES; MACOSX_DEPLOYMENT_TARGET = 13.0; SDKROOT = macosx; SWIFT_COMPILATION_MODE = wholemodule; }; name = Release; };
        /* End XCBuildConfiguration section */

        /* Begin XCConfigurationList section */
                B10000000000000000000001 = {isa = XCConfigurationList; buildConfigurations = (B30000000000000000000001, B30000000000000000000002, ); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; };
                B10000000000000000000002 = {isa = XCConfigurationList; buildConfigurations = (B30000000000000000000003, B30000000000000000000004, ); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; };
                B10000000000000000000003 = {isa = XCConfigurationList; buildConfigurations = (B30000000000000000000005, B30000000000000000000006, ); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; };
        /* End XCConfigurationList section */
            };
            rootObject = A40000000000000000000001;
        }
        """
    }

    private func quotedPBX(_ value: String) -> String {
        "\"\(value.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\""))\""
    }

    private func xmlEscaped(_ value: String) -> String {
        value
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&apos;")
    }
}

enum HelperGeneratorError: LocalizedError {
    case builtProductMissing(String)

    var errorDescription: String? {
        switch self {
        case .builtProductMissing(let path):
            "xcodebuild succeeded, but the helper app was not found at \(path)."
        }
    }
}
