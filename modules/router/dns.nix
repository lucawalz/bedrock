{
  config,
  pkgs,
  lib,
  inventory,
  secretsDir,
  ...
}:
let
  adminUser = "admin";
  configFile = "/var/lib/AdGuardHome/AdGuardHome.yaml";
  injectAdminUser = pkgs.writeShellScript "adguard-inject-admin" ''
    export ADGUARD_ADMIN_HASH="$(cat ${config.age.secrets.adguard-admin.path})"
    ${lib.getExe pkgs.yq-go} -i \
      '.users = [{"name": "${adminUser}", "password": strenv(ADGUARD_ADMIN_HASH)}]' \
      "${configFile}"
  '';
in
{
  services.resolved.enable = false;

  networking.resolvconf.useLocalResolver = true;

  age.secrets.adguard-admin = {
    file = "${secretsDir}/adguard-admin.age";
    mode = "0400";
    owner = "root";
    group = "root";
  };

  systemd.services.adguardhome = {
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];

    restartTriggers = [ config.age.secrets.adguard-admin.file ];

    serviceConfig.ExecStartPre = [
      ("+" + injectAdminUser)
    ];
  };

  services.adguardhome = {
    enable = true;
    mutableSettings = false;

    settings = {
      http = {
        address = "127.0.0.1:3000";
        session_ttl = "12h";
      };
      users = [ ];
      dns = {
        bind_hosts = [ "0.0.0.0" ];
        port = 53;
        bootstrap_dns = [
          "1.1.1.1"
          "9.9.9.9"
        ];
        upstream_dns = [
          "tls://1.1.1.1"
          "https://dns.quad9.net/dns-query"
        ];
      };
      filtering = {
        protection_enabled = true;
        filtering_enabled = true;
        rewrites = [
          {
            domain = "*.syslabs.dev";
            answer = inventory.serviceVip;
            enabled = true;
          }
        ];
      };
      querylog = {
        enabled = true;
        file_enabled = false;
        size_memory = 1000;
        interval = "24h";
      };
      statistics = {
        enabled = true;
        interval = "168h";
      };
      filters = [
        {
          enabled = true;
          url = "https://adguardteam.github.io/HostlistsRegistry/assets/filter_1.txt";
          name = "AdGuard DNS filter";
          id = 1;
        }
        {
          enabled = true;
          url = "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/native.lgwebos.txt";
          name = "HaGeZi LG webOS tracker";
          id = 2;
        }
      ];
    };
  };
}
