# Where the dev VM lives. Change these for a new VM; both the Mac config (terminal.nix) and the VM
# config (vm.nix) read them.
{
  host = "ethan"; # ssh host alias (see ~/.ssh/config)
  user = "ethan";
  home = "/home/ethan";
  workdir = "/home/ethan/olympus"; # where the tmux session starts
  tmuxSession = "main";
}
