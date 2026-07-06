{ config, lib, spacemacs, dotfiles, ... }:
{
  options.kits.spacemacs.enable = lib.mkEnableOption "the spacemacs kit";

  config = lib.mkIf config.kits.spacemacs.enable {
    # Spacemacs expects:
    #   ~/.emacs.d      -> the Spacemacs framework (repo)
    #   ~/.spacemacs.d  -> your personal config (your repo)
    #
    # NOTE: top-level spacemacs/ in this repo has had nothing git-tracked
    # under it since a 2023 migration to stow/spacemacs (now
    # kits/spacemacs/stow) -- `git ls-files spacemacs/` is empty. This
    # reference is preserved unchanged from the pre-Kit home.nix rather
    # than redirected, since there's currently nothing real for it to
    # point at; ~/.spacemacs itself is delivered via this Kit's stow/.
    home.file.".emacs.d".source = spacemacs;
    home.file.".spacemacs.d".source = "${dotfiles}/spacemacs";
  };
}
