import AppKit

enum LaunchTool: String {
    case claude
    case codex
    case visualStudioCode = "vscode"
}

private struct LaunchRequest {
    let tool: LaunchTool
    let target: URL

    init?(url: URL) {
        guard
            url.scheme == "openwithai",
            url.host == "open",
            let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
            let toolValue = components.queryItems?.first(where: { $0.name == "tool" })?.value,
            let tool = LaunchTool(rawValue: toolValue),
            let path = components.queryItems?.first(where: { $0.name == "path" })?.value,
            path.hasPrefix("/")
        else {
            return nil
        }

        self.tool = tool
        target = URL(fileURLWithPath: path).standardizedFileURL
    }
}

@MainActor
enum ToolLauncher {
    static func handle(_ requestURL: URL) {
        guard let request = LaunchRequest(url: requestURL) else {
            showError(title: "Couldn’t open that item", message: "The Finder extension sent an invalid request.")
            return
        }

        switch request.tool {
        case .visualStudioCode:
            openInVisualStudioCode(request.target)
        case .claude, .codex:
            openInTerminal(request.tool, target: request.target)
        }
    }

    private static func openInVisualStudioCode(_ target: URL) {
        guard let applicationURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.microsoft.VSCode") else {
            showError(title: "Visual Studio Code isn’t installed", message: "Install Visual Studio Code, then try again.")
            return
        }

        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true

        NSWorkspace.shared.open(
            [target],
            withApplicationAt: applicationURL,
            configuration: configuration
        ) { _, error in
            if let error {
                Task { @MainActor in
                    showError(title: "Couldn’t open Visual Studio Code", message: error.localizedDescription)
                }
            }
        }
    }

    private static func openInTerminal(_ tool: LaunchTool, target: URL) {
        let command: String
        switch tool {
        case .claude:
            command = "claude"
        case .codex:
            command = "codex"
        case .visualStudioCode:
            return
        }

        let workingDirectory = workingDirectory(for: target)

        do {
            let scriptURL = try makeCommandScript(command: command, workingDirectory: workingDirectory)
            guard NSWorkspace.shared.open(scriptURL) else {
                throw LaunchError.noTerminalHandler
            }
        } catch {
            showError(title: "Couldn’t open \(command)", message: error.localizedDescription)
        }
    }

    private static func workingDirectory(for target: URL) -> URL {
        var isDirectory: ObjCBool = false
        if FileManager.default.fileExists(atPath: target.path, isDirectory: &isDirectory), isDirectory.boolValue {
            return target
        }

        return target.deletingLastPathComponent()
    }

    private static func makeCommandScript(command: String, workingDirectory: URL) throws -> URL {
        let scriptsDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("OpenWithAI", isDirectory: true)

        try FileManager.default.createDirectory(
            at: scriptsDirectory,
            withIntermediateDirectories: true,
            attributes: nil
        )

        let scriptURL = scriptsDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("command")

        let script = """
        #!/bin/zsh
        /bin/rm -f -- \(shellQuote(scriptURL.path))
        export OPEN_WITH_AI_DIRECTORY=\(shellQuote(workingDirectory.path))
        export OPEN_WITH_AI_COMMAND=\(shellQuote(command))

        exec /bin/zsh -lic '
        cd -- "$OPEN_WITH_AI_DIRECTORY" || {
          echo "Could not open: $OPEN_WITH_AI_DIRECTORY"
          exec /bin/zsh -l
        }

        if ! command -v "$OPEN_WITH_AI_COMMAND" >/dev/null 2>&1; then
          echo "$OPEN_WITH_AI_COMMAND was not found in PATH."
          echo "Install it or add it to your shell PATH, then try again."
          exec /bin/zsh -l
        fi

        exec "$OPEN_WITH_AI_COMMAND"
        '
        """

        try script.write(to: scriptURL, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o700],
            ofItemAtPath: scriptURL.path
        )

        return scriptURL
    }

    private static func shellQuote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    private static func showError(title: String, message: String) {
        NSApplication.shared.activate(ignoringOtherApps: true)

        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = title
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}

private enum LaunchError: LocalizedError {
    case noTerminalHandler

    var errorDescription: String? {
        switch self {
        case .noTerminalHandler:
            return "No application is configured to open .command files. Set a terminal application as the default handler and try again."
        }
    }
}
