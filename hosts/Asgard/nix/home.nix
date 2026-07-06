{ config, pkgs, lib, dotfiles, spacemacs, unstable, astroNvimTemplate, ... }:
  # ######################################

# Contents
# (Search for the boxed numbers to find the unique TOC entry)
#
# [10] Kits
# [34] Basic Settings
# [50] Allow Proprietary Software
# [59] Enable fontconfig
# [62] Unmanaged Packages
# [93] Managed Packages
# [119] Managed Packages with Customizations
# [304] Services #
# [321] Python Packages #
# [142] Dotfile Specifications
# [166] XDG Config File Specifications
# [387] Environment Variables #


# ###################
# [34] Basic Settings
# ###################
# [7] Personal Repo Setup
  # [47] Add unstable packages (provided via flake input)
# [55] Define variables for postgres  
# [66] Define codex setup

let
  # Helper to timestamp backups
  timestamp = "$(date +%Y%m%d-%H%M%S)";

# ############
# [10] Kits
# ############
  kitsDefaults = (import ../../../kits/default-kits.nix).defaultKits;
  kitsHostState = import ./kits.nix;
  kitsEffective = lib.subtractLists kitsHostState.excludedKits (kitsDefaults ++ kitsHostState.enabledKits);
# [10] Kits

# ######################################################################
# [47] Add unstable packages (so I can live at head for certain things).
# ######################################################################

  # unstable is provided by flake via extraSpecialArgs
# [47] Add unstable packages

# ##################################  
# [55] Define variables for postgres  
# ##################################  
postgres = pkgs.postgresql_17;
pgDataDir = "${config.home.homeDirectory}/.local/share/postgres";
# [55] Define variables for postgres  

# #######################
# [66] Define codex setup
# #######################
  toml = pkgs.formats.toml { };
  codexConfig = {
    # Base Settings
    model = "gpt-5.1-codex";
    approval_policy = "on-request";
    sandbox_mode = "workspace-write";

    #model_reasoning_effort = "medium";
    #model_provider = "openai";

    #model_providers = {
    #  openai = {
    #    name = "OpenAI";
    #    base_url = "https://api.openai.com/v1";
    #    env_key = "OPENAI_API_KEY";
    #    wire_api = "responses";
    #  };
    #};
  };
  codexConfigFile = toml.generate "codex-config.toml" codexConfig;
# [66] Define codex setup

in
{
  imports = [ ../../../kits ];

  # [10] Kits
  kits = lib.genAttrs kitsEffective (name: { enable = true; });
  # [10] Kits

  # Home Manager needs a bit of information about you and the paths it should
  # manage.
  home.username = "seans";
  home.homeDirectory = "/home/seans";

  # This value determines the Home Manager release that your configuration is
  # compatible with. This helps avoid breakage when a new Home Manager release
  # introduces backwards incompatible changes.
  #
  # You should not change this value, even if you update Home Manager. If you do
  # want to update the value, then make sure to first check the Home Manager
  # release notes.
  home.stateVersion = "25.05"; # Please read the comment before changing.
  # [34] Basic Settings

  # ######################
  # [59] Enable fontconfig
  # ######################

  fonts.fontconfig.enable = true;
  # [59] Enable fontconfig

  # #######################
  # [62] Unmanaged Packages
  # #######################

  # The home.packages option allows you to install Nix packages into your
  # environment.
  home.packages = [
    # # Adds the 'hello' command to your environment. It prints a friendly
    # # "Hello, world!" when run.
    # pkgs.hello

    # # It is sometimes useful to fine-tune packages, for example, by applying
    # # overrides. You can do that directly here, just don't forget the
    # # parentheses. Maybe you want to install Nerd Fonts with a limited number of
    # # fonts?
    # (pkgs.nerdfonts.override { fonts = [ "FantasqueSansMono" ]; })

    # # You can also create simple shell scripts directly inside your
    # # configuration. For example, this adds a command 'my-hello' to your
    # # environment:
    # (pkgs.writeShellScriptBin "my-hello" ''
    #   echo "Hello, ${config.home.username}!"
    # '')

    pkgs.meld
    pkgs.nerd-fonts.fira-code
    pkgs.nerd-fonts.jetbrains-mono
    pkgs.obsidian
    pkgs.oath-toolkit
    pkgs.spotify
    pkgs.stow
    pkgs.xclip
    # (builtins.getFlake "github:bgreenwell/doxx").packages.${pkgs.system}.default # commented out; unsupported flake reference
    pkgs.maestral
    pkgs.maestral-gui
    pkgs.groff
    pkgs.inkscape
    pkgs.libheif
    # libheif renamed the old heif-convert CLI to heif-dec.
    (pkgs.writeShellScriptBin "heif-convert" ''
      exec ${lib.getBin pkgs.libheif}/bin/heif-dec "$@"
    '')
    pkgs.vlc
    pkgs.transmission_4-qt
    pkgs.tex-gyre.pagella # Palatino clone
    pkgs.eb-garamond
    #pkgs.cormorant # Decorative garamond
    pkgs.fossil
    pkgs.tcl-9_0
    pkgs.tk-9_0
    pkgs.lyx
    pkgs.texliveFull
    pkgs.postgresql
    unstable.codex
    pkgs.racket
    pkgs.libreoffice
    pkgs.links2
    pkgs.zoom-us
    pkgs.tree
    pkgs.xorg.xwininfo
    unstable.vscode
    pkgs.openport
    pkgs.fish
    pkgs.pay-respects
    pkgs.bash
    pkgs.bubblewrap
    pkgs.oath-toolkit
    pkgs.socat
    pkgs.mosh
  ];
  # [62] Unmanaged Packages

  # #####################
  # [93] Managed Packages
  # #####################

  # Note that these include embedded configurations, and also refer to the XDG
  # configurations given later.

  programs.bat.enable = true;
  programs.btop.enable = true;
  programs.emacs.enable = true;
  programs.lazydocker.enable = true;
  programs.lsd.enable = true;
  programs.neovide.enable = true;
  programs.ripgrep.enable = true;
  programs.uv.enable = true;
  programs.info.enable = true;
  programs.man.enable = true;
  programs.gpg.enable = true;
  # [93] Managed Packages

  # ##########################################
  # [119] Managed Packages with Customizations
  # ##########################################
  # [217] programs.bash
  # [158] programs.eza
  # [176] programs.neovim
  # [189] programs.nushell
  # [336] programs.zoxide
  # [348] programs.onedrive
  # [217] programs.direnv
  # (programs.git and programs.tmux moved to kits/git and kits/tmux)

  # ###################
  # [217] programs.bash
  # ###################
  #programs.bash = {
  #  enable = true;
  #  bashrcExtra = ''
  #  function in { xclip -o -selection clipboard; }
  #  function out { xclip -i -selection clipboard; }
  #  function g { if (( $# > 0 )); then git "$@"; else lazygit; fi; }
  #  '';
  #};
  # [217] programs.bash

  # ##################
  # [158] programs.eza
  # ##################
  programs.eza = {
    enable = true;
    icons = "auto";
  };
  # [158] programs.eza

  # #####################
  # [176] programs.neovim
  # #####################
  programs.neovim = {
    enable = true;
    viAlias = true;
    vimAlias = true;
    withPython3 = true;
    withNodeJs = false;
    withRuby = false;
  };
  # [176] programs.neovim

  # ######################
  # [189] programs.nushell
  # ######################
  programs.nushell = {
    enable = true;
    settings.default = true;
  };
  # [189] programs.nushell

  # #####################
  # [336] programs.zoxide
  # #####################
  programs.zoxide = {
    enable = true;
    enableBashIntegration = true;
    enableFishIntegration = true;
    enableNushellIntegration = true;
    options = [ "--cmd cd" ];
  };
  # [336] programs.zoxide

  # #######################
  # [348] programs.onedrive
  # #######################
  programs.onedrive = {
    enable = true;
    settings = {
      sync_dir = "%h/Cloud/onedrive";
    };
  };
  # [348] programs.onedrive

  # #####################
  # [217] programs.direnv
  # #####################
  programs.direnv = {
    enable = true;
  };
  # [217] programs.direnv
  # [119] Managed Packages with Customizations

  # ################
  # [304] Services #
  # ################

  services.gpg-agent = {
    enable = true;
    enableSshSupport = true;
    defaultCacheTtl = 86400;
    defaultCacheTtlSsh = 86400;
    maxCacheTtl = 86400;
    maxCacheTtlSsh = 86400;

    pinentry.package = pkgs.pinentry-auto;
  };

  systemd.user.services.fossil-nullarbor = {
    Unit = {
      Description = "Fossil SCM server – Nullarbor";
      After = [ "network.target" ];
    };
    Service = {
      ExecStart = "${pkgs.fossil}/bin/fossil server --port 9001 --baseurl https://asgard.tailc58cbc.ts.net ${config.home.homeDirectory}/Repos/nullarbor.fossil";
      Restart = "on-failure";
      RestartSec = "5";
    };
    Install = {
      WantedBy = [ "default.target" ];
    };
  };
  # [304] Services #

  # #######################
  # [321] Python Packages #
  # #######################

  # Python is a tricky bird, but there are a lot of useful programs and apps
  # written in it. Therefore, I want to centralize management of those. My plan
  # is to use UV to install and manage any package that is not already in Nix
  # packages or whose version is too old.
  # [321] Python Packages #

  # ############################
  # [142] Dotfile Specifications
  # ############################

  # Home Manager is pretty good at managing dotfiles. The primary way to manage
  # plain files is through 'home.file'.
  home.file = {
    # # Building this configuration will create a copy of 'dotfiles/screenrc' in
    # # the Nix store. Activating the configuration will then make '~/.screenrc' a
    # # symlink to the Nix store copy.
    # ".screenrc".source = dotfiles/screenrc;

    # # You can also set the file content immediately.
    # ".gradle/gradle.properties".text = ''
    #   org.gradle.console=verbose
    #   org.gradle.daemon.idletimeout=3600000
    # '';

    # Spacemacs expects:
    #   ~/.emacs.d      -> the Spacemacs framework (repo)
    #   ~/.spacemacs.d  -> your personal config (your repo)
    #
    ".emacs.d".source = spacemacs;
    ".spacemacs.d".source = "${dotfiles}/spacemacs";
    # Keep ~/.codex fully user-managed so Codex can persist MCP changes.
  };
  # [142] Dotfile Specifications

  # ####################################
  # [166] XDG Config File Specifications
  # ####################################
  # [416] qfreplace.lua
  # [431] telescope.lua
  # [456] vim-surround.nvim
  # [499] maestral.desktop
  # (git/config and jj/config.toml moved to kits/git-config and kits/jujitsu)

  # Declare AstroNvim (template) as your Neovim config.
  # fetchGit produces a clean tree (no .git), so no need to rm -rf .git.
  xdg.enable = true;
  xdg.configFile."nvim" = {
    source = pkgs.runCommand "astro-nvim-config" {
      buildInputs = [ pkgs.coreutils pkgs.libarchive ];
    } ''
      mkdir -p $out
      if [ -d ${astroNvimTemplate} ]; then
        cp -r ${astroNvimTemplate}/. $out/
      else
        bsdtar --strip-components=1 -xf ${astroNvimTemplate} -C $out
      fi
      if [ -d ${dotfiles}/nvim ]; then
        cp -r ${dotfiles}/nvim/. $out/
      fi
    '';
    recursive = true;
    force     = true;  # replace any prior directory/symlink
  };




  # ######################
  # [499] maestral.desktop
  # ######################
  xdg.desktopEntries.maestral = {
    name = "Maestral";
    genericName = "Dropbox Client";
    exec = "${pkgs.maestral-gui}/bin/maestral_qt";
    terminal = false;
    categories = [ "Network" "FileTransfer" ];
  };
  xdg.configFile."autostart/maestral.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Maestral
    Comment=Dropbox Client
    Exec=${pkgs.maestral-gui}/bin/maestral_qt
    Terminal=false
    X-GNOME-Autostart-enabled=true
  '';
  xdg.configFile."maestral/default.ini".text = ''
    # Example keys; Maestral writes most of this itself after first run.
    # See docs for available settings.
    # https://www.maestral.app/docs/configfile
    # notification_level = "FILECHANGE"
    # reindex_interval = 3600
  '';
  # [499] maestral.desktop
  # [166] XDG Config File Specifications

  # #############################
  # [387] Environment Variables #
  # #############################

  # Home Manager can also manage your environment variables through
  # 'home.sessionVariables'. These will be explicitly sourced when using a
  # shell provided by Home Manager. If you don't want to manage your shell
  # through Home Manager then you have to manually source 'hm-session-vars.sh'
  # located at either
  #
  #  ~/.nix-profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  ~/.local/state/nix/profiles/profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  /etc/profiles/per-user/seans/etc/profile.d/hm-session-vars.sh
  #
  home.sessionVariables = {
    EDITOR = "nvim";
    PGDATA = pgDataDir;
    PGPORT = "5432";
    #NPM_CONFIG_PREFIX = "${config.xdg.dataHome}/npm";
  };

  home.sessionPath = [
    "${config.xdg.dataHome}/npm/bin"
  ];
  # [387] Environment Variables #

  # THIS MUST BE THE LAST LINE
  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
  # THIS MUST BE THE LAST LINE
}
