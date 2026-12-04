{ ... }:
{
  programs.direnv = {
    enable = true;
    # devenv's `use devenv` in .envrc needs nix-direnv
    nix-direnv.enable = true;
    config.global.load_dotenv = true;
  };
}
