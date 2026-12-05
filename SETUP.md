# Mac + dev VM Setup with Nix + Home Manager

Declaratively installs CLI tools and shell settings from a single file (`home.nix`). Edit it, run `update`, done. Clone on another machine for the same setup.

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

The VM keeps the system tmux (apt): a nix tmux of a different version can't attach to a running server.

## Day-to-day

```bash
nvim ~/.config/home-manager/home.nix   # edit config
update                                  # apply changes (Mac)
home-manager switch --flake ~/.config/home-manager#vm   # apply changes (VM)
cd ~/.config/home-manager && nix flake update && update  # update packages
```

## Files

| File | Purpose |
|------|---------|
| `flake.nix` | Pins nixpkgs and home-manager versions |
| `flake.lock` | Lockfile (commit this) |
| `home.nix` | All packages, programs, and shell config |
| `home-manager/tmux.conf` | Tmux settings |
| `home-manager/zshrc` | Extra zsh config |
| `terminal.nix` | Mac: Ghostty config, `~/.local/bin/vm` (auto-reconnecting ssh + tmux), URL-opener launchd agent |
| `vm.nix` | VM: `~/.tmux.conf`, URL picker scripts |
| `vm-settings.nix` | VM host, home, workdir, tmux session name (shared by both) |
| `home-manager/vm/tmux.conf` | VM tmux settings (prefix `C-s`) |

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
