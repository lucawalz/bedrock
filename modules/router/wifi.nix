{ config, secretsDir, ... }:
{
  age.secrets.tv-wifi-password = {
    file = "${secretsDir}/tv-wifi-password.age";
    mode = "0400";
    owner = "root";
    group = "root";
  };

  systemd.services.hostapd = {
    after = [ "sys-subsystem-net-devices-br30.device" ];
    requires = [ "sys-subsystem-net-devices-br30.device" ];
    restartTriggers = [ config.age.secrets.tv-wifi-password.file ];
  };

  services.hostapd = {
    enable = true;
    radios.wlan0 = {
      band = "5g";
      channel = 36;
      countryCode = "DE";
      wifi4.enable = true;
      wifi5.enable = true;
      networks.wlan0 = {
        ssid = "bedrock-tv";
        authentication = {
          mode = "wpa2-sha1";
          wpaPasswordFile = config.age.secrets.tv-wifi-password.path;
        };
        settings.bridge = "br30";
      };
    };
  };
}
