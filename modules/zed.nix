{ inputs, pkgs }:
inputs.wrappers.lib.wrapPackage {
  inherit pkgs;
  package = pkgs.zed-editor;
  # Zed expects credentials even for the unauthenticated llama-swap endpoints.
  env = {
    LOCAL_LLAMA_API_KEY = "local";
    DESKTOP_LLAMA_API_KEY = "local";
    TUNNEL_LLAMA_API_KEY = "local";
  };
  runtimePkgs = with pkgs; [
    nixd
    nixfmt
    # rust-analyzer shells out to cargo/rustc to load workspaces outside devenv.
    rust-analyzer
    cargo
    rustc
    clippy
    rustfmt
  ];
}
