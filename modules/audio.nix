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
    # dirty hack for Audient iD14 losing its right channel after sleep: deauthing it rignt before sleep
    unauthDeviesOnSuspend = lib.mkOption {
      description = "List of USB audo device IDs that need to be unauthed before suspend and reauthed after.";
      default = [];
      type = lib.types.listOf (lib.types.strMatching "[0-9a-f]{4}:[0-9a-f]{4}");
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
    powerManagement = lib.mkIf (cfg.unauthDeviesOnSuspend != []) (let
      setUsbAuthorized = pkgs.writers.writeNu "usb-audio-set-authorized" ''
        const targets = ${builtins.toJSON cfg.unauthDeviesOnSuspend}

        def main [value: string] {
          for dev in (ls /sys/bus/usb/devices | get name) {
            let vendor = try { open $"($dev)/idVendor" | str trim } catch { continue }
            let product = try { open $"($dev)/idProduct" | str trim } catch { continue }
            let id = $"($vendor):($product)"

            if $id in $targets {
              print $"usb-audio-set-authorized[nixos-config/modules/audio]: set authorized=($value) for ($id) at ($dev)"
              try { $value | save -f $"($dev)/authorized" }
            }
          }
        }
      '';
    in {
      powerDownCommands = "${setUsbAuthorized} 0";
      resumeCommands = "${setUsbAuthorized} 1";
    });
    environment.systemPackages = with pkgs; [
      wiremix
    ];
  };
})
