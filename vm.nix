# Home-manager config for the dev VM (Debian, x86_64). Shared config lives in common.nix.
# Apply on the VM with `update` (home-manager switch --flake ~/.config/home-manager#vm).
{ lib, ... }:
let
  vm = import ./vm-settings.nix;
in
{
  home = {
    username = vm.user;
    homeDirectory = vm.home;
    stateVersion = "24.11";
  };

  programs.zsh = {
    envExtra = ''
      # Nix profile on PATH for every zsh, not just interactive ones (Debian's /etc/zsh/zshrc only
      # covers those): otherwise `ssh vm cmd`, git's editor etc. pick up the system nvim/tmux.
      [ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ] && . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
      . "$HOME/.cargo/env"
      export PANTS_LOCAL_EXECUTION_ROOT_DIR=$HOME/.cache/pants-tmp
    '';
    initContent = builtins.readFile ./home-manager/vm/zshrc;
    shellAliases.update = "home-manager switch --flake ~/.config/home-manager#vm";
  };

  programs.git.settings = {
    alias.reset-origin = "!git reset --hard origin/$(git branch --show-current)";
    core.pager = "delta";
    pull.ff = "only";
    diff.tool = "code";
    difftool.code.cmd = "code --wait --diff $LOCAL $REMOTE";
    # Empty first entry clears any inherited helper before using gh's.
    credential."https://github.com".helper = [
      ""
      "!/usr/bin/gh auth git-credential"
    ];
    credential."https://gist.github.com".helper = [
      ""
      "!/usr/bin/gh auth git-credential"
    ];
  };

  # `Ctrl-S u`: pick a URL from the pane and open it in the Mac browser (see terminal.nix).
  programs.tmux.extraConfig = ''
    bind u display-popup -E -w 90% -h 60% ~/.local/bin/tmux-url-pick
  '';

  home.file = {
    ".local/bin/tmux-url-pick" = {
      source = ./home-manager/vm/bin/tmux-url-pick;
      executable = true;
    };
    ".local/bin/mac-open" = {
      source = ./home-manager/vm/bin/mac-open;
      executable = true;
    };
  };

  # Per-connection sockets forwarded from the Mac live here (see ~/.local/bin/vm on the Mac).
  home.activation.macOpenDir = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p -m 700 ${vm.home}/.mac-open
  '';
}
