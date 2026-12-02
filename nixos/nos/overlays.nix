{
  self,
  wmCfg,
  ...
}:

let
  rustFlags' =
    _: prev:
    self.lib.mergeEnv {
      RUSTFLAGS = [
        "-C target-cpu=x86-64-v3"
        "-C codegen-units=1"
      ];
    } prev;
in
(final: prev: {
  linuxManualConfig = prev.linuxManualConfig.override rec {
    # TRACK:
    # - https://github.com/NixOS/nixpkgs/issues/142901
    # - https://github.com/NixOS/nixpkgs/issues/49894
    stdenv = prev.ccacheStdenv.override {
      stdenv = final.overrideCC prev.clangStdenv (
        prev.clangStdenv.cc.override {
          inherit (final.llvmPackages) bintools;
        }
      );
    };
    buildPackages = final.buildPackages // {
      inherit stdenv;
    };
  };

  # https://wiki.gentoo.org/wiki/AMDGPU#Firmware_blobs_for_a_known_card_model
  linux-firmware = prev.linux-firmware.overrideAttrs {
    postInstall = ''
      find $out/lib/firmware/{nvidia,ath*k,qcom,mellanox,intel/iwlwifi} -type f -exec truncate -s 0 {} +

      find $out/lib/firmware/amdgpu -type f ! \( \
      -name 'sienna_cichlid_*.bin' \
      -o -name 'beige_goby_dmcub.bin' \
      -o -name 'beige_goby_vcn.bin' \
      \) -exec truncate -s 0 {} +

      # dimgrey_cavefish_dmcub.bin, dimgrey_cavefish_vcn.bin
      # it will still point to `beige_goby`, causing the file to be copied.
    '';
  };

  linuxPackages_xanmod_stable = prev.linuxPackages_xanmod_stable.extend (
    _: prev': {
      kernel = final.linuxManualConfig {
        inherit (prev'.kernel) src version modDirVersion;

        allowImportFromDerivation = true;

        configfile = ./core/xanmod-configuration;
        extraMakeFlags = [
          "LLVM=1"
        ];
      };
    }
  );

  scx = prev.scx // {
    rustscheds = prev.scx.rustscheds.overrideAttrs rustFlags';
  };

  niri = prev.niri.overrideAttrs rustFlags';

  libvirt = prev.libvirt.override {
    enableXen = false;
    enableZfs = false;
  };

  qt6Packages = prev.qt6Packages.overrideScope (
    fs: ps: rec {
      fcitx5-configtool = ps.fcitx5-configtool.override { kcmSupport = wmCfg.isKDE; };

      fcitx5-chinese-addons =
        let
          cmb = final.lib.cmakeBool;

          fca' = ps.fcitx5-chinese-addons.override {
            curl = null;
            opencc = null;
            qtwebengine = null;
          };
        in
        fca'.overrideAttrs (
          _: prev': {
            cmakeFlags = (prev'.cmakeFlags or [ ]) ++ [
              (cmb "ENABLE_BROWSER" false)
              (cmb "ENABLE_CLOUDPINYIN" false)
              (cmb "ENABLE_OPENCC" false)
            ];
          }
        );

      fcitx5-with-addons = ps.fcitx5-with-addons.override {
        inherit fcitx5-configtool;

        libsForQt5.fcitx5-qt = final.emptyDirectory;
      };
    }
  );

  waybar = prev.waybar.override {
    cavaSupport = false;
    enableManpages = false;
    gpsSupport = false;
    upowerSupport = false;

    rfkillSupport = false;
    wwanSupport = false;

    mpdSupport = false;
    mprisSupport = false;
    withMediaPlayer = false;

    jackSupport = false;
    sndioSupport = false;

    niriSupport = wmCfg.isNiri;
    umbrielSupport = false;
    mangoSupport = false;
  };

  mpv-unwrapped = prev.mpv-unwrapped.override {
    x11Support = false;
    sdl2Support = false;
    cacaSupport = false;
    vdpauSupport = false;

    dvbinSupport = false;

    alsaSupport = false;
    pulseSupport = false;
    openalSupport = false;

    javascriptSupport = false;

    vapoursynth = final.vapoursynth.withPlugins [ final.vs-rife-ncnn-vulkan ];
    vapoursynthSupport = true;
  };

  qbittorrent = prev.qbittorrent.override {
    trackerSearch = false;
    webuiSupport = false;
  };

  keepassxc = prev.keepassxc.override {
    withKeePassDocs = false;
    withKeePassNetworking = false;
    withKeePassX11 = false;
  };
})
