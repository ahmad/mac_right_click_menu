# Open with AI

A small macOS menu-bar app with a Finder Sync extension. It adds one Finder context-menu submenu:

- **Open with**
  - Claude
  - Codex
  - VS Code

It works when you right-click a file, a folder, or the empty background of a Finder window. Claude and Codex open in the terminal application registered for `.command` files. A folder becomes the working directory; a file uses its containing folder. VS Code receives the selected file or folder directly.

## Requirements

- macOS 13 or newer
- Xcode
- `claude` and/or `codex` available in your login shell's `PATH`
- Visual Studio Code installed with bundle identifier `com.microsoft.VSCode`

## Run it

1. Open `OpenWithAI.xcodeproj` in Xcode.
2. Select the **OpenWithAI** scheme and **My Mac**.
3. Run the app.
4. Click the terminal icon in the menu bar and choose **Enable Finder Extension…**.
5. Enable **Open with AI Finder Extension** in macOS System Settings.
6. Relaunch Finder if the menu does not appear immediately: Option-right-click Finder in the Dock, then choose **Relaunch**.

The containing app needs to remain installed in a stable location for Finder to keep the extension registered. For everyday use, copy the built **Open with AI.app** into `/Applications`, launch it once, and enable the extension there.

## Terminal behavior

macOS does not expose a universal “default terminal” API. The app creates a short-lived `.command` file and asks Launch Services to open it, so it uses whichever application is registered to handle `.command` files. The script deletes itself immediately, changes to the requested directory, loads the normal zsh login/interactive environment, and launches `claude` or `codex`.
