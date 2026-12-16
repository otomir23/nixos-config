({ config, lib, pkgs, ... }: let
  cfg = config.modules.fingerprint;
  pamExec = "${config.security.pam.package}/lib/security/pam_exec.so";
in {
  options.modules.fingerprint = {
    enable = lib.mkEnableOption "fingerprint unlock";
    lidOpenOnly = lib.mkOption {
      description = "Skip fingerprint auth when the laptop lid is closed.";
      default = true;
      type = lib.types.bool;
    };
  };

  options.security.pam.services = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule ({ config, ... }: let
      fprintd = config.rules.auth.fprintd or null;
    in {
      config = lib.mkIf (cfg.enable && cfg.lidOpenOnly) (let
        # exit code is 1 if any lid exists and is closed, 0 otherwise
        lidOpen = pkgs.writers.writeNu "pam-lid-open" ''
          for file in (glob /proc/acpi/button/lid/*/state) {
            if not (open $file | str contains "open") {
              exit 1
            }
          }
        '';
      in {
        # ref: https://www.man7.org/linux/man-pages/man5/pam.d.5.html
        rules.auth.fprintd-lid = {
          enable = fprintd != null && fprintd.enable;
          order = if fprintd != null then fprintd.order - 1 else 0;
          control = "[success=ignore default=1]"; # default=1 means skip one module (fprind) for any non-zero exit code
          modulePath = pamExec;
          args = [ "quiet" "${lidOpen}" ];
        };
      });
    }));
  };

  config = lib.mkIf cfg.enable {
    services.fprintd.enable = true;
    security.pam.services.login.fprintAuth = true;
  };
})
