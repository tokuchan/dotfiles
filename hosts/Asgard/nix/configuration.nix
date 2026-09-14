# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

# Contents
# (Search for the boxed numbers to find the unique TOC entry)
#
# [15] Bootloader
# [23] NTFS Configuration
# [44] Networking
# [58] Internationalization
# [82] Video Drivers
# [100] Desktop Setup
# [147] System & General User Settings
# [148] Login-Shell Kit
# [149] Stream Deck Kit

{ config, pkgs, lib, home-manager, ... }:

let
  westinghouseDriver = pkgs.callPackage ../../../nix/pkgs/westinghouse-whtp203e {
    driverUrl = "https://cdn.shopify.com/s/files/1/0609/7204/0349/files/Westinghouse_Linux_driver.deb";
    driverSha256 = "sha256-u6bCem/V+WQ4n5k6D05hRARkkWnWyIDI07VFJrXgmuY=";
  };

  # [148] Login-Shell Kit
  # Re-read the same Kit State File home.nix reads (CONTEXT.md: "Kit
  # State File"), independently, rather than reaching into home-manager's
  # `kits.<name>.enable` option tree from here -- see docs/adr/0010. Only
  # the nushell Kit needs this; every other Kit's on/off state stays
  # entirely on the home-manager side.
  kitsDefaults = (import ../../../kits/default-kits.nix).defaultKits;
  kitsHostState = import ./kits.nix;
  kitsEffective = lib.subtractLists kitsHostState.excludedKits (kitsDefaults ++ kitsHostState.enabledKits);
  nushellEnabled = lib.elem "nushell" kitsEffective;
  # [148] Login-Shell Kit

  # [149] Stream Deck Kit
  streamdeckEnabled = lib.elem "streamdeck" kitsEffective;
  # [149] Stream Deck Kit
in {
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
    ];

  # #################
  # [15] Bootloader #
  # #################
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  #boot.supportedFilesystems = [ "ntfs" ];
  # [15] Bootloader #

  # #########################
  # [23] NTFS Configuration #
  # #########################
  # Add NTFS filesystem
  #fileSystems."/mnt/c" =
  #{
  #  device = "/dev/nvme1n1p3";
  #  fsType = "ntfs-3g";
  #  options = [ "rw" "uid=1000" ];
  #};
  # [23] NTFS Configuration #

  # #################
  # [44] Networking #
  # #################
  networking.hostName = "Asgard"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;
  # [44] Networking #

  # ###########################
  # [58] Internationalization #
  # ###########################
  # Set your time zone.
  time.timeZone = "America/New_York";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };
  # [58] Internationalization #

  # ####################
  # [82] Video Drivers #
  # ####################
  # Set up NVIDIA drivers for better video performance.
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.graphics.enable = true;
  hardware.nvidia = {
    modesetting.enable = true;
    nvidiaSettings = true;
    open = false;
    powerManagement.enable = false;
  };

  boot.blacklistedKernelModules = [ "nouveau" ];
  boot.kernelParams = [ "nvidia-drm.modeset=1" ];
  # [82] Video Drivers #

  # #####################
  # [100] Desktop Setup #
  # #####################
  # Enable the X11 windowing system.
  # You can disable this if you're only using the Wayland session.
  services.xserver.enable = true;

  # Enable the KDE Plasma Desktop Environment.
  services.displayManager.sddm.enable = true;
  services.desktopManager.plasma6.enable = true;

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;
  services.printing.drivers = [ westinghouseDriver ];

  # Enable avahi for local discovery.
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;

    publish = {
      enable = true;
      addresses = true;
    };

    # Advertise the SSH service through DNS-SD.
    extraServiceFiles.ssh = "${pkgs.avahi}/etc/avahi/services/ssh.service";
  };

  # snd_hda_intel's default power_save=10 puts the Realtek HDA codec into a
  # low-power idle state ~10s after audio goes silent -- that power state
  # transition is what causes an audible buzz on this codec. Disabling it
  # keeps the codec always fully powered, so the buzz-inducing state is
  # never entered.
  boot.extraModprobeConfig = "options snd_hda_intel power_save=0";

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

    # use the example session manager (no others are packaged yet so this is enabled by default,
    # no need to redefine it in your config for now)
    #media-session.enable = true;
  };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;
  # [100] Desktop Setup #

  # ######################################
  # [147] System & General User Settings #
  # ######################################
  # Contents
  #
  # [50] Allow Proprietary Software
  # ######################################

  # Enable the nix command and flake support
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Stop prompting for sudo password.
  security.sudo.wheelNeedsPassword = false;

  # Puts ~/.local/bin into /etc/set-environment (PAM-level, shell-agnostic),
  # the same mechanism that already makes /etc/profiles/per-user/<user>/bin
  # and /run/current-system/sw/bin visible everywhere unconditionally.
  # Without this, ~/.local/bin only appeared in shells whose rc file hand-
  # rolled it (fish, bash) -- nushell never did, and no rc file runs at all
  # for non-interactive invocations (`bash -c`, Claude Code hooks), so tools
  # installed there (e.g. mempalace) were invisible to both.
  environment.localBinInPath = true;

  # Install the fish shell before setting it as default.
  programs.fish.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.seans = {
    isNormalUser = true;
    description = "Sean R. Spillane";
    extraGroups = [ "networkmanager" "wheel" ];
    # [148] Login-Shell Kit -- fish unless the nushell Kit is enabled.
    shell = if nushellEnabled then pkgs.nushell else pkgs.fish;
    packages = with pkgs; [
      kdePackages.kate
    #  thunderbird
    ];
  };

  # [148] Login-Shell Kit
  # No NixOS-level `programs.nushell` module exists (unlike programs.fish,
  # which adds itself to environment.shells automatically) -- nushell is
  # always installed (see kits/nushell), so register it as a valid login
  # shell unconditionally, whether or not it's the active default.
  environment.shells = [ "${pkgs.nushell}/bin/nu" ];
  # [148] Login-Shell Kit

  # Install firefox.
  programs.firefox.enable = true;

  # Install Postgres
  services.postgresql = {
    enable = true;
    package = pkgs.postgresql_16;
    # optional basic config:
    ensureDatabases = [ "seans" ];
    ensureUsers = [
      {
        name = "seans";
        ensureDBOwnership = true;
      }
    ];
  };

  # Allow dynamically-linked executables to find the FHS:
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    # Add any missing dynamic libraries for unpackaged programs here, not in environment.systemPackages.
  ];

  # #################################
  # [50] Allow Proprietary Software #
  # #################################

  nixpkgs.config = {
    allowUnfree = true;
  };
  # [50] Allow Proprietary Software #
  # [147] System & General User Settings #

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    vim
    curl
    wget
    spotify
    slack
    element
    fish
    git
    podman
    podman-compose
    brave
    lazygit
    zoom
    plex
    jellyfin
    steam
    btop
    neovim
    neovide
    ntfs3g
    fd
    ripgrep
    nushell
    fzf
    zoxide
    jq
    uv
    qemu
    pass
    pass-git-helper
    pass-secret-service
    gnumake
    gcc
    gdb
    automake
    autoconf
    cmake
    typst
    jellyfin
    jellyfin-web
    jellyfin-ffmpeg
    transmission_4-qt
    protonvpn-gui
    pciutils
  #  vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
  #  wget
  ];

  # Set global environment variables
  environment.variables = {
    KWIN_DRM_PREFER_COLOR_DEPTH=24;
    SUDO_EDITOR="nvim";
  };

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  programs.mtr.enable = true;
  programs.gnupg.agent = {
    #defaultCacheTtl = 86400;
    #defaultCacheTtlSsh = 86400;
    enable = true;
    enableSSHSupport = true;
    #maxCacheTtl = 86400;
    #pinentry.package = pkgs.pinentry-curses;
  };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh.enable = true;

  services.tailscale = {
    enable = true;
    openFirewall = true; # Open UDP/41641.
    extraUpFlags = [ "--ssh" "--operator=seans" ];
  };

  # Enable Jellyfin
  services.jellyfin.enable = true;

  # Ollama — local LLM server with CUDA acceleration
  services.ollama = {
    enable = true;
    acceleration = "cuda";
    loadModels = [
      "qwen2.5-coder:14b"
      "devstral"
    ];
  };

  # Open WebUI — browser chat interface for local models (http://<tailscale-ip>:8080)
  # Binds to all interfaces; firewall restricts to tailscale0 only (see below).
  services.open-webui = {
    enable = true;
    host = "0.0.0.0";
    port = 8080;
    environment = {
      OLLAMA_BASE_URL = "http://127.0.0.1:11434";
      WEBUI_AUTH = "false"; # Tailscale provides network-level auth
    };
  };

  # LiteLLM proxy — Anthropic-API-compatible gateway (http://<tailscale-ip>:4000)
  # Routes local model names to ollama and claude-* names to Anthropic.
  # Claude Code usage: set ANTHROPIC_BASE_URL=http://100.92.224.101:4000
  # Secrets: create /etc/litellm/secrets.env containing ANTHROPIC_API_KEY=sk-ant-...
  services.litellm = {
    enable = true;
    host = "0.0.0.0";
    port = 4000;
    # environmentFile must exist before activation; create it if missing:
    #   sudo install -Dm600 /dev/null /etc/litellm/secrets.env
    #   echo 'ANTHROPIC_API_KEY=sk-ant-...' | sudo tee /etc/litellm/secrets.env
    environmentFile = "/etc/litellm/secrets.env";
    settings = {
      model_list = [
        # Local models via ollama
        {
          model_name = "qwen-coder-14b";
          litellm_params = {
            model = "ollama/qwen2.5-coder:14b";
            api_base = "http://127.0.0.1:11434";
          };
        }
        {
          model_name = "devstral";
          litellm_params = {
            model = "ollama/devstral";
            api_base = "http://127.0.0.1:11434";
          };
        }
        # Anthropic models (uses ANTHROPIC_API_KEY from environmentFile)
        {
          model_name = "claude-sonnet-4-6";
          litellm_params = {
            model = "anthropic/claude-sonnet-4-6";
            api_key = "os.environ/ANTHROPIC_API_KEY";
          };
        }
        {
          model_name = "claude-opus-4-7";
          litellm_params = {
            model = "anthropic/claude-opus-4-7";
            api_key = "os.environ/ANTHROPIC_API_KEY";
          };
        }
      ];
      litellm_settings = {
        drop_params = true; # ignore unsupported params rather than erroring
      };
    };
  };

  virtualisation = {
    containers.enable = true;
    podman = { 
      enable = true;
      dockerCompat = true;
    };
  };

  # Firewall — default policy is deny; only explicitly opened ports are allowed.
  # LLM services (open-webui :8080, litellm :4000) are accessible only over Tailscale.
  # Ollama (:11434) stays on 127.0.0.1 and is never exposed externally.
  networking.firewall.interfaces."tailscale0".allowedTCPPorts = [ 4000 8080 ];

  # [149] Stream Deck Kit
  # System-Reaching Kit (CONTEXT.md) -- non-root hidraw access needs a
  # system-level udev rule; kits.<name>.enable can't reach configuration.nix.
  # See docs/adr/0010, docs/adr/0013, kits/streamdeck/README.md.
  # Matches Elgato's vendor ID broadly rather than the Stream Deck+'s
  # specific product ID so the rule covers other Elgato Stream Deck models
  # without editing.
  services.udev.extraRules = lib.mkIf streamdeckEnabled ''
    SUBSYSTEM=="usb", ATTRS{idVendor}=="0fd9", TAG+="uaccess"
    SUBSYSTEM=="hidraw", ATTRS{idVendor}=="0fd9", TAG+="uaccess"
  '';
  # [149] Stream Deck Kit

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.05"; # Did you read the comment?

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    users.seans = import ./home.nix;
  };
}
