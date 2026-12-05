# Home-manager config for the dev VM (Debian, x86_64). Apply on the VM with:
#   home-manager switch --flake ~/.config/home-manager#vm
#
# tmux itself stays the system package: a nix tmux of a different version could not attach to the
# already-running server.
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

  programs.home-manager.enable = true;

  home.file = {
    ".tmux.conf".source = ./home-manager/vm/tmux.conf;
    # `Ctrl-S u`: pick a URL from the pane and open it in the Mac browser (see terminal.nix).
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
