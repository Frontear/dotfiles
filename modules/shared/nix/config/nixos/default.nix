{
  inputs,
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.nix;

  # thanks lychee :3
  # https://github.com/itslychee/config/blob/69290575cc0829d40b516654e19d6b789edf32d0/modules/nix/settings.nix
  inputFarm = pkgs.linkFarm "input-farm" (lib.mapAttrsToList (name: path: {
    inherit name path;
  }) inputs);
in {
  config = lib.mkIf cfg.enable (lib.mkMerge [
    {
      # Overlay nixpkgs to use Lix as our default Nix derivation.
      #
      # This is a better way to propagate the Nix package change, as many
      # derivations internally use `pkgs.nix` in some form. Rather than
      # tracking state across the modules, we can overlay it here.
      nixpkgs.overlays = [(final: _: {
        nix = final.lixPackageSets.git.lix;
      })];
    }
    {
      # Use github:viperML/nh as our "nix wrapper" program.
      programs.nh.enable = true;

      # Set the system Nix package to our custom wrapper, which provides
      # instant access to all `pkgs` and `lib` attributes.
      nix.package = pkgs.callPackage ./package {};
    }
    {
      # Throttle the nix-daemon so it doesn't consume
      # all of our systems' available memory. This
      # functionality leverages cgroupsv2.
      #
      # The logic here is that relying on swap more
      # will reduce the likelihood of an OOM condition
      # and overall reduce extreme freezing on our system.
      nix.settings = {
        experimental-features = lib.singleton "cgroups";
        use-cgroups = true;
      };

      systemd.services.nix-daemon.serviceConfig = {
        MemoryHigh = "75%";
        MemorySwapMax = "75%";
      };

      # TODO: determine the usefulness of these
      # from: https://github.com/nix-community/servos/blob/c98d0acb7c447a85f9f3d751321e9012ea21e8e1/nixos/common/nix.nix
      nix.daemonCPUSchedPolicy = "batch";
      nix.daemonIOSchedClass = "idle";
      nix.daemonIOSchedPriority = 7;
    }
    {
      # Configure nixpkgs with some sane defaults that will
      # propagate throughout the configuration.
      # see: https://nixos.org/manual/nixpkgs/unstable/#chap-packageconfig
      nixpkgs.config = {
        allowUnfree = true;
        checkMeta = true;
        warnUndeclaredOptions = true;
      };
    }
    {
      # Disable the legacy channels and set nix path to fix
      # breakages from doing so.
      nix.channel.enable = lib.mkForce false;

      nix.settings.nix-path = lib.mkForce [ "${inputFarm}" ];
    }
    {
      # Fully replace the flake registry with relevant inputs.
      nix.settings.flake-registry = lib.mkForce "";
      nix.registry = lib.mapAttrs' (name: val: {
        inherit name;
        value.flake = val;
      }) inputs;
    }
    {
      # Configure the nix daemon with some opinionated defaults.
      # see: https://nix.dev/manual/nix/development/command-ref/conf-file.html
      nix.settings = lib.mkMerge [
        {
          allow-import-from-derivation = false;
          auto-optimise-store = true;

          # NOTE: this is the default on Lix 2.93.3 and Nix 2.30.2
          build-dir = "/nix/var/nix/builds";

          builders-use-substitutes = true;

          connect-timeout = 5;
          cores = 2; # cores *per* derivation (that support parallel builds)

          debugger-on-trace = true;
          # debugger-on-warn = true;
          download-attempts = 5;
          # download-speed = 5 * 1000; # TODO: determine a better value

          # It's useful to know when a substitute is failing!
          # Can use `--fallback` on the CLI when needed.
          fallback = false;

          # Improve the chances of the store surviving a random crash.
          fsync-metadata = true;
          # fsync-store-paths = true; TODO: not on Lix

          # http-connections = 10; # TODO: determine a better value

          # Keeping these is very useful for development.
          keep-build-log = true;
          keep-derivations = true;
          keep-failed = true;
          keep-outputs = true;

          log-lines = 100;

          max-jobs = "auto"; # no. of derivations in parallel (auto = all cores)
          min-free = 10 * 1024 * 1024 * 1024;

          preallocate-contents = false; # Unnecessary on modern I/O
          # post-build-hook = "";
          print-missing = false; # I don't really need to see this.

          # Never allow a non-sandboxed build
          sandbox-fallback = false;

          show-trace = true;
          # stalled-download-timeout = 30; # TODO: determine a better value
          # This option would force a `sync()` syscall after registering paths
          # to the SQLite DB. It ended up adding a ridiculous amount of time
          # to normal evaluation because each new `.drv` file needed to be
          # synced to the disk. Setting it to false literally shaved eval time
          # from 2min to 15s.
          #
          # Unfortunately, this setting did have a real purpose. If the power
          # in between a SQLite DB update and the path fails to write to the
          # disk, the DB would be in a broken state and IIRC, cannot be fixed
          # without a full reinstall. To be fair, in the majority of situations
          # this would never be a real issue, but I had originally enabled it
          # on the possibility that it'll be a problem.
          #
          # Upstream Nix has an option called `fsync-store-paths`. This one was
          # supposed to be a cheaper alternative to `sync-before-registering`.
          # Unfortunately, it's not on Lix. No idea if there's any plans for it
          # either.
          #
          # Weighing between the risks, I much prefer faster evaluation.
          sync-before-registering = false;

          trace-verbose = true;
          trusted-users = [
            "root"
            "@wheel"
          ];

          use-xdg-base-directories = true;

          # This is such a silly warning.
          warn-dirty = false;
          # warn-short-path-literals = true; # TODO: not on Lix
        }
        {
          # Disallow flake configs by default, and enable automatic
          # UID allocation as required by the nix builder.
          accept-flake-config = false;
          auto-allocate-uids = true;

          # Enable relevant experimental features that are used
          # by this configuration.
          experimental-features = [
            # Relevant for building.
            "auto-allocate-uids"

            # Critical flags for flakes.
            "flakes"
            "nix-command"

            # Some interesting features.
            # "fetch-closures"
            #"no-url-literals" # gone from Lix 2.94
            "pipe-operator"
          ];
        }
      ];
    }
  ]);
}