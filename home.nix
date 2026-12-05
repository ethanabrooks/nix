{ pkgs, pkgs-new, lib, ... }:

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

  programs.home-manager.enable = true;

  # Shell integrations
  programs.dircolors = {
    enable = true;
    enableZshIntegration = true;
  };

  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    nix-direnv.enable = true;
  };

  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };

  programs.starship = {
    enable = true;
    enableZshIntegration = true;
    settings = {
      format = "$username$hostname$directory$git_branch$git_state$git_status$cmd_duration$line_break$python$character";
      directory.style = "blue";
      character = {
        success_symbol = "[❯](purple)";
        error_symbol = "[❯](red)";
        vimcmd_symbol = "[❮](green)";
      };
      git_branch = {
        format = "[$branch]($style)";
        style = "bright-black";
      };
      git_status = {
        format = "[[(*$conflicted$untracked$modified$staged$renamed$deleted)](218) ($ahead_behind$stashed)]($style)";
        style = "cyan";
        conflicted = "​";
        untracked = "​";
        modified = "​";
        staged = "​";
        renamed = "​";
        deleted = "​";
        stashed = "≡";
      };
      git_state = {
        format = "\\([$state( $progress_current/$progress_total)]($style)\\) ";
        style = "bright-black";
      };
      cmd_duration = {
        format = "[$duration]($style) ";
        style = "yellow";
      };
      python = {
        format = "[$virtualenv]($style) ";
        style = "bright-black";
        detect_extensions = [];
        detect_files = [];
      };
    };
  };

  # Git
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "ethanabrooks";
        email = "ethanabrooks@gmail.com";
      };
      alias = {
        br = "branch";
        cm = "commit -am";
        co = "checkout";
        df = "diff";
        lg = "log --oneline";
      };
    };
  };

  # Neovim: deliberately minimal, to be rebuilt from scratch.
  programs.neovim = {
    enable = true;
    viAlias = true;
    vimAlias = true;
    defaultEditor = true;
    extraConfig = ''
      set clipboard=unnamedplus
    '';
  };

  # Tmux
  programs.tmux = {
    enable = true;
    extraConfig = builtins.readFile ./home-manager/tmux.conf;
    historyLimit = 10000;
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

  # Zsh
  programs.zsh = {
    enable = true;
    autocd = true;
    syntaxHighlighting.enable = true;
    autosuggestion.enable = true;

    initContent = lib.mkMerge [
      (lib.mkBefore ''
        export PATH=/Users/ethan/bin:/Users/ethan/.local/bin/:$PATH
      '')
      (builtins.readFile ./home-manager/zshrc)
    ];

    shellAliases = {
      ll = "ls -l";
      ls = "ls --color=auto";
      update = "home-manager switch --flake ~/.config/home-manager";
    };
  };
}
