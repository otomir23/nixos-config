# small yabridge wrapper to remove LD_PRELOAD from env cuz ableton's libavx512emu breaks dlopen for libvulkan
# ref: https://github.com/NixOS/nixpkgs/blob/8dadfa6fde2657da2ffee788765b7b6136ffe2a5/pkgs/by-name/ya/yabridge/package.nix#L156
{ yabridge }: yabridge.overrideAttrs (prev: {
  postInstall = ''
    for exe in "$out"/bin/*.exe; do
      substituteInPlace "$exe" \
        --replace-fail 'exec "$WINELOADER"' 'unset LD_PRELOAD LD_LIBRARY_PATH; exec "$WINELOADER"'
    done
  '';
})
