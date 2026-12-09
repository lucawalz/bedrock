{ config, secretsDir, ... }:
{
  age.secrets.tv-wifi-password = {
    file = "${secretsDir}/tv-wifi-password.age";
    mode = "0400";
    owner = "root";
    group = "root";
  };

  systemd.services.hostapd = {
    wantedBy = [ "sys-subsystem-net-devices-wlan0.device" ];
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
      wifi4 = {
        enable = true;
        capabilities = [
          "HT40+"
          "SHORT-GI-20"
          "SHORT-GI-40"
        ];
      };
      wifi5 = {
        enable = true;
        operatingChannelWidth = "80";
        capabilities = [ "SHORT-GI-80" ];
      };
      settings.vht_oper_centr_freq_seg0_idx = 42;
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
