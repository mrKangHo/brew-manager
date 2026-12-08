import Foundation

enum PackageKind: String, CaseIterable, Identifiable, Hashable {
    case formula = "Formulae"
    case cask = "Apps (Cask)"
    var id: String { rawValue }
}

struct BrewPackage: Identifiable, Hashable {
    var id: String { "\(kind.rawValue)-\(name)" }
    let name: String
    let displayName: String
    let desc: String
    let kind: PackageKind
    let homepage: String?

    /// Resolved once on creation. Categorization scans ~120 keyword tokens,
    /// which is far too much work to repeat on every SwiftUI render.
    let category: PackageCategory

    init(name: String, displayName: String, desc: String, kind: PackageKind, homepage: String?) {
        self.name = name
        self.displayName = displayName
        self.desc = desc
        self.kind = kind
        self.homepage = homepage
        self.category = PackageCategory.categorize(name: name, displayName: displayName, desc: desc)
    }

    var iconURL: URL? {
        guard let homepage, let host = URL(string: homepage)?.host else { return nil }
        return URL(string: "https://www.google.com/s2/favicons?sz=64&domain=\(host)")
    }
}

enum InstallState: Equatable {
    case notInstalled
    case installed
    case working(String)
    case failed(String)
    case permissionNeeded(String)
}
