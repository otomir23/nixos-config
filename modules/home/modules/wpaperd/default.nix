({ config, lib, ... }: let
  cfg = config.modules.wpaperd;
in {
  options.modules.wpaperd = {
    enable = lib.mkEnableOption "wallpapers with wpaperd";
  };
  config = lib.mkIf cfg.enable {
    services.wpaperd = {
      enable = true;
      settings = {
        any = {
          path = ./wallpapers.png;
        };
      };
    };
    wayland.windowManager.niri.settings.layer-rule = lib.mkIf config.wayland.windowManager.niri.enable {
      match._props.namespace = "^wpaperd";
      place-within-backdrop = true;
    };
  };
})
