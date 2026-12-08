import Foundation

protocol FilterPackagesUseCaseProtocol: Sendable {
    func filter(packages: [BrewPackage], query: String, category: PackageCategory?) -> [BrewPackage]
}

final class FilterPackagesUseCase: FilterPackagesUseCaseProtocol {
    init() {}

    func filter(packages: [BrewPackage], query: String, category: PackageCategory?) -> [BrewPackage] {
        var result = packages
        // `nil` means "every category". Other used to be excluded here, which
        // made selecting the "Other" category show the whole catalog.
        if let category {
            result = result.filter { $0.category == category }
        }

        let cleanQuery = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !cleanQuery.isEmpty {
            result = result.filter {
                $0.name.lowercased().contains(cleanQuery) ||
                $0.displayName.lowercased().contains(cleanQuery) ||
                $0.desc.lowercased().contains(cleanQuery)
            }
        }
        return result
    }
}
