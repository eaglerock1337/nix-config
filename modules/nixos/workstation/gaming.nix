  # Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ lib, config, pkgs, ... }:

let
  technicLauncher = pkgs.writeShellScriptBin "technic-launcher" ''
    # Tekkit's bundled Java and LWJGL need the Steam runtime plus Xxf86vm.
    exec ${pkgs.steam-run}/bin/steam-run ${pkgs.coreutils}/bin/env \
      LD_LIBRARY_PATH="${lib.makeLibraryPath [ pkgs.xorg.libXxf86vm ]}" \
      PATH="${lib.makeBinPath [ pkgs.jre ]}:$PATH" \
      "$HOME/.technic/technic-launcher" "$@"
  '';
in {
  imports = [ ];

  environment.systemPackages = with pkgs; [
    bsdgames
    dosbox
    fuse-emulator
    gamemode
    gamescope       # Nested compositor: decouples render res from display mode
    intel-gpu-tools # intel_gpu_top — GPU-side profiling on the iGPU
    mangohud
    protonplus
    protontricks
    protonup-ng     # GUI for installing/updating Proton versions (including GE)
    steam-run
    technicLauncher
    (pkgs.makeDesktopItem {
      name = "technic-launcher";
      desktopName = "Technic Launcher";
      exec = "${technicLauncher}/bin/technic-launcher";
      icon = "applications-games";
      categories = [ "Game" ];
      keywords = [ "Minecraft" "Tekkit" ];
    })
    vulkan-tools
  ];

  nixpkgs.config.allowUnfreePredicate = pkg:
    builtins.elem (lib.getName pkg) [
      "steam"
      "steam-original"
      "steam-unwrapped"
      "steam-run"
    ];

  programs.gamemode.enable = true;

  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
    dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
    localNetworkGameTransfers.openFirewall = true; # Open ports in the firewall for Steam Local Network Game Transfers
  };
}
