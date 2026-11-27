{ config, pkgs, pkgs-unstable, ... }:
let
  name = "Sayan Paul";
  email = "sayan.paul.us@gmail.com";
  # Secretive public key (public keys aren't secret)
  signingKey = "ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBCXpRDSZppzY/76HAiqLYzJb2fDbx3Zm5SD6rF4kSD+eBUNgTl4z2bBTuH2DiNXY6Eu/IBoP8nOrDu5vQbjCVR0=";
  allowedSigners = "${config.home.homeDirectory}/.ssh/allowed_signers";
  secretiveSock = "${config.home.homeDirectory}/Library/Containers/com.maxgoedjen.Secretive.SecretAgent/Data/socket.ssh";
in
{
  # One allowed_signers file, used by both git and jj for verification
  home.file.".ssh/allowed_signers".text = ''
    ${email} namespaces="git" ${signingKey}
  '';

  # Make every shell, and anything that calls ssh-keygen, talk to Secretive
  home.sessionVariables.SSH_AUTH_SOCK = secretiveSock;
  programs.ssh = {
    enable = true;
    # The old defaults just restated OpenSSH's own defaults
    enableDefaultConfig = false;
    settings."*".IdentityAgent = secretiveSock;
  };

  xdg.configFile."git/globalignore" = {
    enable = true;
    text = ''
      .DS_Store
      .dir-locals.el
      *venv/
      *.vscode/
      spaul_adhoc/
      .envrc
    '';
  };

  programs.git = {
    enable = true;
    signing = {
      format = "ssh";
      # git needs the key:: prefix for a literal key that doesn't start with "ssh-"
      key = "key::${signingKey}";
      signByDefault = true;
    };

    settings = {
      user = { inherit name email; };
      gpg.ssh.allowedSignersFile = allowedSigners;
      init.defaultBranch = "main";
      branch.autosetuprebase = "always";
      color.ui = "auto";
      core = {
        excludesfile = "${config.xdg.configHome}/git/globalignore";
        commentChar = ";";
        untrackedcache = "true";
        fsmonitor = "true";
      };
      pull.ff = "only";
      merge = {
        conflictstyle = "diff3";
        stat = "true";
      };
      rebase.updateRefs = "true";
      rerere.enabled = "true";
      diff.colorMoved = "dimmed-zebra";
      maintenance = {
        auto = false;
        strategy = "incremental";
        # Update with new repos to track.
        repo = [ "${config.xdg.configHome}/nixpkgs" ];
      };
      fetch.writeCommitGraph = true;
      alias = {
        dl = "-c diff.external=difft log -p --ext-diff";
        ds = "-c diff.external=difft show --ext-diff";
        dft = "-c diff.external=difft diff";
      };
    };
  };

  programs.jujutsu = {
    enable = true;
    package = pkgs-unstable.jujutsu;
    settings = {
      user = { inherit name email; };
      signing = {
        backend = "ssh";
        key = signingKey; # literal key: jj writes it to a temp file for ssh-keygen
        backends.ssh.allowed-signers = allowedSigners;
        # Sign when pushing, not on every rewrite
        behavior = "drop";
      };
      # Commits to sign at push time: my own unsigned ones
      revsets.git-sign-on-push = "~signed() & mine()";
      ui.show-cryptographic-signatures = true;
      ui.conflict-marker-style = "git";
      ui.diff-formatter = [
        "${pkgs.difftastic}/bin/difft"
        "--color=always"
        "$left"
        "$right"
      ];
      fsmonitor.backend = "watchman";
      fsmonitor.watchman.register-snapshot-trigger = true;
    };
  };
}
