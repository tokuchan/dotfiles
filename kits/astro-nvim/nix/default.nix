{ config, lib, pkgs, dotfiles, astroNvimTemplate, ... }:
{
  options.kits.astro-nvim.enable = lib.mkEnableOption "the astro-nvim kit";

  config = lib.mkIf config.kits.astro-nvim.enable {
    # Declare AstroNvim (template) as your Neovim config.
    # fetchGit produces a clean tree (no .git), so no need to rm -rf .git.
    #
    # NOTE: top-level nvim/ in this repo has nothing git-tracked under it
    # (`git ls-files nvim/` is empty; it just has a stray untracked
    # nvim/.config/coc directory). This reference is preserved unchanged
    # from the pre-Kit home.nix rather than redirected, since there's
    # currently nothing real for it to point at.
    xdg.configFile."nvim" = {
      source = pkgs.runCommand "astro-nvim-config" {
        buildInputs = [ pkgs.coreutils pkgs.libarchive ];
      } ''
        mkdir -p $out
        if [ -d ${astroNvimTemplate} ]; then
          cp -r ${astroNvimTemplate}/. $out/
        else
          bsdtar --strip-components=1 -xf ${astroNvimTemplate} -C $out
        fi
        if [ -d ${dotfiles}/nvim ]; then
          cp -r ${dotfiles}/nvim/. $out/
        fi
      '';
      recursive = true;
      force     = true;  # replace any prior directory/symlink
    };
  };
}
