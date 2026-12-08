# stolen from https://github.com/435vic/vicOS/blob/42760eab71a6be1a1b4106fe553ecf541389fc8e/packages/discord-phoenix/default.nix
{
  flakeMaintainers,
  lib,
  stdenv,
  fetchurl,
  fetchFromGitHub,
  brotli,
  nodejs_24,
  autoPatchelfHook,
  addDriverRunpath,
  makeWrapper,
  makeDesktopItem,
  copyDesktopItems,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  cairo,
  cups,
  curl,
  dbus,
  expat,
  fontconfig,
  freetype,
  glib,
  libdrm,
  libgbm,
  libglvnd,
  libpulseaudio,
  libsecret,
  libva,
  libx11,
  libxcb,
  libxcomposite,
  libxcursor,
  libxdamage,
  libxext,
  libxfixes,
  libxi,
  libxkbcommon,
  libxrandr,
  nspr,
  nss,
  pango,
  pipewire,
  systemd,
  vulkan-loader,
  wayland,
  xdg-utils,
}:

let
  pname = "discord-phoenix";
  version = "2.0.2";

  src = fetchurl {
    url = "https://development.dl2.discordapp.net/distro/phoenix/development/linux/x64/${version}/full.distro";
    hash = "sha256-VonmR5vcy1RwMDSbNHXfmLN7mHTtdRttkn6mg4iP8IQ=";
  };

  patcherSrc = fetchFromGitHub {
    owner = "Vendicated";
    repo = "DiscordPhoenixPatcher";
    rev = "f4ba800b0ab81b22495ac8a162972565d339a7c2";
    hash = "sha256-C4k5vCzTfIp5/Vk+DkPy85+BIIQwiyLe3hg8fjdIZ10=";
  };

  # Libraries directly linked (DT_NEEDED) by DiscordDevelopment, helpers, and libcef.so
  buildInputs = [
    stdenv.cc.cc.lib
    alsa-lib
    at-spi2-atk
    at-spi2-core
    cairo
    cups
    dbus
    expat
    glib
    libgbm
    libpulseaudio
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxkbcommon
    libxrandr
    nspr
    nss
    pango
    systemd
  ];

  # Additional libraries loaded at runtime via dlopen (Wayland, Vulkan, VA-API, OpenGL, PipeWire, etc.)
  runtimeLibs = buildInputs ++ [
    curl
    fontconfig
    freetype
    libdrm
    libglvnd
    libsecret
    libva
    libxcursor
    libxi
    pipewire
    vulkan-loader
    wayland
  ];
in
stdenv.mkDerivation {
  inherit
    pname
    version
    src
    buildInputs
    ;

  dontConfigure = true;
  dontStrip = true;

  nativeBuildInputs = [
    brotli
    nodejs_24
    autoPatchelfHook
    addDriverRunpath
    makeWrapper
    copyDesktopItems
  ];

  # Preserve $ORIGIN-relative lookups (e.g. $ORIGIN/../lib/discord-phoenix and libcef's $ORIGIN)
  # while ensuring dlopen'd libraries are also resolvable via RUNPATH.
  appendRunpaths = [
    "${lib.makeLibraryPath runtimeLibs}"
  ];

  desktopItems = [
    (makeDesktopItem {
      name = "com.discord.libdiscord";
      desktopName = "Discord Phoenix";
      genericName = "Internet Messenger";
      comment = "Discord Phoenix (Rust native client)";
      exec = "discord-phoenix %U";
      icon = "com.discord.libdiscord";
      startupWMClass = "com.discord.libdiscord";
      categories = [
        "Network"
        "InstantMessaging"
      ];
      mimeTypes = [
        "x-scheme-handler/discord"
      ];
      startupNotify = true;
      terminal = false;
    })
  ];

  unpackPhase = ''
    runHook preUnpack
    brotli -dc "$src" | tar -xf -
    runHook postUnpack
  '';

  buildPhase = ''
    runHook preBuild
    node --input-type=module -e '
      import { readFileSync, writeFileSync } from "node:fs";
      import { patchPhoenixHost } from "${patcherSrc}/src/lib/apk/native.ts";

      const target = "files/bin/DiscordDevelopment";
      const bytes = new Uint8Array(readFileSync(target));
      patchPhoenixHost(bytes, "x86_64");
      writeFileSync(target, bytes);
    '
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    # Keep the exact bin + lib/discord-phoenix relative layout so
    # $ORIGIN/../lib/discord-phoenix and helper lookups resolve properly.
    mkdir -p "$out/libexec/discord-phoenix/bin" \
             "$out/libexec/discord-phoenix/lib" \
             "$out/bin" \
             "$out/share"

    cp -a files/bin/DiscordDevelopment "$out/libexec/discord-phoenix/bin/DiscordDevelopment"
    cp -a files/lib/discord-phoenix "$out/libexec/discord-phoenix/lib/discord-phoenix"
    cp -a files/discord-packaging.json "$out/libexec/discord-phoenix/discord-packaging.json"
    chmod -R u+w "$out/libexec/discord-phoenix"

    if [ -d files/share/icons ]; then
      cp -r files/share/icons "$out/share/icons"
    fi

    makeWrapper "$out/libexec/discord-phoenix/bin/DiscordDevelopment" "$out/bin/discord-phoenix" \
      --prefix PATH : "${lib.makeBinPath [ xdg-utils ]}"

    runHook postInstall
  '';

  preFixup = ''
    # discord-openh264-helper dlopens an embedded libopenh264.so from a memfd
    # which depends on libstdc++.so.6; pre-linking it ensures it's already loaded.
    patchelf --add-needed libstdc++.so.6 "$out/libexec/discord-phoenix/lib/discord-phoenix/discord-openh264-helper"
  '';

  postFixup = ''
    # Add /run/opengl-driver/lib to RUNPATH for GPU/Vulkan/VA-API/CUDA drivers on NixOS
    addDriverRunpath "$out/libexec/discord-phoenix/bin/DiscordDevelopment"
    addDriverRunpath "$out/libexec/discord-phoenix/lib/discord-phoenix/discord_media"
    addDriverRunpath "$out/libexec/discord-phoenix/lib/discord-phoenix/video-codec-probe"
    addDriverRunpath "$out/libexec/discord-phoenix/lib/discord-phoenix/modules/discord_cef-0/discord_cef/libcef.so"
  '';

  meta = {
    description = "Discord Phoenix (Rust native client) patched with DiscordPhoenixPatcher";
    homepage = "https://discord-phoenix-patcher.vendicated.workers.dev/";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "discord-phoenix";
    maintainers = [ flakeMaintainers.damir ];
  };
}
