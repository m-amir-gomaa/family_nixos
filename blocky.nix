{ config, pkgs, lib, ... }:

{
  # ── Resilient NetworkManager + Blocky DoH + Family Content Filtering ──────
  # Design guarantees:
  # 1. Pure NetworkManager + openresolv (no systemd-resolved conflict on switch/rollback).
  # 2. 127.0.0.1 (Blocky) is prepended FIRST in /etc/resolv.conf, while NetworkManager
  #    keeps the active link's DHCP router/tether DNS as a fail-safe second nameserver:
  #      • Normal domains  -> resolved via encrypted DoH (NOERROR + IP; never hits router).
  #      • Blocked domains -> Blocky returns authoritative 0.0.0.0 (NOERROR; never hits router).
  #      • Emergency/captive portal or Blocky stopped -> instant fallback to DHCP DNS so
  #        internet connectivity NEVER breaks.
  # 3. Upstreams use literal IPv4 DoH URLs (1.1.1.1, 1.0.0.1, 8.8.8.8, 9.9.9.9) over
  #    TCP :443, eliminating unencrypted port-53 bootstrap timeouts on Egyptian ISPs
  #    and mobile USB tethering.
  services.resolved.enable = false;
  networking.nameservers = [ "127.0.0.1" ];
  # Keep NetworkManager's DHCP DNS as a secondary fallback in /etc/resolv.conf after 127.0.0.1.
  networking.resolvconf.extraConfig = ''
    resolv_conf_local_only=NO
  '';

  # Never tear down active Wi-Fi / Ethernet / USB-tethering during nixos-rebuild switch.
  systemd.services.NetworkManager = {
    restartIfChanged = false;
    reloadIfChanged = true;
  };
  systemd.services.wpa_supplicant.restartIfChanged = false;
  systemd.services.ModemManager.restartIfChanged = false;

  services.blocky = {
    enable = true;

    settings = {
      upstreams = {
        groups.default = [
          "https://1.1.1.1/dns-query"
          "https://1.0.0.1/dns-query"
          "https://8.8.8.8/dns-query"
          "https://8.8.4.4/dns-query"
          "https://9.9.9.9/dns-query"
        ];
        strategy = "parallel_best";
        timeout = "4s";
      };

      ports.dns = "127.0.0.1:53";

      blocking = {
        denylists = {
          porn = [
            "https://big.oisd.nl/"
            "https://raw.githubusercontent.com/StevenBlack/hosts/master/alternates/porn-only/hosts"
          ];
          porn_extra = [
            "https://raw.githubusercontent.com/AdAway/adaway.github.io/master/hosts.txt"
            "https://raw.githubusercontent.com/PolishFiltersTeam/KADhosts/master/KADhosts.txt"
          ];
        };

        clientGroupsBlock.default = [ "porn" "porn_extra" ];

        blockType = "zeroIP";
        blockTTL = "1h";

        # Start serving DNS immediately at boot; fetch/refresh blocklists asynchronously.
        loading = {
          strategy = "fast";
          refreshPeriod = "24h";
          downloads = {
            attempts = 5;
            cooldown = "10s";
            timeout = "60s";
          };
        };
      };

      caching = {
        minTime = "5m";
        maxTime = "30m";
        maxItemsCount = 10000;
        prefetching = true;
        prefetchExpires = "2h";
        prefetchThreshold = 10;
      };

      # Force IPv4 upstream connections (ISP blocks IPv6 in Egypt).
      connectIPVersion = "v4";

      log = {
        level = "warn";
        format = "text";
      };

      # Resolve blocklist hostnames (big.oisd.nl, raw.githubusercontent.com) over
      # HTTPS :443 DoH as well — zero reliance on ISP-throttled port 53.
      bootstrapDns = [
        {
          upstream = "https://1.1.1.1/dns-query";
          ips = [ "1.1.1.1" "1.0.0.1" ];
        }
        {
          upstream = "https://8.8.8.8/dns-query";
          ips = [ "8.8.8.8" "8.8.4.4" ];
        }
      ];
    };
  };

  systemd.services.blocky.serviceConfig = {
    Restart = lib.mkForce "always";
    RestartSec = "1s";
  };
}
