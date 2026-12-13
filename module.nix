{ config, lib, pkgs, ... }:

let
  cfg = config.services.magz;
  magzPkg = pkgs.callPackage ./package.nix { };

  configFile = pkgs.writeText "magz.config.json" (builtins.toJSON {
    Port = cfg.port;
    AutoRefreshInterval = cfg.autoRefreshInterval;
    LibraryPaths = cfg.libraryPaths;
    CacheDB = "${cfg.dataDir}/${cfg.cacheDB}";
    MaxThumbnailSize = cfg.maxThumbnailSize;
    LogLevel = cfg.logLevel;
  });
in {

  options.services.magz = {
    enable = lib.mkEnableOption "Magz Digital Library Server";

    port = lib.mkOption {
      type = lib.types.port;
      default = 8082;
      description = "The port the Magz server will listen on.";
    };

    autoRefreshInterval = lib.mkOption {
      type = lib.types.int;
      default = 30;
      description = "Interval in minutes between automatic library cache updates.";
    };

    libraryPaths = lib.mkOption {
      type = lib.types.listOf lib.types.path;
      default = [];
      example = [ "/var/lib/media/books" "/mnt/nas/magazines" ];
      description = "List of absolute directories to scan for comic/magazine assets.";
    };

    cacheDB = lib.mkOption {
      type = lib.types.str;
      default = "magz_cache.db";
      description = "Filename for the internal SQLite cache storage.";
    };

    maxThumbnailSize = lib.mkOption {
      type = lib.types.int;
      default = 400;
      description = "Maximum bounding resolution side length for cover thumb renders.";
    };

    logLevel = lib.mkOption {
      type = lib.types.enum [ "info" "debug" "error" ];
      default = "info";
      description = "Application output severity metrics verbosity level.";
    };

    dataDir = lib.mkOption {
      type = lib.types.path;
      default = "/var/lib/magz";
      description = "The database caching directory home folder on the state layer.";
    };

    user = lib.mkOption {
      type = lib.types.str;
      default = "magz";
      description = "The user account under which the Magz service runs.";
    };

    group = lib.mkOption {
      type = lib.types.str;
      default = "magz";
      description = "The primary group for the Magz service user.";
    };

    extraGroups = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      example = [ "media" "nas-share" ];
      description = "Additional system groups for the Magz user (useful for reading existing media paths).";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.libraryPaths != [];
        message = "You must specify at least one path directory path in services.magz.libraryPaths";
      }
    ];

    users.users = lib.mkIf (cfg.user == "magz") {
      magz = {
        isSystemUser = true;
        group = cfg.group;
        extraGroups = cfg.extraGroups;
        home = cfg.dataDir;
        createHome = false;
        description = "Magz service user daemon account";
      };
    };

    users.groups = lib.mkIf (cfg.group == "magz") {
      magz = {};
    };

    systemd.tmpfiles.rules = [
      "d '${toString cfg.dataDir}' 0750 ${cfg.user} ${cfg.group} - -"
    ];

    systemd.services.magz = {
      description = "Magz Media Server Daemon Engine";
      after = [ "network.target" ];
      wantedBy = [ "multi-user.target" ];

      preStart = ''
        ln -sf ${configFile} ${toString cfg.dataDir}/magz.config.json
      '';

      serviceConfig = {
        ExecStart = "${magzPkg}/bin/magz";
        
        User = cfg.user;
        Group = cfg.group;
        WorkingDirectory = cfg.dataDir;
        
        StateDirectory = "magz";
        StateDirectoryMode = "0750";

        PrivateTmp = true;
        
        Restart = "always";
        RestartSec = "5s";
      };
    };
  };
}
