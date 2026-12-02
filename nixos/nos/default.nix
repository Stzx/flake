{
  self,
  pkgs,
  lib,
  config,
  ...
}:

let
  inherit (lib) optional;

  wmCfg = config.wm;
in
{
  imports = [
    ./core

    ./fs.nix
    ./audio.nix
    ./network.nix

    ./misc.nix

    self.inputs.nix-index-database.nixosModules.default
  ];

  nix.settings.substituters = [
    "https://mirrors.ustc.edu.cn/nix-channels/store?priority=20"
    "https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store"
  ];

  nixpkgs.overlays = [
    (import ./overlays.nix { inherit self lib wmCfg; })
  ];

  environment.systemPackages = with pkgs; [
    vmtouch
    nmap

    bpftools
    bpftrace
  ];

  environment.shellAliases = rec {
    cls = "clear";
    nm-geo = "sudo nmap -n -sn -Pn --traceroute --script traceroute-geolocation";
    nm-kml = "${nm-geo} --script-args traceroute-geolocation.kmlfile=/tmp/geo.kml";
  };

  features = {
    cpu.vendor = "AMD";
    gpu.vendor = "AMD";
    amd = {
      rocm = true;
      antiLag = true;
      shaderCacheMaxSize = "12G";
    };

    THP = true;

    ccache.enable = true;

    wm.enable = "niri";
  };

  users.extraUsers."stzx" = {
    uid = 1000;
    isNormalUser = true; # group = users
    description = "Silece Tai";
    extraGroups = [
      "wheel"
      "input" # waybar, keyboard-state
      "video"
      "audio"
      "dialout" # tty
    ]
    ++ optional config.features.amd.rocm "render"
    ++ optional config.programs.wireshark.enable "wireshark"
    ++ optional config.services.boinc.enable "boinc"
    ++ optional config.virtualisation.docker.enable "docker"
    ++ optional config.virtualisation.libvirtd.enable "libvirtd";
  };

  programs.nix-ld.enable = true;

  programs.gnupg.agent.enable = true;
}
