import Testing
@testable import Sidebar_Icons

struct SidebarIconsTests {
    @Test
    func helperNamesAreSanitized() {
        #expect(SidebarIconEntry.sanitizeHelperName("My Vault!") == "MyVault")
        #expect(SidebarIconEntry.sanitizeHelperName("---") == "SidebarIconHelper")
    }

    @Test
    func bundleIdentifiersAreSanitized() {
        #expect(
            SidebarIconEntry.sanitizeBundleID("com.example.Sidebar Icons.Helper")
                == "com.example.SidebarIcons.Helper"
        )
    }

    @Test
    func newEntriesHaveUniqueBundleIdentifiers() {
        let first = SidebarIconEntry.newEntry(existingBundleIDs: [])
        let second = SidebarIconEntry.newEntry(existingBundleIDs: [first.bundleID])

        #expect(first.bundleID != second.bundleID)
    }
}
