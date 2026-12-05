{
  config,
  pkgs,
  ...
}:

{
  home.packages = with pkgs; [
    age
    sops
    ssh-to-age
  ];

  sops = {
    defaultSopsFile = ./secrets.yaml;
    age.keyFile = "${config.home.homeDirectory}/.config/sops/age/keys.txt";

    secrets = {
      "control_token" = { };
      "openrouter_api_key" = { };
      "gemini_api_key" = { };
      "searx_secret_key" = { };
      "wallhaven_api_key" = { };
      "obsidian_api_key" = { };
    };
  };
}
