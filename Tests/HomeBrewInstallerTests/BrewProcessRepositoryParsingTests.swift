import XCTest
@testable import HomeBrewInstaller

final class BrewProcessRepositoryParsingTests: XCTestCase {
    /// `brew outdated --quiet` still prints auto-update notices and warning
    /// blocks, which used to be counted as outdated packages (inflating the
    /// sidebar badge by ~10).
    func testParseIgnoresAutoUpdateAndWarningLines() {
        let output = """
        ==> Auto-updating Homebrew...
        ==> Auto-updated Homebrew!
        Updated 1 tap (homebrew/core).
        ==> New Formulae
        revdiff: TUI for reviewing diffs, files, and documents with inline annotations
        Warning: Calling `postflight` is deprecated! Use `postflight_steps` instead.
        Report this issue to the kernel-hunter/homebrew-boost tap:
          https://github.com/kernel-hunter/homebrew-boost/issues
        sevenzip
        openssl@3
        node
        """

        XCTAssertEqual(
            BrewProcessRepositoryImpl.parsePackageNames(output),
            ["sevenzip", "openssl@3", "node"]
        )
    }

    func testParseDropsBlankLinesAndDuplicates() {
        let output = "wget\n\nwget\n\njq\n"
        XCTAssertEqual(BrewProcessRepositoryImpl.parsePackageNames(output), ["wget", "jq"])
    }

    /// Tap-qualified formulae are real packages and must survive parsing; URLs
    /// and file paths in brew's warnings must not.
    func testParseKeepsTapQualifiedNamesAndDropsPaths() {
        let output = """
        supabase/tap/supabase
        claude-code
          https://github.com/kernel-hunter/homebrew-boost/issues
          /opt/homebrew/Library/Taps/x/y/Casks/boost.rb:36
        """

        XCTAssertEqual(
            BrewProcessRepositoryImpl.parsePackageNames(output),
            ["supabase/tap/supabase", "claude-code"]
        )
    }

    func testParseKeepsCaskTokens() {
        let output = "1password-cli\nvisual-studio-code\nfirefox@developer-edition\n"
        XCTAssertEqual(
            BrewProcessRepositoryImpl.parsePackageNames(output),
            ["1password-cli", "visual-studio-code", "firefox@developer-edition"]
        )
    }
}
