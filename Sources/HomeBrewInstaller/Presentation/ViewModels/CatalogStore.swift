import Foundation

@MainActor
final class CatalogStore: ObservableObject {
    @Published var formulae: [BrewPackage] = []
    @Published var casks: [BrewPackage] = []
    @Published var ranks: [String: Int] = [:]
    @Published var isLoading = false
    @Published var loadError: String?

    private let fetchCatalogUseCase: FetchCatalogUseCaseProtocol
    private let filterPackagesUseCase: FilterPackagesUseCaseProtocol

    init(
        fetchCatalogUseCase: FetchCatalogUseCaseProtocol = AppDIContainer.shared.fetchCatalogUseCase,
        filterPackagesUseCase: FilterPackagesUseCaseProtocol = AppDIContainer.shared.filterPackagesUseCase
    ) {
        self.fetchCatalogUseCase = fetchCatalogUseCase
        self.filterPackagesUseCase = filterPackagesUseCase
    }

    /// - Parameter force: re-run the load even when a catalog is already held,
    ///   so a failed first attempt can be retried without restarting the app.
    func load(force: Bool = false) async {
        guard !isLoading else { return }
        if !force && (!formulae.isEmpty || !casks.isEmpty) { return }

        isLoading = true
        loadError = nil

        async let catalogResult = fetchCatalogUseCase.execute()
        async let rankResult = fetchCatalogUseCase.fetchPopularityRanks()
        let result = await catalogResult
        ranks = await rankResult

        formulae = result.formulae
        casks = result.casks
        isLoading = false

        if !result.success && formulae.isEmpty && casks.isEmpty {
            loadError = L("목록을 불러오지 못했습니다. 네트워크 연결을 확인해 주세요.")
        }
    }

    func filter(packages: [BrewPackage], query: String, category: PackageCategory?) -> [BrewPackage] {
        filterPackagesUseCase.filter(packages: packages, query: query, category: category)
    }
}
