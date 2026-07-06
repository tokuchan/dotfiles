{
  description = "run.sh dev environment";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs = { self, nixpkgs }:
    let
      # Change x86_64-linux to aarch64-linux for ARM hosts.
      system = "x86_64-linux";
      pkgs   = nixpkgs.legacyPackages.${system};
    in
    {
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          bash
          coreutils
          git
                  stow
        # run:packages — managed by 'run --add / --remove'; do not delete this line
        ];
      };
    };
}
