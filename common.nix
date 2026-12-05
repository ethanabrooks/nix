# Config shared by the Mac (home.nix + terminal.nix) and the dev VM (vm.nix).
{
  config,
  lib,
  pkgs,
  pkgs-new,
  ...
}:

{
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
    # Some repos (e.g. olympus) run a bare `use flake` whenever nix is installed, even without a
    # flake.nix. Skip it there instead of failing (and re-evaluating) on every prompt.
    stdlib = ''
      eval "$(declare -f use_flake | sed '1s/^use_flake/_nix_direnv_use_flake/')"
      use_flake() {
        if [[ $# -eq 0 && ! -f flake.nix ]]; then
          return 0
        fi
        _nix_direnv_use_flake "$@"
      }
    '';
  };

  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };

  programs.starship = {
    enable = true;
    enableZshIntegration = true;
    settings = {
      format = "$hostname$directory$git_branch$git_state$git_status$cmd_duration$line_break$python$character";
      directory.style = "blue";
      # Only over SSH, and quietly: just the name, no user or globe.
      hostname = {
        ssh_only = true;
        format = "[$hostname]($style) ";
        style = "bright-black";
      };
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
        stashed = "";
        ahead = "↑$count";
        behind = "↓$count";
        diverged = "↑$ahead_count↓$behind_count";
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
        detect_extensions = [ ];
        detect_files = [ ];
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

  # Neovim: plugins come from nixpkgs (pinned by flake.lock); configuration is in
  # home-manager/nvim/init.lua.
  programs.neovim = {
    enable = true;
    viAlias = true;
    vimAlias = true;
    defaultEditor = true;
    plugins = with pkgs.vimPlugins; [
      catppuccin-nvim # colorscheme: latte (light) / mocha (dark), following the terminal
      # Syntax highlighting from real parsers instead of regexes
      (nvim-treesitter.withPlugins (
        p: with p; [
          bash
          css
          diff
          dockerfile
          git_rebase
          gitcommit
          go
          html
          javascript
          json
          lua
          markdown
          markdown_inline
          nix
          proto
          python
          query
          regex
          rust
          sql
          toml
          tsx
          typescript
          vim
          vimdoc
          yaml
        ]
      ))
      fzf-lua # fuzzy finding: files, grep, buffers, ...
      blink-cmp # completion popup (Rust fuzzy matcher, prebuilt by nix)
      minuet-ai-nvim # inline AI suggestions (grey text) from Claude; needs ANTHROPIC_API_KEY
      plenary-nvim # minuet's HTTP requests
      gitsigns-nvim # changed lines in the gutter; preview, stage, reset, blame per hunk
      render-markdown-nvim # Markdown drawn in place: headings, tables, code blocks, checkboxes
      diffview-nvim # side-by-side diffs: working tree, branch vs main, file history, merges
      which-key-nvim # popup listing the keys that can follow a prefix
      nvim-lspconfig # default configs (cmd, filetypes, root markers) for the servers below
    ];
    # Tools plugins shell out to. Put first on nvim's PATH (extraPackages alone are appended), so a
    # stale copy on the shell's PATH (e.g. a broken pip-installed pyright on the VM) can't shadow them.
    extraWrapperArgs = [
      "--prefix"
      "PATH"
      ":"
      (lib.makeBinPath config.programs.neovim.extraPackages)
    ];
    extraPackages = with pkgs; [
      fd # fzf-lua file search (respects .gitignore)
      ripgrep # fzf-lua grep

      # Language servers
      pyright # Python: types, definitions, references
      # Python lint diagnostics and quick fixes. Newer pin: olympus's ruff.toml uses 0.15 rules.
      pkgs-new.ruff
      typescript-language-server # TypeScript / JavaScript
      typescript
      lua-language-server # this config
      nixd # nix files in this repo
    ];
    extraLuaConfig = builtins.readFile ./home-manager/nvim/init.lua;
  };

  # Tmux. On the VM the long-running server is the system tmux; keep nixpkgs' tmux at the same
  # version (3.5a) or new clients won't be able to attach to it.
  programs.tmux = {
    enable = true;
    keyMode = "vi";
    escapeTime = 0;
    mouse = true;
    historyLimit = 500000;
    terminal = "tmux-256color";
    sensibleOnTop = false;
    extraConfig = builtins.readFile ./home-manager/tmux.conf;
  };

  # `Ctrl-S y` / right-click "Copy Command Output" in tmux (see home-manager/tmux.conf)
  home.file.".local/bin/tmux-copy-output" = {
    source = ./home-manager/bin/tmux-copy-output;
    executable = true;
  };

  # Zsh
  programs.zsh = {
    enable = true;
    autocd = true;
    syntaxHighlighting.enable = true;
    autosuggestion.enable = true;

    initContent = lib.mkMerge [
      (lib.mkBefore ''
        export PATH=${config.home.homeDirectory}/bin:${config.home.homeDirectory}/.local/bin:$PATH
      '')
      (builtins.readFile ./home-manager/zshrc)
    ];

    shellAliases = {
      ll = "ls -l";
      ls = "ls --color=auto";
    };
  };
}
