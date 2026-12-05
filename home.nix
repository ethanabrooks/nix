# Mac-only config. Shared config lives in common.nix; Ghostty/VM terminal setup in terminal.nix.
{ pkgs, pkgs-new, ... }:

let
  ccimgd = pkgs.callPackage ./packages/ccimgd.nix { };
in
{
  home = {
    username = "ethan";
    homeDirectory = "/Users/ethan";
    stateVersion = "23.05";

    packages = with pkgs; [
      # Nix tooling
      nixfmt-rfc-style

      # CLI tools
      autossh
      ccimgd
      gh
      pngpaste
      google-cloud-sdk
      htop
      ncdu
      ripgrep
      speedtest-cli
      pkgs-new.tailscale
      tree
      uv

      # Runtimes
      bun
      nodejs
      nodePackages.typescript

      # macOS-specific
      coreutils
      duti
    ];
  };

  # Clipboard image daemon for Claude Code over SSH
  launchd.agents.ccimgd = {
    enable = true;
    config = {
      ProgramArguments = [ "${ccimgd}/bin/ccimgd" ];
      EnvironmentVariables = {
        PATH = "${pkgs.pngpaste}/bin:/usr/bin:/bin";
      };
      RunAtLoad = true;
      KeepAlive = true;
      StandardOutPath = "/tmp/ccimgd.log";
      StandardErrorPath = "/tmp/ccimgd.log";
    };
  };

  home.file.".finicky.ts".source = ./home-manager/finicky.ts;

  programs.zsh.shellAliases.update = "home-manager switch --flake ~/.config/home-manager";
}
