import XCTest
@testable import HomeBrewInstaller

final class BrewCLIExecutionServiceTests: XCTestCase {
    private let cli = BrewCLIExecutionService()

    func testShortOutput() async {
        let result = await cli.run("/bin/echo", ["hello"])
        XCTAssertTrue(result.success)
        XCTAssertEqual(result.output.trimmingCharacters(in: .whitespacesAndNewlines), "hello")
    }

    /// Regression: output used to be read only after the process terminated, so
    /// anything past the pipe buffer (~64KB) blocked the child forever. Brew
    /// installs and upgrades routinely produce far more than that.
    func testLargeOutputDoesNotDeadlock() async {
        let bytes = 2_000_000
        let result = await cli.run("/bin/sh", ["-c", "/usr/bin/yes | /usr/bin/head -c \(bytes)"])
        XCTAssertTrue(result.success)
        XCTAssertEqual(result.output.utf8.count, bytes)
    }

    /// Regression: draining with a readability handler could snapshot the
    /// buffer while a chunk had been taken out of the pipe but not yet stored,
    /// so short commands intermittently came back empty.
    func testShortOutputIsNeverLostAcrossRepeatedRuns() async {
        for iteration in 0..<40 {
            let result = await cli.run("/bin/echo", ["hi"])
            XCTAssertEqual(
                result.output.trimmingCharacters(in: .whitespacesAndNewlines),
                "hi",
                "empty or truncated output on iteration \(iteration)"
            )
        }
    }

    func testNonZeroExitIsReportedAsFailure() async {
        let result = await cli.run("/bin/sh", ["-c", "exit 3"])
        XCTAssertFalse(result.success)
    }

    func testMissingExecutableIsHandled() async {
        let result = await cli.run("/nonexistent/brew", ["--version"])
        XCTAssertFalse(result.success)
    }
}
