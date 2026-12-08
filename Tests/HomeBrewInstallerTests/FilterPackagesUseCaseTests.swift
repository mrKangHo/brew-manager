import XCTest
@testable import HomeBrewInstaller

final class FilterPackagesUseCaseTests: XCTestCase {
    private let useCase = FilterPackagesUseCase()

    private let code = BrewPackage(
        name: "visual-studio-code",
        displayName: "Visual Studio Code",
        desc: "Open-source code editor",
        kind: .cask,
        homepage: "https://code.visualstudio.com"
    )
    private let mystery = BrewPackage(
        name: "zzzqqq",
        displayName: "Zzzqqq",
        desc: "qqq",
        kind: .formula,
        homepage: nil
    )

    func testCategoryIsComputedAtCreation() {
        XCTAssertEqual(code.category, .developer)
        XCTAssertEqual(mystery.category, .other)
    }

    func testNilCategoryKeepsEverything() {
        let result = useCase.filter(packages: [code, mystery], query: "", category: nil)
        XCTAssertEqual(result.count, 2)
    }

    /// Selecting the Other category used to behave like "no filter" and show
    /// the entire catalog.
    func testOtherCategoryFiltersToUncategorizedPackages() {
        let result = useCase.filter(packages: [code, mystery], query: "", category: .other)
        XCTAssertEqual(result.map(\.name), ["zzzqqq"])
    }

    func testCategoryMatch() {
        let result = useCase.filter(packages: [code, mystery], query: "", category: .developer)
        XCTAssertEqual(result.map(\.name), ["visual-studio-code"])
    }

    func testQueryMatchesNameAndDisplayNameAndDescription() {
        XCTAssertEqual(useCase.filter(packages: [code, mystery], query: "ZZZQQQ", category: nil).count, 1)
        XCTAssertEqual(useCase.filter(packages: [code, mystery], query: "Open-source", category: nil).count, 1)
        XCTAssertEqual(useCase.filter(packages: [code, mystery], query: "  ", category: nil).count, 2)
        XCTAssertEqual(useCase.filter(packages: [code, mystery], query: "nothing-matches", category: nil).count, 0)
    }
}
