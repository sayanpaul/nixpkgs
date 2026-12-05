{
  config,
  pkgs,
  lib,
  ...
}:
{
  nix.package = pkgs.nix;
  nix.enable = false;

  # Hack to build on 24.05, some options-db dependency had an invalid XML
  documentation.enable = false;

  users.users.sayanpaul.home = /Users/sayanpaul;

  fonts.packages = with pkgs; [
    recursive
    pkgs.nerd-fonts.jetbrains-mono
  ];

  environment = {
    shells = with pkgs; [
      bashInteractive
      fish
      zsh
    ];

    variables = {
      SHELL = "${pkgs.fish}/bin/fish";
      LANG = "en_US.UTF-8";
      LC_CTYPE = "en_US.UTF-8";
      LC_ALL = "en_US.UTF-8";
      PAGER = "less -FirSwX";
      # The below are dependent on `nvim` and `bat` being installed by
      # home-manager
      BAT_STYLE = "plain";
      BAT_THEME = "Dracula";
      EDITOR = "nvim";
      LS_COLORS = "";
    };
  };

  programs.fish = {
    enable = true;
    useBabelfish = true;
    babelfishPackage = pkgs.babelfish;
    # Needed to address bug where $PATH is not properly set for fish:
    # https://github.com/LnL7/nix-darwin/issues/122
    shellInit = ''
      # Nix
      if test -e '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish'
      source '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish'
      end
      # End Nix
    '';
  };

  programs.zsh = {
    enable = true;
    enableSyntaxHighlighting = true;
    enableFzfHistory = true;
    promptInit = ''
      autoload -U promptinit && promptinit && prompt redhat && setopt prompt_sp
    '';
    interactiveShellInit = ''
      alias ls=eza
      alias vim=nvim
    '';
  };

  security.pam.services.sudo_local.touchIdAuth = true;

  # Required for multi-user setup
  system.primaryUser = "sayanpaul";

  system.defaults = {
    NSGlobalDomain = {
      ApplePressAndHoldEnabled = false;
      InitialKeyRepeat = 15;
      KeyRepeat = 2;
      # Disable "natural" scrolling
      "com.apple.swipescrolldirection" = false;
    };

    dock = {
      autohide = true;
      autohide-delay = 0.0;
      autohide-time-modifier = 0.0;
      mru-spaces = false;
      showhidden = true;
      show-recents = false;
      tilesize = 32;
    };

    finder = {
      ShowStatusBar = true;
      ShowPathbar = true;
      FXDefaultSearchScope = "SCcf";
      FXPreferredViewStyle = "Nlsv";
      AppleShowAllExtensions = true;
    };
  };

  # Stop fseventsd from emitting live FSEvents for the Nix volume. Otherwise
  # Finder re-scans all of /nix/store on every store change once it has
  # followed any symlink into it (e.g. a `result` link). Undocumented marker;
  # `no_log` takes precedence over it, so make sure that's absent. Needs a
  # reboot (or remount) to take effect.
  # https://sandydoo.me/writing/2026-12-finder-on-macos-is-slowing-down-your-nix-builds/
  system.activationScripts.extraActivation.text = ''
    mkdir -p /nix/.fseventsd
    rm -f /nix/.fseventsd/no_log
    if [ ! -e /nix/.fseventsd/ignore ]; then
      touch /nix/.fseventsd/ignore
      echo "fseventsd: created /nix/.fseventsd/ignore; reboot to take effect" >&2
    fi
  '';

  # Rebuild the Dock on every switch, skipping apps that aren't installed.
  # (Can't filter at eval time: pure flake eval can't see /Applications.)
  system.activationScripts.postActivation.text =
    let
      dockApps = [
        "/Applications/Firefox.app"
        "/Applications/Ghostty.app"
        "/System/Applications/Messages.app"
      ];
    in
    ''
      dock() { sudo -u ${config.system.primaryUser} ${pkgs.dockutil}/bin/dockutil "$@"; }
      dock --remove all --no-restart >/dev/null
      for app in ${lib.escapeShellArgs dockApps}; do
        if [ -e "$app" ]; then
          dock --add "$app" --no-restart >/dev/null
        else
          echo "dock: skipping missing $app" >&2
        fi
      done
      killall Dock 2>/dev/null || true
    '';

  system.keyboard = {
    enableKeyMapping = true;
    remapCapsLockToEscape = true;
  };

  system.stateVersion = 4;
}
