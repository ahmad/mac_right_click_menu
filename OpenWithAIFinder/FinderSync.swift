import Cocoa
import FinderSync
import OSLog

final class FinderSync: FIFinderSync {
    private let logger = Logger(
        subsystem: "com.local.OpenWithAI.FinderSync",
        category: "Launcher"
    )

    private enum Tool: String, CaseIterable {
        case claude
        case codex
        case visualStudioCode = "vscode"

        var title: String {
            switch self {
            case .claude:
                return "Claude"
            case .codex:
                return "Codex"
            case .visualStudioCode:
                return "VS Code"
            }
        }
    }

    override init() {
        super.init()

        // Watching the filesystem root makes the contextual menu available in
        // every local Finder folder, including when the window background is clicked.
        FIFinderSyncController.default().directoryURLs = [
            URL(fileURLWithPath: "/", isDirectory: true)
        ]
    }

    override func menu(for menuKind: FIMenuKind) -> NSMenu? {
        guard let target = targetURL(for: menuKind) else {
            return nil
        }

        let menu = NSMenu()
        let openWithItem = NSMenuItem(title: "Open with", action: nil, keyEquivalent: "")
        let submenu = NSMenu(title: "Open with")

        for tool in Tool.allCases {
            let item = NSMenuItem(
                title: tool.title,
                action: action(for: tool),
                keyEquivalent: ""
            )
            item.target = self
            submenu.addItem(item)
        }

        openWithItem.submenu = submenu
        menu.addItem(openWithItem)
        return menu
    }

    private func targetURL(for menuKind: FIMenuKind) -> URL? {
        let controller = FIFinderSyncController.default()

        switch menuKind {
        case .contextualMenuForItems:
            return controller.selectedItemURLs()?.first ?? controller.targetedURL()
        case .contextualMenuForContainer:
            return controller.targetedURL()
        default:
            return nil
        }
    }

    private func requestURL(tool: Tool, target: URL) -> URL? {
        var components = URLComponents()
        components.scheme = "openwithai"
        components.host = "open"
        components.queryItems = [
            URLQueryItem(name: "tool", value: tool.rawValue),
            URLQueryItem(name: "path", value: target.path)
        ]
        return components.url
    }

    private func action(for tool: Tool) -> Selector {
        switch tool {
        case .claude:
            return #selector(openClaude(_:))
        case .codex:
            return #selector(openCodex(_:))
        case .visualStudioCode:
            return #selector(openVisualStudioCode(_:))
        }
    }

    @objc private func openClaude(_ sender: NSMenuItem) {
        launch(.claude)
    }

    @objc private func openCodex(_ sender: NSMenuItem) {
        launch(.codex)
    }

    @objc private func openVisualStudioCode(_ sender: NSMenuItem) {
        launch(.visualStudioCode)
    }

    private func launch(_ tool: Tool) {
        let controller = FIFinderSyncController.default()
        guard
            let target = controller.targetedURL() ?? controller.selectedItemURLs()?.first,
            let requestURL = requestURL(tool: tool, target: target)
        else {
            logger.error("Finder did not provide a target for \(tool.rawValue, privacy: .public)")
            return
        }

        if NSWorkspace.shared.open(requestURL) {
            logger.notice("Opened \(tool.rawValue, privacy: .public) through the host app")
        } else {
            logger.error("macOS rejected the \(tool.rawValue, privacy: .public) host-app request")
        }
    }
}
