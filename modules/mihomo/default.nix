({ config, lib, pkgs, ... }: let
  cfg = config.modules.mihomo;
  yamlFormat = pkgs.formats.yaml {};
  settings = lib.recursiveUpdate (import ./settings.nix) cfg.settings;
  sharedConfig = yamlFormat.generate "mihomo.yml" settings;
  runtimeConfig = "/run/mihomo/config.yaml";
  writeNu = pkgs.writers.writeNu;
in {
  options.modules.mihomo = {
    enable = lib.mkEnableOption "mihomo tun & webui";
    settings = lib.mkOption {
      type = yamlFormat.type;
      default = {};
      description = "Overrides for the shared settings.";
    };
    proxyProvidersFile = lib.mkOption {
      type = lib.types.str;
      default = "/etc/mihomo/proxy-providers.yaml";
      description = "Runtime path to a YAML file with a proxy providers.";
    };
  };
  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      (pkgs.makeDesktopItem {
        name = "mihomo-webui";
        desktopName = "Mihomo WebUI";
        comment = "Web dashboard to manage Mihomo proxy";
        exec = "xdg-open http://localhost:9090/ui";
        terminal = false;
        categories = [
          "Utility"
          "System"
        ];
        startupNotify = true;
      })
    ];

    services.mihomo = {
      enable = true;
      configFile = runtimeConfig;
      webui = pkgs.metacubexd;
      tunMode = true;
      processesInfo = true;
    };
    systemd.services.mihomo = {
      requires = [ "mihomo-config.service" ];
      after = [ "mihomo-config.service" ];
      restartTriggers = [ sharedConfig ];
    };

    # i want to keep proxy providers outside of the store,
    # so im merging the generated config with a provided file from module options
    systemd.services.mihomo-config = {
      description = "Merge Mihomo configurations";
      partOf = [ "mihomo.service" ];
      unitConfig.RequiresMountsFor = [ cfg.proxyProvidersFile ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        RuntimeDirectory = "mihomo";
        RuntimeDirectoryMode = "0700";
        UMask = "0077";
        LoadCredential = "proxy-providers.yaml:${cfg.proxyProvidersFile}";
        ProtectHome = true;
        ProtectSystem = "strict";
        ExecStart = writeNu "merge-mihomo-configs" ''
          open ${sharedConfig}
            | merge deep (open ($env.CREDENTIALS_DIRECTORY | path join "proxy-providers.yaml") | select proxy-providers)
            | save --force ${runtimeConfig}
        '';
      };
    };

    # makes it work better i dont remember honestly
    services.resolved.enable = true;
    networking.firewall.checkReversePath = "loose";
  };
})
