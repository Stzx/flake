{
  sys =
    {
      pkgs,
      ...
    }:
    {
      environment.systemPackages = with pkgs; [
        witr
        lsof
        file

        tree
        _7zz

        # bandwhich
        netwatch
        # rustnet

        dnsutils
        radvd
      ];

      programs.htop = {
        enable = true;
        settings = {
          shadow_other_users = true;
          show_program_path = true;
          show_merged_command = true;
          detailed_cpu_time = true;

          highlight_base_name = true;
          highlight_changes = true;
          highlight_deleted_exe = true;
          highlight_threads = true;
          highlight_megabytes = false;

          tree_view = true;
          tree_view_always_by_pid = true;
        };
      };

      services.boinc.extraEnvPackages = [ pkgs.gmp ];
    };

  home =
    {
      pkgs,
      lib,
      config,
      ...
    }:

    let
      cfg = config.programs;
    in
    {
      config = lib.mkMerge [
        {
          xdg.enable = true;

          programs = {
            home-manager.enable = true;

            zsh.enable = true;

            git.enable = true;

            neovim.enable = true;
          };

          programs.delta = {
            enable = true;
            enableGitIntegration = config.programs.git.enable;
            options = {
              line-numbers = true;
              side-by-side = true;
            };
          };
        }

        (lib.mkIf cfg.direnv.enable {
          programs.direnv = {
            nix-direnv.enable = true;
            config.global.warn_timeout = "30s";
          };

          programs.git.settings = {
            feature.manyFiles = true;

            core = {
              commitGraph = true;
              preloadIndex = true;
              untrackedCache = true;
            };
            # init.defaultBranch = "main";

            pull.rebase = true;

            fetch = {
              prune = true;
              pruneTags = true;
            };

            rebase.autoSquash = true;

            push.autoSetupRemote = true;

            protocol.file.allow = "always";

            # extensions.partialClone = "origin";
            # remote.origin.partialclonefilter = "blob:none";
          };

          home.file.".cargo/config.toml".text = ''
            [source.crates-io]
            replace-with = 'ustc'

            [source.ustc]
            registry = "sparse+https://mirrors.ustc.edu.cn/crates.io-index/"

            [registries.ustc]
            index = "sparse+https://mirrors.ustc.edu.cn/crates.io-index/"

            [build]
            rustc-wrapper = "${pkgs.sccache}/bin/sccache"
          '';
        })
      ];
    };
}
