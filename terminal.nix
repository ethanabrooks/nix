# Mac side of the Ghostty -> VM tmux setup.
#   * Ghostty opens every window with ~/.local/bin/vm, which attaches to tmux on the VM and
#     reconnects after sleep / network drops.
#   * Each connection forwards a socket so the VM can open URLs in the Mac browser
#     (VM side: vm.nix, `Ctrl-S u` URL picker).
{ ... }:
let
  vm = import ./vm-settings.nix;
in
{
  home.file = {
    ".config/ghostty/config".source = ./home-manager/ghostty/config;
    ".config/ghostty/themes".source = ./home-manager/ghostty/themes;

    ".local/bin/vm" = {
      executable = true;
      text = ''
        #!/bin/zsh
        # Attach to the persistent tmux session on the VM, reconnecting after sleep/network drops.
        # Exits (closing the tab) when you detach or tmux exits; retries only when ssh itself fails (exit 255).
        #
        # Each connection also forwards a fresh socket (~/.mac-open/<id>.sock on the VM) to the Mac's
        # ~/.mac-open.sock listener, and points ~/.mac-open.sock on the VM at it, so tools there can open
        # URLs in the Mac browser. A new path per connection avoids clashing with stale sockets.
        while true; do
          remote_sock="${vm.home}/.mac-open/$(date +%s)-$$.sock"
          ssh -t -o ServerAliveInterval=15 -o ServerAliveCountMax=3 -o ConnectTimeout=10 \
            -o RemoteForward="$remote_sock $HOME/.mac-open.sock" ${vm.host} \
            "ln -sfn $remote_sock ~/.mac-open.sock; find ~/.mac-open -name '*.sock' -mtime +1 -delete; cd ${vm.workdir} && tmux -u new-session -A -s ${vm.tmuxSession}"
          [[ $? -ne 255 ]] && break
          print -P "%F{yellow}connection lost — reconnecting in 2s (ctrl-c to stop)…%f"
          sleep 2
        done
      '';
    };
  };

  # Opens http(s) URLs sent from the VM over the forwarded socket.
  launchd.agents.mac-open-listener = {
    enable = true;
    config = {
      ProgramArguments = [
        "/usr/bin/python3"
        "${./home-manager/mac-open/mac-open-listener}"
      ];
      RunAtLoad = true;
      KeepAlive = true;
      StandardErrorPath = "/tmp/mac-open-listener.err";
    };
  };
}
