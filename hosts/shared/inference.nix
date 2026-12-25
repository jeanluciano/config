{
  config,
  lib,
  pkgs,
  user,
  ...
}:
let
  cfg = config.localInference;

  basaltCuda = with pkgs.cudaPackages_13_0; [
    cuda_cudart
    libcublas
  ];
  basaltPython = pkgs.python313.withPackages (
    ps: with ps; [
      numpy
      jinja2
      markupsafe
      regex
      pyyaml
      tqdm
      pillow
      pypdf
      psutil
    ]
  );

  # The sm_120 release locates its Python server and data relative to bin/basalt.
  basalt = pkgs.stdenv.mkDerivation (finalAttrs: {
    pname = "basalt";
    version = "0.11.0";
    src = pkgs.fetchurl {
      url = "https://github.com/jesdga95/basalt/releases/download/v${finalAttrs.version}/basalt-v${finalAttrs.version}-linux-x64.tar.gz";
      sha256 = "393250d0c20e77e64867fb1edc11b9703d5d31d4ea129343b500070515854fdc";
    };
    nativeBuildInputs = [
      pkgs.autoPatchelfHook
      pkgs.autoAddDriverRunpath
      pkgs.makeWrapper
    ];
    buildInputs = [ pkgs.stdenv.cc.cc.lib ] ++ basaltCuda;
    autoPatchelfIgnoreMissingDeps = [ "libcuda.so.1" ];
    dontBuild = true;
    dontStrip = true;
    installPhase = ''
      runHook preInstall
      root="$out/libexec/basalt"
      mkdir -p "$root/.venv/bin"
      cp -r . "$root/"
      ln -s ${basaltPython}/bin/python3 "$root/.venv/bin/python"
      makeWrapper "$root/bin/basalt" "$out/bin/basalt" \
        --prefix LD_LIBRARY_PATH : "/run/opengl-driver/lib:${lib.makeLibraryPath basaltCuda}" \
        --set PYTHONNOUSERSITE 1 \
        --set PYTHONDONTWRITEBYTECODE 1 \
        --unset PYTHONPATH
      runHook postInstall
    '';
    meta = {
      description = "Basalt inference engine for Blackwell GPUs";
      homepage = "https://github.com/jesdga95/basalt";
      platforms = [ "x86_64-linux" ];
    };
  });

  # Ordered by preference: the first model also answers to local-default.
  nemo = {
    id = "NemoChonk-Nano-95B-A7B-Preview-MXFP4";
    file = "Mistral-5-Nano-Preview-MXFP4.basalt";
    bytes = 59214119810;
    context = 262144;
  };
  profiles = {
    desktop-32gb-64gb = [
      {
        id = "Muse-Glimmer-1.5-30B-NVFP4";
        file = "Muse-Glimmer-1.5-30B-NVFP4.basalt";
        bytes = 19307681408;
        context = 786432;
      }
      nemo
      (
        nemo
        // {
          id = "${nemo.id}-512K";
          context = 524288;
        }
      )
    ];
    thinkpad-8gb-96gb = [
      {
        id = "Qwen4-35B-A3B-NVFP4";
        file = "Qwen4-35B-A3B-NVFP4.basalt";
        bytes = 34384266513;
        context = 262144;
        args = [
          "--drafter"
          "mtp"
          "--ple-io"
          "ram"
          "--kv-resident"
          "32768"
        ];
      }
    ];
  };
  desktop = cfg.profile == "desktop-32gb-64gb";
  models = profiles.${cfg.profile};
  zedProvider =
    api_url: inventory:
    let
      default = builtins.head inventory;
    in
    {
      inherit api_url;
      available_models = [
        {
          name = "local-default";
          display_name = "Local Default -> ${default.id}";
          max_tokens = default.context;
        }
      ]
      ++ map (m: {
        name = m.id;
        max_tokens = m.context;
      }) inventory;
    };
  modelsDir =
    if lib.hasPrefix "~/" cfg.modelsDir then
      "${config.users.users.${user.name}.home}/${lib.removePrefix "~/" cfg.modelsDir}"
    else
      cfg.modelsDir;
  modelEntry =
    model:
    {
      cmd = lib.escapeShellArgs (
        [
          "${basalt}/bin/basalt"
          "serve"
          "--model"
          "${modelsDir}/${model.file}"
          "--alias"
          model.id
          "--host"
          "127.0.0.1"
          "--port"
          "\${PORT}"
          "--health-loading"
          "503"
          "--gpu"
          "0"
          "--kv"
          "int8"
          "--max-context"
          (toString model.context)
        ]
        ++ (model.args or [ ])
        ++ lib.optionals desktop [
          "--allowed-host"
          "desktop"
        ]
      );
      useModelName = model.id;
      capabilities = {
        inherit (model) context;
        tools = true;
        "in" = [ "text" ];
        out = [ "text" ];
      };
    }
    // lib.optionalAttrs (model.id == (builtins.head models).id) {
      aliases = [ "local-default" ];
    };
  swapConfig = (pkgs.formats.yaml { }).generate "llama-swap.yaml" {
    healthCheckTimeout = 300;
    logLevel = "info";
    globalTTL = cfg.idleUnloadSeconds;
    # Probing status from the lock screen must never start a stopped model.
    upstream.ignorePaths = [
      ''.*\.(js|json|css|png|gif|jpg|jpeg|ico|txt)$''
      "^/v1/status$"
    ];
    models = lib.listToAttrs (map (m: lib.nameValuePair m.id (modelEntry m)) models);
  };

  packs = lib.unique (map (m: { inherit (m) file bytes; }) models);
  prepareConfig = pkgs.writeShellApplication {
    name = "prepare-llama-swap";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.diffutils
    ];
    text = ''
      invalid=0
      check_pack() {
        if [[ ! -f "$1" || $(stat -Lc %s -- "$1") != "$2" ]]; then
          echo "$1: expected a regular file of $2 bytes" >&2
          invalid=1
        fi
      }
      ${lib.concatMapStringsSep "\n" (
        pack: "check_pack ${lib.escapeShellArg "${modelsDir}/${pack.file}"} ${toString pack.bytes}"
      ) packs}
      if (( invalid )); then exit 78; fi

      # The watcher compares size and mtime. Store symlinks all have the same mtime.
      dir="$HOME/.cache/llama-swap"
      if cmp -s ${swapConfig} "$dir/config.yaml"; then exit 0; fi
      mkdir -p "$dir"
      tmp=$(mktemp "$dir/.config.yaml.XXXXXX")
      trap 'rm -f -- "$tmp"' EXIT
      cat ${swapConfig} > "$tmp"
      mv -T "$tmp" "$dir/config.yaml"
    '';
  };

  cliConfig = builtins.toJSON {
    inherit (cfg) host port profile;
    inherit modelsDir;
    models = map (m: m.id) models;
    prepare = lib.getExe prepareConfig;
  };
  llmCli = pkgs.writeShellApplication {
    name = "llm";
    runtimeInputs = [
      pkgs.systemd
      pkgs.openssh
    ];
    text = ''exec ${pkgs.python3}/bin/python3 ${./llm.py} ${lib.escapeShellArg cliConfig} "$@"'';
  };
in
{
  options.localInference = {
    enable = lib.mkEnableOption "local Basalt + llama-swap inference";

    profile = lib.mkOption {
      type = lib.types.enum (builtins.attrNames profiles);
      default = "thinkpad-8gb-96gb";
      description = "Basalt model inventory, context limits and hardware settings.";
    };

    host = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = "Bind address for llama-swap (127.0.0.1 on laptop, 0.0.0.0 on LAN desktop).";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 8080;
      description = "TCP port for llama-swap OpenAI-compatible API and /ui dashboard.";
    };

    openFirewall = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether to open the llama-swap TCP port in the NixOS firewall.";
    };

    idleUnloadSeconds = lib.mkOption {
      type = lib.types.int;
      default = 600;
      description = "Idle timeout in seconds before llama-swap kills the loaded backend process.";
    };

    modelsDir = lib.mkOption {
      type = lib.types.strMatching "(/|~/).*";
      default = "~/models";
      description = "Absolute or ~/ path containing the profile's required .basalt packs.";
    };
  };

  config = lib.mkIf cfg.enable {
    hjem.users.${user.name} = {
      # Zed reads provider defaults separately from the editable settings.json.
      xdg.config.files."zed/global_settings.json".text = builtins.toJSON {
        language_models.openai_compatible = {
          local_llama = zedProvider "http://127.0.0.1:${toString cfg.port}/v1" models;
          desktop_llama = zedProvider "http://desktop:${toString cfg.port}/v1" profiles.desktop-32gb-64gb;
          tunnel_llama = zedProvider "http://127.0.0.1:8081/v1" (
            if desktop then profiles.thinkpad-8gb-96gb else profiles.desktop-32gb-64gb
          );
        };
      };

      systemd.services.llama-swap = {
        description = "On-demand Basalt inference via llama-swap";
        after = [ "network-online.target" ];
        wantedBy = [ "default.target" ];
        serviceConfig = {
          Type = "simple";
          ExecStart = pkgs.writeShellScript "start-llama-swap" ''
            set -e
            ${lib.getExe prepareConfig}
            exec ${pkgs.llama-swap}/bin/llama-swap \
              --listen ${lib.escapeShellArg "${cfg.host}:${toString cfg.port}"} \
              --config "$HOME/.cache/llama-swap/config.yaml" --watch-config
          '';
          Restart = "on-failure";
          RestartPreventExitStatus = [ 78 ];
          RestartSec = 5;
        };
      };
    };

    # Binary cache for the CUDA runtime libraries.
    nix.settings = {
      extra-substituters = [ "https://cache.nixos-cuda.org" ];
      extra-trusted-public-keys = [
        "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
      ];
    };

    networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [ cfg.port ];

    environment.systemPackages = [
      basalt
      pkgs.llama-swap
      pkgs.python3Packages.huggingface-hub
      llmCli
    ];

    # Unload resident VRAM before system suspend to prevent NVIDIA suspend/resume hangs
    systemd.services.llama-swap-pre-sleep = {
      description = "Unload local LLM models before system suspend";
      before = [ "sleep.target" ];
      wantedBy = [ "sleep.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.curl}/bin/curl -fsS --max-time 5 -X POST http://127.0.0.1:${toString cfg.port}/api/models/unload";
        SuccessExitStatus = [
          0
          7
          22
        ];
      };
    };
  };
}
