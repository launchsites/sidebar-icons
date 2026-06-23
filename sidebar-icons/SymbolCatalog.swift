import AppKit
import Foundation

enum SymbolCatalog {
    static let names: [String] = {
        let candidates = [
            "folder", "folder.fill", "folder.badge.plus", "folder.badge.minus", "folder.badge.gearshape",
            "folder.badge.person.crop", "folder.badge.questionmark", "folder.circle", "folder.circle.fill",
            "archivebox", "archivebox.fill", "tray", "tray.fill", "shippingbox", "shippingbox.fill",
            "doc", "doc.fill", "doc.text", "doc.text.fill", "doc.richtext", "doc.plaintext", "doc.on.doc",
            "doc.on.doc.fill", "doc.badge.plus", "doc.badge.gearshape", "document", "text.document",
            "books.vertical", "books.vertical.fill", "book", "book.fill", "bookmark", "bookmark.fill",
            "newspaper", "newspaper.fill", "magazine", "magazine.fill", "note", "note.text",
            "photo", "photo.fill", "photo.on.rectangle", "photo.stack", "photo.artframe", "camera", "camera.fill",
            "video", "video.fill", "film", "film.fill", "play.rectangle", "play.rectangle.fill",
            "music.note", "music.note.list", "music.quarternote.3", "headphones", "hifispeaker", "radio",
            "mic", "mic.fill", "waveform", "waveform.circle", "guitars", "pianokeys",
            "desktopcomputer", "laptopcomputer", "macbook", "macmini", "macpro.gen3", "display", "display.2",
            "iphone", "ipad", "applewatch", "visionpro", "keyboard", "printer", "scanner",
            "externaldrive", "externaldrive.fill", "externaldrive.badge.plus", "internaldrive", "opticaldiscdrive",
            "server.rack", "network", "point.3.connected.trianglepath.dotted", "cpu", "memorychip", "computermouse",
            "icloud", "icloud.fill", "icloud.and.arrow.up", "icloud.and.arrow.down", "cloud", "cloud.fill",
            "cloud.sun", "cloud.rain", "cloud.bolt", "arrow.triangle.2.circlepath.icloud",
            "globe", "globe.americas", "globe.europe.africa", "globe.asia.australia", "safari", "link", "network.badge.shield.half.filled",
            "house", "house.fill", "building.2", "building.2.fill", "storefront", "storefront.fill", "office", "door.left.hand.open",
            "person", "person.fill", "person.2", "person.2.fill", "person.3", "person.crop.circle", "person.crop.square",
            "figure.walk", "figure.run", "figure.hiking", "figure.wave", "figure.child", "figure.2.and.child.holdinghands",
            "heart", "heart.fill", "star", "star.fill", "flag", "flag.fill", "tag", "tag.fill", "gift", "gift.fill",
            "bolt", "bolt.fill", "flame", "flame.fill", "drop", "drop.fill", "leaf", "leaf.fill", "tree", "tree.fill",
            "sun.max", "sun.max.fill", "moon", "moon.fill", "sparkles", "snowflake", "wind", "tornado",
            "lock", "lock.fill", "lock.open", "key", "key.fill", "shield", "shield.fill", "checkmark.shield", "exclamationmark.shield",
            "eye", "eye.fill", "eye.slash", "hand.raised", "hand.raised.fill", "checkmark.seal", "checkmark.seal.fill",
            "gearshape", "gearshape.fill", "wrench.and.screwdriver", "wrench.adjustable", "hammer", "hammer.fill", "screwdriver", "paintbrush",
            "terminal", "apple.terminal", "chevron.left.forwardslash.chevron.right", "curlybraces", "swift", "xcode", "ladybug", "ant",
            "square.stack.3d.up", "square.stack.3d.up.fill", "cube", "cube.fill", "shippingbox.and.arrow.backward",
            "calendar", "calendar.circle", "clock", "clock.fill", "timer", "stopwatch", "alarm", "hourglass",
            "envelope", "envelope.fill", "paperplane", "paperplane.fill", "message", "message.fill", "bubble.left", "bubble.left.fill",
            "phone", "phone.fill", "mail", "at", "bell", "bell.fill", "megaphone", "megaphone.fill",
            "cart", "cart.fill", "bag", "bag.fill", "creditcard", "creditcard.fill", "banknote", "dollarsign.circle", "sterlingsign.circle",
            "chart.bar", "chart.bar.fill", "chart.line.uptrend.xyaxis", "chart.pie", "chart.xyaxis.line", "tablecells", "list.bullet.rectangle",
            "map", "map.fill", "mappin", "mappin.circle", "location", "location.fill", "signpost.right", "binoculars", "safari.fill",
            "car", "car.fill", "bus", "tram", "airplane", "ferry", "bicycle", "scooter", "fuelpump", "steeringwheel",
            "briefcase", "briefcase.fill", "backpack", "backpack.fill", "suitcase", "suitcase.fill", "case", "case.fill",
            "hammer.circle", "graduationcap", "graduationcap.fill", "theatermasks", "paintpalette", "paintpalette.fill", "gamecontroller", "gamecontroller.fill",
            "fork.knife", "cup.and.saucer", "cup.and.saucer.fill", "takeoutbag.and.cup.and.straw", "wineglass", "birthday.cake",
            "cross.case", "cross.case.fill", "pills", "pills.fill", "stethoscope", "bandage", "heart.text.square", "waveform.path.ecg",
            "pawprint", "pawprint.fill", "dog", "cat", "bird", "fish", "tortoise", "hare", "ladybug.fill",
            "mountain.2", "mountain.2.fill", "beach.umbrella", "tent", "water.waves", "sailboat", "anchor", "fossil.shell",
            "lightbulb", "lightbulb.fill", "power", "battery.100", "bolt.batteryblock", "cable.connector", "wifi", "antenna.radiowaves.left.and.right",
            "plus", "minus", "checkmark", "xmark", "questionmark", "exclamationmark", "info", "ellipsis", "line.3.horizontal",
            "plus.circle", "minus.circle", "checkmark.circle", "xmark.circle", "questionmark.circle", "exclamationmark.triangle", "info.circle",
            "arrow.up", "arrow.down", "arrow.left", "arrow.right", "arrow.clockwise", "arrow.counterclockwise", "arrow.triangle.2.circlepath",
            "rectangle.stack", "rectangle.stack.fill", "square.grid.2x2", "square.grid.3x3", "list.bullet", "sidebar.left", "sidebar.right"
        ]

        return Array(Set(candidates))
            .filter { NSImage(systemSymbolName: $0, accessibilityDescription: nil) != nil }
            .sorted()
    }()
}
