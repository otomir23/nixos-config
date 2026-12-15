{ inputs }: final: prev: let
  system = prev.stdenv.hostPlatform.system;
  flakeMaintainers = import ../maintainers.nix;
  callPackage = final.newScope { inherit flakeMaintainers; };
in {
  jetbrains-fleet = callPackage ./fleet.nix {};
  justlauncher = callPackage ./justlauncher.nix {};
  nightfox-gtk-theme = callPackage ./nightfox-gtk-theme.nix {};
  tidaLuna = callPackage ./tidaluna.nix {
    injections = inputs.tidaLuna.packages.${system};
  };
  ableton-patcher = callPackage ./ableton-patcher.nix {};
  ableton-live-12 = callPackage ./ableton-live-patched.nix { ableton-live = prev.ableton-live-12; };
  ableton-live-11 = callPackage ./ableton-live-patched.nix { ableton-live = prev.ableton-live-11; };
  yabridge = callPackage ./yabridge.nix { yabridge = prev.yabridge; };
  discord-phoenix = callPackage ./discord-phoenix.nix {};

  # packages from flakes that dont provide their own overlay
  helium = inputs.helium-nix.packages.${system}.default;
  yukigram = inputs.yukigram.packages.${system}.nonisolated;
}
