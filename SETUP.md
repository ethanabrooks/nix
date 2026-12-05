# Mac + dev VM Setup with Nix + Home Manager

Declaratively installs CLI tools and shell settings: shared config in `common.nix`, Mac-only in `home.nix` + `terminal.nix`, VM-only in `vm.nix`. Edit it, run `update`, done. Clone on another machine for the same setup.

## Fresh machine setup

```bash
# 1. Install Xcode CLI tools
xcode-select --install

# 2. Install Nix (restart terminal after)
curl -L https://nixos.org/nix/install | sh

# 3. Enable flakes
mkdir -p ~/.config/nix
echo "experimental-features = nix-command flakes" > ~/.config/nix/nix.conf

# 4. Clone config
git clone https://github.com/ethanabrooks/nix.git ~/.config/home-manager

# 5. Bootstrap home-manager
nix run home-manager -- switch --flake ~/.config/home-manager

# 6. Open a new terminal. Done.
```

To clone via SSH instead, set up a key first (see below) and use:
`git clone git@github.com:ethanabrooks/nix.git ~/.config/home-manager`

Ghostty then opens straight into tmux on the VM (see "Terminal + VM" below). Set the VM in
`vm-settings.nix` and make sure `ssh <host>` works first.

## Fresh VM setup (Debian/Ubuntu)

```bash
# 1. Install Nix (multi-user; needs sudo). Reconnect after.
curl -sSfL https://nixos.org/nix/install -o /tmp/nix-install.sh && sh /tmp/nix-install.sh --daemon --yes

# 2. Enable flakes
mkdir -p ~/.config/nix
echo "experimental-features = nix-command flakes" > ~/.config/nix/nix.conf

# 3. Clone config and apply (-b moves any existing files aside as *.pre-hm)
git clone git@github.com:ethanabrooks/nix.git ~/.config/home-manager
nix run home-manager -- switch -b pre-hm --flake ~/.config/home-manager#vm
```

tmux comes from nixpkgs on both machines. If the VM already has a tmux server running from another tmux (e.g. apt), keep the
versions equal or the new client can't attach; restart the server otherwise.

The first `switch` moves existing `~/.zshrc`, `~/.zshenv`, etc. aside as `*.pre-hm`. Also move aside `~/.gitconfig`
(it would override home-manager's `~/.config/git/config`) and any old `~/.config/nvim`.

## Day-to-day

```bash
nvim ~/.config/home-manager/common.nix # edit config
update                                  # apply changes (Mac and VM)
cd ~/.config/home-manager && nix flake update && update  # update packages
```

## Files

| File | Purpose |
|------|---------|
| `flake.nix` | Pins nixpkgs and home-manager versions |
| `flake.lock` | Lockfile (commit this) |
| `common.nix` | Shared by Mac and VM: zsh, starship, git, fzf, direnv, dircolors, neovim, tmux |
| `home.nix` | Mac only: packages, launchd agents, finicky |
| `home-manager/tmux.conf` | Tmux settings (shared; prefix `C-s`) |
| `home-manager/zshrc` | Extra zsh config (shared) |
| `terminal.nix` | Mac: Ghostty config, `~/.local/bin/vm` (auto-reconnecting ssh + tmux), URL-opener launchd agent |
| `vm.nix` | VM only: zsh extras, git extras (delta, gh credentials), URL picker |
| `vm-settings.nix` | VM host, home, workdir, tmux session name (shared by both) |
| `home-manager/vm/zshrc` | VM zsh extras: nvm, pyenv, conda, gcloud, go, bun, pnpm, … |

## Terminal + VM

- Every Ghostty window runs `~/.local/bin/vm`: `ssh <host>` → `tmux new -A -s main` in the workdir. It reconnects
  automatically if the connection drops (laptop sleep, network change); detaching (`C-s d`) closes the window.
- Cmd-T / Cmd-D / Cmd-1..9 etc. are mapped to tmux window/split commands in `home-manager/ghostty/config`.
- `C-s u` (U for URL): pick any URL in the pane (wrapped lines rejoined); Enter opens it in the Mac browser and
  copies it, Ctrl-Y only copies. It works by forwarding a socket over each ssh connection to the Mac's
  `mac-open-listener` launchd agent, which only opens `http(s)://` URLs. `mac-open <url>` on the VM does the same.

## SSH key setup

```bash
ssh-keygen -t ed25519 -C "your_email@example.com"
eval "$(ssh-agent -s)"
ssh-add --apple-use-keychain ~/.ssh/id_ed25519
pbcopy < ~/.ssh/id_ed25519.pub
# Add at https://github.com/settings/keys
```
