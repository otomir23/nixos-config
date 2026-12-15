({ pkgs, config, lib, ... }: let
  cfg = config.modules.audio;
in {
  options.modules.audio = {
    enable = lib.mkEnableOption "PipeWire audio and musnix tuning";
    performance = lib.mkOption {
      description = "Optimize for performance at the cost of power efficency.";
      default = false;
      type = lib.types.bool;
    };
  };
  config = lib.mkIf cfg.enable {
    services.pulseaudio.enable = false;
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      jack.enable = true;
    };
    musnix = lib.mkIf cfg.performance {
      enable = true;
      rtcqs.enable = true;
    };
    security.pam.loginLimits = lib.mkIf (!cfg.performance) [
      {
        domain = "@audio";
        item = "memlock";
        type = "-";
        value = "unlimited";
      }
      {
        domain = "@audio";
        item = "rtprio";
        type = "-";
        value = "95";
      }
    ];
    boot.kernelParams = lib.mkIf cfg.performance [ "threadirqs" "iommu=pt" ];
    environment.systemPackages = with pkgs; [
      wiremix
    ];
  };
})
