{ lib, inputs, ... }: {
  # Shown in the boot menu and the generation list
  system.nixos.tags = [ "v${lib.fileContents ../../VERSION}" ];

  # Shown by nixos-version --json
  system.configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;
}
