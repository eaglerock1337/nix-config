# Arduino development: IDE 2.x + CLI, and serial-port access for uploads.
# Imported by the workstation tier (modules/nixos/workstation.nix).

{ pkgs, ... }:

{
  # arduino-ide bundles its own arduino-cli but doesn't expose it on PATH, so
  # the CLI is installed separately for scripting/headless builds.
  environment.systemPackages = with pkgs; [
    arduino-cli
    arduino-ide
  ];

  # Boards enumerate as /dev/ttyACM* / /dev/ttyUSB* (group dialout). Lives here
  # rather than home-manager because group membership is a NixOS user setting.
  # Lists merge, so this appends to each host's operator groups.
  system.operator.extraGroups = [ "dialout" ];
}
