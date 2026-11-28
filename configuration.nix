# Family GNOME desktop configuration — HP EliteDesk 705 G4 SFF
# Live directory: /home/noha/nixos (git@github.com:m-amir-gomaa/family_nixos.git)
# Rebuild command: sudo nixos-rebuild switch --flake 'path:/home/noha/nixos#nixos' (alias: nr)

{ config, lib, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  # ── Boot & Firmware ───────────────────────────────────────────────────────
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 5;
  boot.loader.efi.canTouchEfiVariables = true;

  hardware.enableRedistributableFirmware = true;
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  # ── Networking & Firewall ─────────────────────────────────────────────────
  networking.hostName = "nixos";
  networking.networkmanager.enable = true;
  networking.firewall.enable = true;
  # LocalSend discovery/transfer uses TCP/UDP 53317 on the local LAN.
  networking.firewall.allowedTCPPorts = [ 53317 ];
  networking.firewall.allowedUDPPorts = [ 53317 ];

  # Pin search.nixos.org IP to avoid ISP DNS censorship/timeouts in Egypt.
  networking.hosts = {
    "104.198.14.52" = [ "search.nixos.org" ];
  };

  # Non-FHS compatibility for scripts/tools expecting /bin/bash.
  systemd.tmpfiles.rules = [
    "L+ /bin/bash - - - - /run/current-system/sw/bin/bash"
    "d /home/noha/Projects/ArtCraft/cache 0755 noha users -"
    "d /home/noha/Projects/ArtCraft/config 0755 noha users -"
    "d /home/noha/Projects/ArtCraft/data 0755 noha users -"
  ];

  # ── Time & Locale ─────────────────────────────────────────────────────────
  time.timeZone = "Africa/Cairo";
  services.timesyncd.enable = true;

  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "ar_EG.UTF-8";
    LC_IDENTIFICATION = "ar_EG.UTF-8";
    LC_MEASUREMENT = "ar_EG.UTF-8";
    LC_MONETARY = "ar_EG.UTF-8";
    LC_NAME = "ar_EG.UTF-8";
    LC_NUMERIC = "ar_EG.UTF-8";
    LC_PAPER = "ar_EG.UTF-8";
    LC_TELEPHONE = "ar_EG.UTF-8";
    LC_TIME = "ar_EG.UTF-8";
  };

  # ── Desktop (GNOME + GDM Passwordless Auto-Login) ─────────────────────────
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;

  services.displayManager.autoLogin = {
    enable = true;
    user = "noha";
  };
  # Avoid NixOS GDM + Wayland auto-login race condition against tty1 getty.
  systemd.services."getty@tty1".enable = false;
  systemd.services."autovt@tty1".enable = false;
  # Prevent nixos-rebuild switch from terminating an active GNOME desktop session.
  systemd.services.display-manager.restartIfChanged = false;

  # Keyboard layouts: English + Arabic with Alt+Shift toggle across Wayland & XWayland.
  services.xserver.xkb = {
    layout = "us,ara";
    variant = "";
    options = "grp:alt_shift_toggle";
  };

  # Declarative GNOME dconf defaults (dark mode, English+Arabic Alt+Shift, NumLock).
  programs.dconf = {
    enable = true;
    profiles.user.databases = [
      {
        settings = {
          "org/gnome/desktop/interface" = {
            color-scheme = "prefer-dark";
            gtk-theme = "adw-gtk3-dark";
            icon-theme = "Adwaita";
            font-name = "Noto Sans 11";
            document-font-name = "Noto Sans 11";
            monospace-font-name = "JetBrainsMono Nerd Font 11";
            font-antialiasing = "rgba";
            font-hinting = "slight";
          };
          "org/gnome/desktop/input-sources" = {
            sources = [
              (lib.gvariant.mkTuple [ "xkb" "us" ])
              (lib.gvariant.mkTuple [ "xkb" "ara" ])
            ];
            mru-sources = [
              (lib.gvariant.mkTuple [ "xkb" "us" ])
              (lib.gvariant.mkTuple [ "xkb" "ara" ])
            ];
            xkb-options = [ "grp:alt_shift_toggle" ];
          };
          "org/gnome/desktop/peripherals/keyboard" = {
            numlock-state = true;
            remember-numlock-state = true;
          };
          "org/gnome/shell/keybindings" = {
            show-screenshot-ui = [ "Print" "<Super><Shift>s" "<Super><Shift>a" ];
            screenshot = [ "<Shift>Print" "<Super>Print" ];
            screenshot-window = [ "<Alt>Print" ];
            show-screen-recording-ui = [ "<Ctrl><Shift><Alt>r" ];
          };
        };
      }
    ];
  };

  # ── Printing & Audio (PipeWire) ───────────────────────────────────────────
  services.printing.enable = true;

  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    wireplumber.enable = true;
  };

  # ── Security & Sudo ───────────────────────────────────────────────────────
  # Passwordless sudo for wheel members (noha).
  security.sudo.wheelNeedsPassword = false;

  # ── Users ─────────────────────────────────────────────────────────────────
  users.users."noha" = {
    isNormalUser = true;
    description = "noha";
    extraGroups = [ "networkmanager" "wheel" "video" "render" ];
    linger = true;
    packages = with pkgs; [ ];
  };

  # ── Local Search (SearXNG on loopback :8888) ──────────────────────────────
  services.searx = {
    enable = true;
    package = pkgs.searxng;
    redisCreateLocally = true;
    settings = {
      server = {
        port = 8888;
        bind_address = "127.0.0.1";
        secret_key = "local-family-searxng-loopback-only";
        limiter = false;
      };
      search.formats = [ "html" "json" ];
      engines = [
        { name = "stackoverflow"; engine = "stackoverflow"; shortcut = "so"; }
        { name = "github"; engine = "github"; shortcut = "gh"; }
        { name = "arxiv"; engine = "arxiv"; shortcut = "ar"; }
        { name = "google"; engine = "google"; }
      ];
    };
  };

  # ── Containers (Podman + Distrobox for exact Ubuntu 24.04 LTS LibreOffice) ─
  virtualisation.podman = {
    enable = true;
  };

  # ── AppImage & Prebuilt ELF Compatibility ─────────────────────────────────
  # GNOME Document Viewer (Papers) is the default PDF app; Ubuntu 24.04 LTS LibreOffice Writer handles Office docs.
  xdg.mime.defaultApplications = {
    "application/pdf" = "org.gnome.Papers.desktop";
    "application/x-pdf" = "org.gnome.Papers.desktop";
    "image/vnd.djvu" = "org.gnome.Papers.desktop";
    "image/vnd.djvu+multipage" = "org.gnome.Papers.desktop";
    "application/vnd.openxmlformats-officedocument.wordprocessingml.document" = "ubuntu-24-04-libreoffice-writer.desktop";
    "application/vnd.oasis.opendocument.text" = "ubuntu-24-04-libreoffice-writer.desktop";
    "application/msword" = "ubuntu-24-04-libreoffice-writer.desktop";
    "application/rtf" = "ubuntu-24-04-libreoffice-writer.desktop";
  };
  # Note: programs.firefox (with Arabic typography preferences) is configured in modules/arabic-fonts.nix.
  programs.appimage = {
    enable = true;
    binfmt = true;
  };
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib
      libsecret
      dbus.lib
      sqlite.out
    ];
  };

  environment.variables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
    NIXOS_OZONE_WL = "1";
    MOZ_ENABLE_WAYLAND = "1";
    LESS = "-R";
    LIBSQLITE = "${pkgs.sqlite.out}/lib/libsqlite3.so";
  };

  # ── Nix, Storage, Swap & OOM Protection (tuned for 6.7 GiB RAM + NVMe) ───
  nixpkgs.config.allowUnfree = true;
  system.autoUpgrade.enable = false;

  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = false;
    min-free = 10737418240; # 10 GiB
    max-free = 21474836480; # 20 GiB
    max-jobs = 2;
    cores = 4;
  };
  nix.gc.automatic = false;
  nix.optimise.automatic = false;

  services.fstrim.enable = true;
  services.journald.extraConfig = ''
    SystemMaxUse=500M
    RuntimeMaxUse=100M
  '';

  zramSwap = {
    enable = true;
    memoryMax = 4294967296; # 4 GiB compressed RAM swap alongside NVMe swap
    algorithm = "zstd";
  };
  systemd.oomd.enableUserSlices = true;

  # ── System Packages ───────────────────────────────────────────────────────
  environment.systemPackages = with pkgs; [
    # Agent command centers, CLIs & visual verification screenshot helper
    (pkgs.callPackage ./modules/antigravity-hub.nix { })
    (pkgs.callPackage ./modules/codex.nix { })
    (pkgs.callPackage ./modules/take-screenshot.nix { })
    bubblewrap
    # Standalone Google CLI used by Remote Control on x86_64 Linux.
    (stdenv.mkDerivation {
      pname = "antigravity-cli";
      version = "1.5.18";
      src = fetchurl {
        url = "https://storage.googleapis.com/antigravity-public/antigravity-cli/1.5.18-6386224290725888/linux-x64/cli_linux_x64.tar.gz";
        hash = "sha512-7zeeyGlxkRL2lujHz933dmGHEuWPw45T34CAHWUoq7Rnd4LHyHePnAnJEj+kTCwyZ10ijAbyqPeo9CFOdfW7Jg==";
      };
      sourceRoot = ".";
      nativeBuildInputs = [ autoPatchelfHook ];
      buildInputs = [ stdenv.cc.cc.lib ];
      installPhase = "install -Dm755 antigravity $out/bin/agy";
    })
    claude-code
    claude-agent-acp

    # ArtCraft creative suite (all 13 apps + CLIs, with full system Arabic & Latin fonts mounted in /usr/share/fonts)
    (pkgs.callPackage ./modules/artcraft-apps.nix { extraFonts = config.fonts.packages; }).artcraft-suite

    # Compilers, runtimes, build tools and debuggers
    rustc cargo rustfmt clippy rust-analyzer
    gcc clang clang-tools cmake meson ninja pkg-config gnumake gdb lldb
    nodejs_24 typescript pnpm yarn bun go delve lua luajit uv dart-sass
    (python3.withPackages (p: [ p.pip p.pytest p.coverage p.debugpy p.pynvim p.pylatexenc ]))

    # Editor and compiled Treesitter parsers (Lazy manages Lua plugins in ~/nvim)
    neovim tree-sitter
    (linkFarm "neovim-parser-site" [ {
      name = "share/nvim/site";
      path = symlinkJoin {
        name = "neovim-parsers";
        paths = vimPlugins.nvim-treesitter.withAllGrammars.dependencies;
      };
    } ])

    # Language servers, formatters and linters
    gopls vscode-langservers-extracted typescript-language-server yaml-language-server
    nil bash-language-server pyright lua-language-server marksman taplo markdown-oxide
    harper tailwindcss-language-server emmet-language-server
    stylua shfmt gofumpt gotools prettier prettierd eslint eslint_d nixpkgs-fmt nixfmt
    alejandra black isort ruff shellcheck selene golangci-lint yamllint htmlhint
    markdownlint-cli2 cppcheck actionlint gitleaks semgrep sql-formatter

    # Neovim integrations, clipboard, preview and search
    git gh ripgrep fd curl unzip zip wget fzf just jq file icu lazygit
    markdown-toc ghostscript tectonic mermaid-cli plantuml graphviz jdk
    imagemagick wl-clipboard xclip xdg-utils trash-cli sqlite kitty wezterm
    vscode-js-debug hurl html-tidy postgresql_17 wrangler

    # Everyday family, media, office & LAN sharing apps
    localsend
    mpv
    celluloid
    loupe
    # Ubuntu 24.04 LTS LibreOffice Writer 24.2 (via Distrobox; host LibreOffice omitted to avoid version conflicts).
    # Scopes Arabic UI/navigation (LANG/LC_MESSAGES/LANGUAGE=ar_EG.UTF-8) strictly to LibreOffice while keeping the rest of NixOS in English.
    distrobox
    (pkgs.writeShellScriptBin "libreoffice" ''
      exec ${pkgs.distrobox}/bin/distrobox-enter -n ubuntu-24-04 -- env LANG=ar_EG.UTF-8 LC_MESSAGES=ar_EG.UTF-8 LANGUAGE=ar libreoffice "$@"
    '')
    (pkgs.writeShellScriptBin "soffice" ''
      exec ${pkgs.distrobox}/bin/distrobox-enter -n ubuntu-24-04 -- env LANG=ar_EG.UTF-8 LC_MESSAGES=ar_EG.UTF-8 LANGUAGE=ar soffice "$@"
    '')
    pdfarranger
    poppler-utils
    qpdf
    yt-dlp
    ffmpeg
    pavucontrol
    qbittorrent
    adw-gtk3
    adwaita-icon-theme
    appimage-run

    # Study, reading & additional browsers
    sioyek
    obsidian
    calibre
    anki-bin
    google-chrome
    chromium

    # System monitoring, diagnostics & hardware inspection
    btop
    ncdu
    rsync
    tree
    tldr
    pciutils
    usbutils
    lsof
    strace
    dig
  ];

  environment.pathsToLink = [ "/share/nvim/site" ];

  system.stateVersion = "26.05";
}
