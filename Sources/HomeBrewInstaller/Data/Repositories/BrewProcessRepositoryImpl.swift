import Foundation

final class BrewProcessRepositoryImpl: BrewProcessRepositoryProtocol {
    private let cliService: BrewCLIExecutionService

    init(cliService: BrewCLIExecutionService = .shared) {
        self.cliService = cliService
    }

    var candidatePaths: [String] {
        BrewCLIExecutionService.candidatePaths
    }

    func findBrewExecutable() -> String? {
        cliService.findExecutable()
    }

    func getBrewVersion(brewPath: String) async -> String {
        let res = await cliService.run(brewPath, ["--version"])
        return res.output.components(separatedBy: "\n").first ?? ""
    }

    /// `brew` mixes progress and warning lines into the same stream as the
    /// names (auto-update notices, "==> New Formulae", deprecation warnings
    /// with indented URLs). Package names are single tokens, so anything with
    /// whitespace or a header marker is not a package.
    static func parsePackageNames(_ text: String) -> Set<String> {
        // `/` keeps tap-qualified names such as `supabase/tap/supabase`.
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789@+._-/")
        return Set(text.split(separator: "\n").compactMap { line -> String? in
            let name = line.trimmingCharacters(in: .whitespaces)
            guard !name.isEmpty,
                  name.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { return nil }
            return name
        })
    }

    func listInstalled(brewPath: String) async -> (formulae: Set<String>, casks: Set<String>) {
        async let f = cliService.run(brewPath, ["list", "--formula"]).output
        async let c = cliService.run(brewPath, ["list", "--cask"]).output
        let (formulaeText, casksText) = await (f, c)
        return (Self.parsePackageNames(formulaeText), Self.parsePackageNames(casksText))
    }

    func listOutdated(brewPath: String) async -> (formulae: Set<String>, casks: Set<String>) {
        async let f = cliService.run(brewPath, ["outdated", "--formula", "--quiet"]).output
        async let c = cliService.run(brewPath, ["outdated", "--cask", "--quiet"]).output
        let (formulaeText, casksText) = await (f, c)
        return (Self.parsePackageNames(formulaeText), Self.parsePackageNames(casksText))
    }

    func runPackageAction(brewPath: String, action: String, package: BrewPackage) async -> (output: String, success: Bool, needsSudo: Bool, isPermissionError: Bool) {
        var args = [action]
        if package.kind == .cask { args.append("--cask") }
        args.append(package.name)

        var result = await cliService.run(brewPath, args)
        var needsSudo = false
        if !result.success && cliService.isSudoPasswordNeeded(result.output) {
            needsSudo = true
            result = await cliService.runElevated(brewPath, args)
        }
        let isPerm = cliService.isPermissionError(result.output)
        return (result.output, result.success, needsSudo, isPerm)
    }

    func runUpgradeAll(brewPath: String, upgradeFormulae: Bool, upgradeCasks: Bool) async -> (output: String, success: Bool) {
        var outputs: [String] = []
        var success = true
        if upgradeFormulae {
            let result = await cliService.run(brewPath, ["upgrade", "--formula"])
            outputs.append(result.output)
            success = success && result.success
        }
        if upgradeCasks {
            let result = await cliService.run(brewPath, ["upgrade", "--cask"])
            outputs.append(result.output)
            success = success && result.success
        }
        return (outputs.joined(separator: "\n"), success)
    }

    func installHomebrew() async -> (output: String, success: Bool) {
        let script = """
        export NONINTERACTIVE=1
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        """
        let escaped = script
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        let osaScript = "do shell script \"\(escaped)\" with administrator privileges"
        return await cliService.run("/usr/bin/osascript", ["-e", osaScript])
    }
}
