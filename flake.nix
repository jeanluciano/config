{
  description = "NixOS and nix-darwin workstation configurations";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    # Keep Neovim on 0.13 without upgrading the rest of the workstation.
    neovim-pkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hjem = {
      url = "github:feel-co/hjem";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    wrappers = {
      url = "github:nix-community/nix-wrapper-modules";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Keep llm-agents' own pinned nixpkgs so prebuilt binaries (omp, antigravity-cli,
    # antigravity-hub) hit https://cache.numtide.com instead of building from source.
    llm-agents.url = "github:numtide/llm-agents.nix";

    # Keep rustowl-flake's own pinned inputs so prebuilt binaries hit
    # https://nix-community.cachix.org instead of compiling nightly rustc + rustowl.
    rustowl-flake.url = "github:nix-community/rustowl-flake";

    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    luciole = {
      url = "github:noctalia-dev/luciole";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sidra = {
      url = "github:wimpysworld/sidra";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      nix-darwin,
      ...
    }@inputs:
    let
      systems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;

      user = {
        name = "jean";
        fullName = "jeanluciano";
        email = "26051589+jeanluciano@users.noreply.github.com";
      };

      themeFor = pkgs: import ./hosts/shared/theme.nix { inherit pkgs; };

      specialArgsFor =
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            config.allowUnfree = true;
          };
        in
        {
          inherit inputs user;
          theme = themeFor pkgs;
        };
    in
    {
      nixosConfigurations = {
        desktop = nixpkgs.lib.nixosSystem {
          specialArgs = specialArgsFor "x86_64-linux";
          modules = [ ./hosts/desktop.nix ];
        };
        thinkpad = nixpkgs.lib.nixosSystem {
          specialArgs = specialArgsFor "x86_64-linux";
          modules = [ ./hosts/thinkpad.nix ];
        };
      };

      darwinConfigurations.macbook = nix-darwin.lib.darwinSystem {
        specialArgs = specialArgsFor "aarch64-darwin";
        modules = [ ./hosts/macbook.nix ];
      };

      packages = forAllSystems (
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            config.allowUnfree = true;
          };
          theme = themeFor pkgs;
        in
        {
          neovim = import ./modules/neovim.nix { inherit inputs pkgs theme; };
        }
      );
    };
}
