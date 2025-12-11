{
    inputs = {
        # Get nixpkgs-unstable (see https://status.nixos.org)
        nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

        # Flake-Utils
        flake-utils.url = "github:numtide/flake-utils";

        # Rust Overlay
        rust-overlay = {
            url = "github:oxalica/rust-overlay";
            inputs = { nixpkgs.follows = "nixpkgs-unstable"; };
        };
    };

    outputs = { self, flake-utils, nixpkgs-unstable, rust-overlay }:
        flake-utils.lib.eachDefaultSystem (system:
            let
                ### Core ###########################################################################

                # Define pkgs as nixpkgs with some additional overlays
                pkgs = import nixpkgs-unstable {
                    inherit system;

                    # Define overlays
                    overlays = [ (import rust-overlay) ];
                };

                # Load Rust toolchain from file
                rust-s = pkgs.pkgsBuildHost.rust-bin
                    .fromRustupToolchainFile ./rust-toolchain.toml;
                    # .selectLatestNightlyWith (toolchain: toolchain.default);

                # Load Rust nightly toolchain
                rust-n = pkgs.rust-bin
                    # .fromRustupToolchainFile ./rust-toolchain.toml;
                    .selectLatestNightlyWith (toolchain: toolchain.default);

                # Wrapper script to make cargo nightly accessible via `cargo-n`.
                cargo-n = pkgs.writeShellScriptBin "cargo-n" ''
                    PATH=${rust-n}/bin:$PATH
                    exec cargo "$@"
                '';

                ### Dependencies ###################################################################

                devPackages = with pkgs; [
                    # Rust stable and cargo via wrapper
                    rust-s
                    cargo-n

                    # Additional "cargo" commands
                    cargo-expand       # macro expansion/inspection
                    cargo-audit        # dependency vulnerability check
                    cargo-deny         # dependency licence check
                    cargo-udeps        # dependency inspection
                    cargo-machete      # -- " --

                    # Auto-reload
                    bacon

                    # Pre-Commit (Framework for managing pre-commit hooks)
                    pre-commit

                    # Just (make alternative)
                    just

                    # Nix
                    nil
                ];

                ####################################################################################

            in with pkgs;
            rec {
                ### Dev Shell ######################################################################
                devShells.default = mkShell rec {
                    # Development packages
                    packages = devPackages;

                    # Build dependencies
                    nativeBuildInputs = [];

                    # Runtime dependencies
                    buildInputs = [];

                    # Configure pre-commit on shell-instantiation
                    # shellHook = ''
                    #     pre-commit install -f --hook-type pre-commit
                    #     pre-commit install -f --hook-type commit-msg
                    # '';

                    # Environment Variables
                    # RUST_BACKTRACE = "full";
                    LD_LIBRARY_PATH = "${lib.makeLibraryPath buildInputs}";
                };

                ####################################################################################
            }
        );
}
