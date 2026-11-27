{
  config,
  pkgs,
  lib,
  pkgs-unstable,
  ...
}:
{
  imports = [ ./vcs.nix ];

  home.stateVersion = "24.11";

  home.packages =
    with pkgs;
    [
      bat
      cloc
      coreutils
      curl
      difftastic
      direnv
      dust
      duckdb
      elan
      envchain
      eza # Alternative `ls`
      fd # Alternative `find`
      ffmpeg_7-headless
      fzf
      gawk
      git
      go
      gnused
      jdk
      jq
      nixfmt
      nodejs
      parallel
      pandoc
      procps
      pv # Pipe Viewer
      ripgrep
      shellcheck
      shfmt
      starship
      stylua
      texlive.combined.scheme-full
      tmux
      tree-sitter
      watchman
      yq-go
      zig
      zoxide
    ]
    # Explicit attribute access: `with pkgs-unstable; [ ... ]` would silently
    # fall back to stable `pkgs` for any name it can't resolve.
    ++ [
      pkgs-unstable.deno
      pkgs-unstable.neovim
      pkgs-unstable.uv
    ];

  xdg.enable = true;

  programs.fish = {
    enable = true;
    shellAliases = {
      vim = "nvim";
      ls = "eza";
    };
    plugins = [
      {
        name = "fzf-fish";
        src = pkgs.fishPlugins.fzf-fish.src;
      }
    ];
    shellAbbrs = {
      ga = "git add";
      gc = "git commit -v";
      gcam = "git commit -a -v -m";
      "gc!" = "git commit -v --amend --date=now";
      "gcn!" = "git commit -v --no-edit --amend --date=now";
      gd = "git dft";
      gds = "git ds";
      gdl = "git dl";
      glo = "git log --oneline --decorate --color";
      glog = "git log --oneline --decorate --color --graph";
      gloo = "git log --pretty=format:'%C(yellow)%h %C(cyan)%ad %Cblue%an%Cgreen%d %Creset%s' --date=short";
      grbc = "git rebase --continue";
      grbi = "git rebase --interactive";
      gst = "git status";
      gco = "git checkout";
      gp = "git push origin \(git branch --show-current\)";
      gpf = "git push --force-with-lease origin \(git branch --show-current\)";
    };
    interactiveShellInit = ''
      set -g fish_key_bindings fish_vi_key_bindings
      starship init fish | source
      direnv hook fish | source
      zoxide init fish | source

      # Preserve some readline shortcuts in vi mode
      bind -M insert \cF 'forward-char'
      bind -M insert \cA 'beginning-of-line'
      bind -M insert \cE 'end-of-line'

      # Inline the output of /opt/homebrew/bin/brew shellenv
      set --global --export HOMEBREW_PREFIX "/opt/homebrew";
      set --global --export HOMEBREW_CELLAR "/opt/homebrew/Cellar";
      set --global --export HOMEBREW_REPOSITORY "/opt/homebrew";
      fish_add_path --global --move --path "/opt/homebrew/bin" "/opt/homebrew/sbin";
      if test -n "$MANPATH[1]"; set --global --export MANPATH \'\' $MANPATH; end;
      if not contains "/opt/homebrew/share/info" $INFOPATH; set --global --export INFOPATH "/opt/homebrew/share/info" $INFOPATH; end;

      fish_add_path --path ~/.local/bin
    '';
  };

  programs.starship = {
    enable = true;
    settings = {
      format = "$username$hostname$directory$git_branch$git_state$git_status$nix_shell$cmd_duration$line_break$character";

      directory.style = "blue";

      git_branch = {
        format = "[$branch]($style) ";
        style = "bright-black";
      };
      git_status = {
        format = "[[(*$conflicted$untracked$modified$staged$renamed$deleted)](218) ($ahead_behind$stashed)]($style)";
        style = "cyan";
        conflicted = ""; untracked = ""; modified = ""; staged = "";
        renamed = ""; deleted = "";
        stashed = "≡";
      };
      git_state = {
        format = "\\([$state( $progress_current/$progress_total)]($style)\\) ";
        style = "bright-black";
      };

      nix_shell = {
        format = "[$symbol]($style) ";
        symbol = "❄";
        style = "bright-black";
      };

      cmd_duration = {
        format = "[$duration]($style) ";
        style = "yellow";
      };

      character = {
        success_symbol = "[❯](green)";
        error_symbol = "[❯](red)";
        vimcmd_symbol = "[❮](green)";
      };
    };
  };

  home.file.".config/ghostty" = {
    source = ./ghostty;
    recursive = true;
  };

  home.file.".config/nvim" = {
    source = ./nvim;
    recursive = true;
  };

  editorconfig = {
    enable = true;
    settings = {
      "*.sh" = {
        indent_style = "space";
        indent_size = "4";
        binary_next_line = "true";
        switch_case_indent = "true";
        space_redirects = "true";
        keep_padding = "true";
      };
    };
  };
}
