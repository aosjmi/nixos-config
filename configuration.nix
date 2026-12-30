{ config, pkgs, ... }:

{
  # ---------- ブート ----------
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 10; # EFI (1GB) が溢れないように
  boot.loader.efi.canTouchEfiVariables = true;

  # スワップはパーティションを作らず、メモリ圧縮の zram を使う
  zramSwap.enable = true;

  # ---------- ハードウェア ----------
  nixpkgs.config.allowUnfree = true;
  hardware.enableRedistributableFirmware = true;
  hardware.cpu.amd.updateMicrocode = true;

  hardware.graphics = {
    enable = true;
    enable32Bit = true; # Steam 用
  };

  # RTX 5060 Ti (Blackwell) はオープン版カーネルモジュールが必須
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.nvidia = {
    open = true;
    modesetting.enable = true;
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };

  # ---------- ネットワーク・地域 ----------
  networking.hostName = "desktop";
  networking.networkmanager.enable = true;

  time.timeZone = "Asia/Tokyo";
  i18n.defaultLocale = "en_US.UTF-8";
  console.keyMap = "us";

  # ---------- デスクトップ (sway) ----------
  programs.sway = {
    enable = true;
    wrapperFeatures.gtk = true;
    # sway は NVIDIA を公式サポートしていないため必要
    extraOptions = [ "--unsupported-gpu" ];
    # swaylock の設定 (ぼかし・時計) が swaylock-effects 前提なので差し替える
    extraPackages = with pkgs; [
      brightnessctl
      foot
      grim
      pulseaudio
      swayidle
      swaylock-effects
      wmenu
    ];
  };

  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true;
  };

  programs.thunar.enable = true;

  # polkit_gnome のエージェントを /run/current-system/sw/libexec から起動できるようにする
  environment.pathsToLink = [ "/libexec" ];

  # AI 操作用の仮想入力 (別 seat に割り当てて自分のカーソルと分ける)
  programs.ydotool.enable = true;

  # ---------- 日本語入力 ----------
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5.waylandFrontend = true;
    fcitx5.addons = [ pkgs.fcitx5-mozc ];
  };

  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-cjk-serif
    noto-fonts-color-emoji
    source-han-sans
    source-han-serif
    ipafont
    ipaexfont
    hackgen-font
    hackgen-nf-font
    nerd-fonts.jetbrains-mono
  ];

  # ---------- 音声 ----------
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # ---------- ユーザー ----------
  programs.zsh.enable = true;
  users.users.neb = {
    isNormalUser = true;
    shell = pkgs.zsh;
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "audio"
      config.programs.ydotool.group
    ];
    # ノート (Inspiron) からの SSH 用
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIESMPF4inJIulV53fHI6zqbwD3aJ0c3+EL8jAGRqC88E"
    ];
  };

  # ---------- SSH (鍵認証のみ) ----------
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  # Chromium のパスワード・Cookie の暗号鍵を保存する。ログイン時に自動で開く
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.sddm.enableGnomeKeyring = true;

  # ---------- アプリ ----------
  programs.steam.enable = true;
  programs.git.enable = true;
  # .gitconfig でコミットに GPG 署名している
  programs.gnupg.agent = {
    enable = true;
    pinentryPackage = pkgs.pinentry-gnome3;
  };
  programs.nano.enable = true;

  # ノートから持ってきた、ほかのディストリ向けバイナリ (~/.bin, rustup, npm など) を動かす
  programs.nix-ld.enable = true;

  environment.systemPackages = with pkgs; [
    # sway 周り (dotfiles が使っているもの)
    waybar
    mako
    wofi
    foot
    swaybg
    wlsunset
    cliphist
    wl-clipboard
    grim
    slurp
    wtype
    pavucontrol
    polkit_gnome
    sway-contrib.inactive-windows-transparency
    sway-contrib.grimshot
    playerctl
    libnotify
    jq
    wl-mirror
    (python3.withPackages (ps: [ ps.i3ipc ])) # ~/.local/bin/sway-swapnext 用

    # アプリ
    chromium
    firefox-devedition
    thunderbird
    zed-editor
    discord
    slack
    telegram-desktop
    proton-vpn
    mpv
    zathura

    # CLI
    rsync
    gh
    jujutsu
    chezmoi
    ripgrep
    fd
    fzf
    eza
    bat
    zoxide
    yazi
    btop
  ];

  # ---------- Nix ----------
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  # インストール時のバージョン。後から変更しない
  system.stateVersion = "26.11";
}
