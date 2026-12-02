# Repository files rendered from Nix (ADR 0013).
#
# Each module imported here declares the files it owns with
# `files.file."<path>".text`. `x files` (nix run .#write-files) writes them,
# and `nix flake check` fails when a committed copy drifts from its source.
#
# A source lives with the concern that owns it: operational sources stay under
# ops/ (ADR 0001), repository plumbing lives here. The rendered file lands
# wherever its tool looks for it.
{
  inputs,
  lib,
  render,
  ...
}: {
  imports = [
    "${inputs.files}/flake-module.nix"
    ./ci-workflow.nix
    ./dependency-cruiser.nix
    ./gitignore.nix
    ./record-push-workflow.nix
    ./tsconfig.nix
    ../../ops/policies/dependencies/renovate.nix
    ../../ops/secrets/sops.nix
  ];

  _module.args.render = import ./render.nix {inherit lib;};

  perSystem = {config, ...}: {
    files.writer.app = true;

    # Marks every rendered file as generated. GitHub collapses them in diffs,
    # and vite.config.ts reads this list so oxfmt leaves their layout alone.
    files.file.".gitattributes".text = render.lines {
      source = "nix/files/default.nix";
      lines = map (path: "/${path} linguist-generated=true") (lib.attrNames config.files.file);
    };
  };
}
