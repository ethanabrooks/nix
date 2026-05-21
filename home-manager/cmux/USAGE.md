# cmux + ethan Remote Workflow

## Quick Reference

| Action | How |
|--------|-----|
| New CC session | Cmd+Shift+C, or Command Palette > "New CC Session" |
| New CX session | Command Palette > "New CX Session" |
| Attach existing session | Cmd+Shift+A, or Command Palette > "Attach Session" |
| Open VSCode for session | Cmd+Shift+V, or Command Palette > "VSCode on ethan" |
| Open shell on ethan | Command Palette > "Shell on ethan" |
| Quick SSH workspace | `cmux ssh ethan --name "my-task"` |

## Starting a New CC Session

1. Press **Cmd+Shift+C** (or find "New CC Session" in the Command Palette with Cmd+Shift+P)
2. Type the session name when prompted (e.g. `my-feature`)
3. cmux creates a workspace with:
   - **Left pane (65%)**: Terminal SSH'd to ethan, attached to tmux, showing the `cc` session
   - **Right pane (35%)**: Browser tab (for RC URL) + Shell tab (in the worktree)

If the tmux window already exists, it attaches to it. If not, it runs `cc <name>` to create it.

## Starting a New CX Session

Same flow as CC, but use "CX Session" from the Command Palette. It uses `cx <name>` on the remote instead.

## Reattaching to an Existing Session

Press **Cmd+Shift+A** to list all active tmux windows on ethan. Select one to open its workspace.

Alternatively, run directly:
```bash
~/.config/cmux/bin/ethan-open cc search-apis
~/.config/cmux/bin/ethan-open cx inference-cx
```

## Using the Browser Pane

The browser pane starts at `about:blank`. When Claude Code prints the Remote Control URL in the terminal, click it — cmux intercepts terminal links and opens them in the browser pane automatically.

## Opening VSCode

Press **Cmd+Shift+V** and select a session. This opens VSCode connected to the session's worktree on ethan via SSH Remote.

The URI format: `vscode://vscode-remote/ssh-remote+ethan/<worktree-path>`

## How Persistence Works

**tmux is the persistence layer, not cmux.** When you close your laptop:

1. Your SSH connection drops
2. tmux on ethan keeps running — Claude Code and Codex continue working
3. When you reopen your laptop, create a new workspace to reattach

cmux workspaces are disposable views into persistent tmux sessions. The agent state lives on ethan; cmux provides the local UI.

## Multi-Laptop Use

Both laptops should have:
- cmux installed
- `~/.ssh/config` with the `ethan` host configured
- `~/.config/cmux/cmux.json` (copy from this machine)
- `~/.config/cmux/bin/` helper scripts (copy from this machine)
- `~/bin/cmux` symlink: `ln -sf /Applications/cmux.app/Contents/Resources/bin/cmux ~/bin/cmux`

Since tmux is the persistence layer, both laptops see the same sessions. Only one can attach to a tmux window at a time (or use `tmux -CC` for shared viewing).

## Keyboard Shortcuts

| Shortcut | Action |
|----------|--------|
| Cmd+Shift+C | New CC session |
| Cmd+Shift+A | Attach existing session |
| Cmd+Shift+V | Open VSCode for session |
| Cmd+D | Split pane right |
| Cmd+Shift+D | Split pane down |
| Cmd+Shift+L | Open browser |
| Cmd+L | Focus browser address bar |
| Cmd+B | Toggle left sidebar |
| Cmd+Shift+E | Toggle right sidebar |

## Files

| Path | Purpose |
|------|---------|
| `~/.config/cmux/cmux.json` | Main config: actions, shortcuts, commands |
| `~/.config/cmux/bin/ethan-open` | Session workspace launcher |
| `~/.config/cmux/bin/ethan-sessions` | Interactive session picker |
| `~/.config/cmux/bin/ethan-vscode` | VSCode launcher |
| `~/bin/cmux` | Symlink to cmux CLI |

### On ethan (remote)

| Path | Purpose |
|------|---------|
| `/home/ethan/bin/cc` | Claude Code session launcher |
| `/home/ethan/bin/cx` | Codex session launcher |
| `~/.cx/sessions.tsv` | Codex session registry |

## Known Limitations

1. **No cmd-click to VSCode.** cmux doesn't support custom cmd-click actions (like Ghostty's link regex). You can't cmd-click a `path:line` in the terminal to open it in VSCode. Use Cmd+Shift+V instead.

2. **cmux SSH workspaces don't install the remote daemon.** The SSH proxy for port forwarding (`localhost:8080` on the remote visible locally) requires the cmux remote daemon, which isn't installed on ethan. For local dev server previews, use standard SSH port forwarding: `ssh -L 8080:localhost:8080 ethan`.

3. **Workspace-per-session is disposable.** cmux workspaces don't persist across cmux restarts. After restarting cmux, re-create workspaces with Cmd+Shift+C. The underlying tmux sessions on ethan are unaffected.
