{ config, pkgs, ... }:

let
  my-scripts = import ./pkgs/my-scripts { inherit pkgs; };
in

{
  imports = [ 
  ./timers/simplecron.nix
  ./timers/projman-load.nix
  ];

  _module.args.my-scripts = my-scripts;

  home.stateVersion = "25.05";

  home.packages = (import ./pkgs/home-pkgs.nix) { 
     inherit pkgs my-scripts; 
     };

   #programs.direnv = {
   # enable = true;
   # nix-direnv.enable = true;
   #};

  gtk = {
    enable = true;
    theme = { name = "Dracula"; package = pkgs.dracula-theme; };
    iconTheme = { name = "Dracula"; package = pkgs.dracula-icon-theme; };
    gtk4.theme = config.gtk.theme;   # keep Dracula on GTK4 apps too
  };

  # --- Portals for niri ----
  xdg.portal = {
    enable = true;
    config = {
      common = {
        default = ["gnome" "gtk"];
        "org.freedesktop.impl.portal.FileChooser" = "gtk";
        "org.freedesktop.impl.portal.ScreenCast" = "gnome";
        "org.freedesktop.impl.portal.Screenshot" = "gnome";
        "org.freedesktop.impl.portal.RemoteDesktop" = "gnome";
      };
    };
    xdgOpenUsePortal = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal
      xdg-desktop-portal-gtk
      xdg-desktop-portal-gnome
    ];
  };

#----mimeApps config----
xdg.mimeApps = {
  enable = true;
  defaultApplications = {
    # PDF
    "application/pdf" = "org.gnome.Evince.desktop";

    # Text Files (.txt) -> Gedit
    "text/plain" = "org.gnome.gedit.desktop";

    # Directories -> Nautilus
    "inode/directory" = "org.gnome.Nautilus.desktop";

    # Web Links -> Firefox
    "text/html" = "firefox.desktop";
    "x-scheme-handler/http" = "firefox.desktop";
    "x-scheme-handler/https" = "firefox.desktop";
    "x-scheme-handler/about" = "firefox.desktop";
    "x-scheme-handler/unknown" = "firefox.desktop";

    # Images -> GNOME Image Viewer (optional defaults)
    "image/jpeg" = "org.gnome.eog.desktop";
    "image/png"  = "org.gnome.eog.desktop";

    # Terminal -> Alacritty
    "x-scheme-handler/terminal" = "Alacritty.desktop";
  };
};

# Force overwrite of mimeapps.list (Must be outside the block above)
xdg.configFile."mimeapps.list".force = true;

#---- Dracula theme----
 dconf.settings = {
    "org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark";
      gtk-theme = "Dracula";
      icon-theme = "Dracula";
      gtk-enable-primary-paste = true;
    };
};

# ---- Neovim ----
programs.neovim = {
  enable = true;
  withRuby = false;
  withPython3 = false;
  plugins = [pkgs.vimPlugins.dracula-vim];
  extraConfig = ''
    colorscheme dracula
    " Claude Code prompt opened with Ctrl+G: spell check on (z= lists suggestions, ]s / [s jump between errors)
    if $CLAUDECODE ==# '1'
      set spell spelllang=en_us
    endif
    " insert mode: Ctrl+L replaces the last misspelled word with the first suggestion
    inoremap <C-l> <c-g>u<Esc>[s1z=`]a<c-g>u
  '';
};

  # --- Mouse cursor ---
  home.pointerCursor = {
    name = "Dracula-cursors"; # Cursor theme 
    package = pkgs.dracula-theme;
    size = 24; # A standard, normal cursor size
    gtk.enable = true; # Ensures GTK apps use this cursor
  };

  home.sessionVariables = {
   # XCURSOR_THEME = "Dracula-cursors";
   # XCURSOR_SIZE = "24";
    PASSWORD_STORE_X_SELECTION = "primary";
    PASSWORD_STORE_DIR = "/home/oliveira/.password-store";
    #QT_QPA_PLATFORMTHEME = "qt6ct";
    OMP_NUM_THREADS = "1";
    GTK_CSD = "0";
    LD_PRELOAD = "${pkgs.gtk3-nocsd}/lib/libgtk3-nocsd.so.0";
    EXTERNAL_HD_UUID = "147466cd-2eea-4f9e-9221-b0dfaf9cbd1e";
  };

  programs.bash = {
    enable = true;
    shellAliases = {
      ls = "ls --color=auto";
      vi = "nvim";
      jmol = "jmol-wayland";
      bc = "bc -lq";
      md2pdf = "pandoc --pdf-engine=typst -V mainfont='DejaVu Serif' -V monofont='DejaVu Sans Mono' -f markdown+ascii_identifiers";
      nrs = "sudo nixos-rebuild switch --flake /home/oliveira/.nixos-config";
    };

  initExtra = ''
      export PS1='\[\e[1;32m\]\u@\h\[\e[1;97m\]:\[\e[1;34m\]\W\[\e[0m\]\$ '
      export TERM=xterm-256color
      export GPG_TTY=$(tty)
      export GPG_UNLOCK_KEY="alanbarros@protonmail.com"
      complete -W 'mount umount' external-hd-mount
      complete -W 'backup restore list prune delete help unlock mount check find check-download /tmp/external-hd/data' restic-gdrive
      #eval "$(direnv hook bash)"      

      # projman: g on a project makes projman exit and this shell cd into its PATH,
      # c/C open claude + a terminal in PATH and close this shell (and so its terminal)
      projman() {
        local f d
        f=$(mktemp -t projman-cd.XXXXXX) || return
        PROJMAN_CDFILE="$f" command projman "$@"
        d=$(cat "$f" 2>/dev/null); rm -f "$f"
        case $d in
          exit) exit ;;
          "cd "*) cd -- "''${d#cd }" ;;
        esac
      }

# Start Niri on tty1
  if [ "$(tty)" = "/dev/tty1" ]; then
     niri-auto-unlock.sh
  fi
'';
 
};

  services.mako = {
    enable = true;
    settings = {
      "default-timeout" = 5000;
      "font" = "monospace 16";
      "background-color" = "#2e3440";
      "border-color" = "#EE82EE";
    };
  };

#-- Taildrop service auto receiver

systemd.user.services.taildrop-receiver = {
  Unit = {
    Description = "Tailscale Taildrop File Receiver";
    After = [ "network-online.target" ];
  };
  Service = {
    ExecStartPre = "${pkgs.coreutils}/bin/mkdir -p %h/downloads/tailsdrop";
    ExecStart = "${pkgs.tailscale}/bin/tailscale file get --loop --conflict=rename %h/downloads/tailsdrop";
    Restart = "always";
    RestartSec = "10";
  };
  Install = {
    WantedBy = [ "default.target" ];
  };
};

  # --- GPG Configuration ---
  programs.gpg = {
    enable = true;
    settings = {
      # GPG settings here if needed
    };
  };

  services.gpg-agent = {
    enable = true;
    enableSshSupport = true;  # Enable SSH support if you use GPG for SSH keys
    defaultCacheTtl = 2592000;  # 30 days in seconds
    maxCacheTtl = 2592000;      # 30 days in seconds
    pinentry.package = pkgs.pinentry-curses;
    grabKeyboardAndMouse = true;
    
    # Any additional configuration options
    extraConfig = ''
      # Additional gpg-agent configuration can go here
    '';
  };

 home.file = {
    ".local/share/libgedit-gtksourceview-300/styles/dracula.xml".source = ./gedit/dracula.xml;
    ".config/niri/config.kdl".source = ./niri/config.kdl;
    ".config/gammastep/config.ini".source = ./gammastep/config.ini;
    ".config/alacritty/alacritty.toml".source = ./alacritty/alacritty.toml;
    ".config/swaylock/config".source = ./swaylock/config;
    ".config/simplecron/config".source = ./simplecron/config;
    ".config/openvpn/vpnufop.conf".source = ./openvpn/vpnufop.ovpn;
    ".config/waybar".source = ./waybar;
    ".config/wallpaper".source = ./wallpapers/wallpaper;
    ".config/cat_installer/ca.pem".source = ./certs/ca.pem;
    ".claude/bin/projman_claude.py".source = ./scripts/projman-claude;   # Claude's projman status helper
    ".claude/statusline.sh".source = ./scripts/claude-statusline;         # Claude Code status line
    };

}
