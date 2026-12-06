{ config, lib, ... }:

{
  networking = {
    hostName = "msi";
    nftables.enable = true;
    enableIPv6 = false;

    modemmanager.enable = false;

    nameservers = [
      "9.9.9.9#dns.quad9.net"
      "149.112.112.112#dns.quad9.net"
    ];

    firewall = {
      enable = true;
      allowPing = false;

      # 26.11 varsayilani "loose"; rp_filter=1 sysctl'i ile tutarli olmali.
      checkReversePath = "strict";

      filterForward = true;

      logRefusedConnections = true;
      logReversePathDrops = true;
    };

    # dex11 (Claude) cikisi: yalnizca loopback ve LAN disi TCP/443.
    # Soketsiz paketler (skuid yok) dex11 zincirine girmez.
    nftables.tables.dex11-egress = {
      family = "inet";
      content = ''
        chain output {
          type filter hook output priority filter; policy accept;
          meta skuid ${toString config.users.users.dex11.uid} jump dex11
        }

        chain dex11 {
          oifname "lo" accept
          meta nfproto != ipv4 counter reject
          ip daddr { 10.0.0.0/8, 100.64.0.0/10, 169.254.0.0/16, 172.16.0.0/12, 192.168.0.0/16, 224.0.0.0/4 } counter reject
          tcp dport 443 accept
          counter reject
        }
      '';
    };

    networkmanager = {
      enable = true;

      dns = lib.mkForce "none";

      settings.main.systemd-resolved = false;

      wifi.powersave = false;

      unmanaged = [ "type:wifi-p2p" ];

      wifi.macAddress = "stable";
      ethernet.macAddress = "stable";

      connectionConfig = {
        "ipv4.dhcp-send-hostname" = false;
      };
    };
  };

  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNSOverTLS = true;

      DNSSEC = false;

      Domains = [ "~." ];

      FallbackDNS = [ ];

      LLMNR = false;
      MulticastDNS = false;
    };
  };

  services.chrony = {
    enable = true;
    enableNTS = true;
    servers = [
      "time.cloudflare.com"
      "nts.netnod.se"
      "ptbtime1.ptb.de"
    ];

    # ipv6.disable=1 altinda IPv6 soketi acilamaz.
    extraFlags = [ "-4" ];
  };

  boot.kernel.sysctl = {
    "net.ipv4.tcp_syncookies" = 1;
    "net.ipv4.tcp_rfc1337" = 1;

    "net.ipv4.icmp_echo_ignore_broadcasts" = 1;
    "net.ipv4.icmp_ignore_bogus_error_responses" = 1;

    "net.ipv4.conf.all.rp_filter" = 1;
    "net.ipv4.conf.default.rp_filter" = 1;

    "net.ipv4.conf.all.accept_redirects" = 0;
    "net.ipv4.conf.default.accept_redirects" = 0;
    "net.ipv4.conf.all.secure_redirects" = 0;
    "net.ipv4.conf.default.secure_redirects" = 0;
    "net.ipv4.conf.all.send_redirects" = 0;
    "net.ipv4.conf.default.send_redirects" = 0;

    "net.ipv4.conf.all.accept_source_route" = 0;
    "net.ipv4.conf.default.accept_source_route" = 0;

    "net.ipv4.conf.all.arp_ignore" = 1;
    "net.ipv4.conf.default.arp_ignore" = 1;
    "net.ipv4.conf.all.arp_announce" = 2;
    "net.ipv4.conf.default.arp_announce" = 2;
  };
}
