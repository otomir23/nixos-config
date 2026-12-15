{ ... }: {
  services.kanshi = {
    enable = true;
    systemdTarget = "graphical-session.target";
    settings = [
      {
        output = {
          criteria = "eDP-1"; # laptop screen
          mode = "2256x1504@59.999";
          scale = 1.5;
        };
      }
      {
        output = {
          criteria = "Samsung Electric Company LU28R55 H4ZN800464"; # dock screen
          mode = "3840x2160@60.000";
          scale = 1.5;
        };
      }
      {
        profile = {
          name = "undocked";
          outputs = [
            {
              criteria = "eDP-1";
              status = "enable";
            }
          ];
        };
      }
      {
        profile = {
          name = "docked";
          outputs = [
            {
              criteria = "eDP-1";
              status = "disable";
            }
            {
              criteria = "Samsung Electric Company LU28R55 H4ZN800464";
              status = "enable";
            }
          ];
        };
      }
    ];
  };
}
