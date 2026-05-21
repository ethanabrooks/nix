# cmux + ethan Remote Workflow

## Quick Reference

| Action | How |
|--------|-----|
| New/attach CC session | Cmd+Shift+C — fzf picker + free-text input |
| New CX session | Command Palette > "New CX Session" |
| Open VSCode for session | Cmd+Shift+V |
| Open copied path in VSCode | Cmd+Shift+E — opens clipboard path on ethan |
| Open shell on ethan | Command Palette > "Shell on ethan" |
| Cmd-click file path | Opens in VSCode with workspace (local or remote) |

## Starting a Session (Cmd+Shift+C)

1. Press **Cmd+Shift+C**
2. If existing tmux windows are found, an fzf picker appears — select one to attach, or type a new name to create
3. If no tmux server is running, you're prompted for a name
4. cmux creates a workspace with:
   - **Left pane (65%)**: Terminal SSH'd to ethan, attached to tmux
   - **Right pane (35%)**: Browser tab + Shell tab

## Cmd-Click on File Paths

Ghostty's shell integration detects file paths in terminal output. Cmd-click opens them in VSCode:

- **Local paths**: Opens with git root as workspace
- **Remote paths (over SSH)**: Opens via VSCode Remote SSH with the git root as workspace

This works with any command that prints file paths — `find`, `rg --no-heading`, `git diff`, etc.

**Tip**: Use `rg --no-heading` instead of `rg` to make every match line cmd-clickable (each line includes the full file path).

## Opening a Copied Path (Cmd+Shift+E)

1. Select and copy a remote file path from the terminal
2. Press **Cmd+Shift+E**
3. The script SSHs to ethan, gets the active tmux pane's CWD as workspace, and opens the file in VSCode

## Persistence

**tmux is the persistence layer, not cmux.** When you close your laptop, tmux on ethan keeps running. Reattach with Cmd+Shift+C.

## New Machine Setup

1. Install cmux.app manually
2. Install VSCode (ensure `/usr/local/bin/code` exists)
3. Clone `~/nix` and run `home-manager switch --flake ~/nix`
4. Set up duti defaults (see below)

### duti: Set VSCode as Default Editor

duti sets VSCode as the default app for source files, so cmd-click opens VSCode instead of TextEdit:

```bash
duti -s com.microsoft.VSCode public.plain-text all
duti -s com.microsoft.VSCode .py all
duti -s com.microsoft.VSCode .js all
duti -s com.microsoft.VSCode .ts all
duti -s com.microsoft.VSCode .tsx all
duti -s com.microsoft.VSCode .jsx all
duti -s com.microsoft.VSCode .json all
duti -s com.microsoft.VSCode .yaml all
duti -s com.microsoft.VSCode .yml all
duti -s com.microsoft.VSCode .toml all
duti -s com.microsoft.VSCode .md all
duti -s com.microsoft.VSCode .sh all
duti -s com.microsoft.VSCode .lua all
duti -s com.microsoft.VSCode .conf all
duti -s com.microsoft.VSCode .cfg all
duti -s com.microsoft.VSCode .ini all
duti -s com.microsoft.VSCode .html all
duti -s com.microsoft.VSCode .css all
```

Note: `.nix` files have a dynamic UTI that duti can't set. macOS will show a "no application set" dialog on first open — choose VSCode and check "Always Open With".

## Keyboard Shortcuts

| Shortcut | Action |
|----------|--------|
| Cmd+Shift+C | New/attach CC session |
| Cmd+Shift+V | Open VSCode for session |
| Cmd+Shift+E | Open clipboard path in VSCode on ethan |

## Files

| Path | Purpose |
|------|---------|
| `~/.config/cmux/cmux.json` | Main config: actions, shortcuts, commands |
| `~/.config/cmux/bin/ethan-open` | Session workspace launcher |
| `~/.config/cmux/bin/ethan-sessions` | Interactive session picker |
| `~/.config/cmux/bin/ethan-vscode` | VSCode launcher |
| `~/.config/cmux/bin/ethan-editor` | Cmd-click handler (preferredEditor) |
| `~/.config/cmux/bin/ethan-open-selection` | Clipboard path opener |
| `~/bin/cmux` | Symlink to cmux CLI |

## Known Limitations

1. **`.nix` files show "no application set" dialog** on first cmd-click. Choose VSCode and check "Always Open With".

2. **cmux SSH workspaces don't install the remote daemon.** For local dev server previews, use standard SSH port forwarding: `ssh -L 8080:localhost:8080 ethan`.

3. **Workspaces are disposable.** cmux workspaces don't persist across restarts. Reattach with Cmd+Shift+C — the underlying tmux sessions on ethan are unaffected.
