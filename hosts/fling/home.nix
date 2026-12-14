{ pkgs, ... }: {
  imports = [
    ./kanshi.nix
  ];

  modules = {
    shell.enable = true;
    development.enable = true;
    desktop.enable = true;
    rbw.enable = true;
  };

  services = {
    figma-agent.enable = true;
    kdeconnect.enable = true;
  };

  home = {
    username = "damir";
    homeDirectory = "/home/damir";

    packages = with pkgs; [
      # music
      wineWow64Packages.yabridge
      yabridge
      yabridgectl
      winetricks
      tidaLuna
      easyeffects
      # art
      krita
      aseprite
      ligma
      # video
      obs-studio
      ffmpeg
      # chat
      vesktop
      discord-phoenix
      yukigram
      # gaming
      prismlauncher
      # misc
      qbittorrent
      # framework
      framework-tool
      framework-control
    ];

    # [!] read doc before changing
    stateVersion = "26.05";
  };

  programs = {
    firefox.enable = true;
    home-manager.enable = true;
  };
}
