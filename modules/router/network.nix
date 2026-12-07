{ inventory, ... }:
{
  networking = {
    useDHCP = false;
    useNetworkd = true;
    networkmanager.enable = false;
  };

  systemd.network = {
    enable = true;

    netdevs = {
      "10-vlan20" = {
        netdevConfig = {
          Name = "vlan20";
          Kind = "vlan";
        };
        vlanConfig.Id = 20;
      };
      "10-vlan30" = {
        netdevConfig = {
          Name = "vlan30";
          Kind = "vlan";
        };
        vlanConfig.Id = 30;
      };
      "10-br30".netdevConfig = {
        Name = "br30";
        Kind = "bridge";
      };
    };

    networks = {
      "20-end0" = {
        matchConfig.Name = "end0";
        networkConfig.DHCP = "yes";
        linkConfig.RequiredForOnline = "no";
        vlan = [
          "vlan20"
          "vlan30"
        ];
      };
      "30-vlan20" = {
        matchConfig.Name = "vlan20";
        address = [ "${inventory.gateway}/24" ];
        linkConfig.RequiredForOnline = "routable";
      };
      "30-vlan30" = {
        matchConfig.Name = "vlan30";
        networkConfig.Bridge = "br30";
        linkConfig.RequiredForOnline = "no";
      };
      "30-br30" = {
        matchConfig.Name = "br30";
        address = [ "10.30.0.1/24" ];
        linkConfig.RequiredForOnline = "no";
      };
    };
  };
}
