# Renovate repository config, rendered to .github/renovate.json: one of the
# paths Renovate reads (it never looked under ops/policies/).
#
# darkmatter/template is exported from the template/ folder of
# darkmatter/internal, whose root catalog chooses dependency versions, so
# Renovate stays off here. A repository copied from this one sets
# `exported = false` to turn on `policy`.
{
  lib,
  render,
  ...
}: let
  exported = true;
in {
  perSystem = {config, ...}: let
    disabled = {
      description = [
        "darkmatter/template is exported from the template/ folder of darkmatter/internal, whose root catalog chooses its dependency versions, so Renovate stays off here."
        "A repository copied from this one sets `exported = false` in ops/policies/dependencies/renovate.nix and runs `x files`."
      ];
      enabled = false;
    };

    # Renovate must not edit rendered files: `nix flake check` would reject
    # the drift. It updates their Nix sources instead.
    policy = {
      extends = ["config:recommended"];
      packageRules = [
        {
          matchManagers = ["dockerfile" "docker-compose"];
          pinDigests = true;
        }
        {
          description = "Rendered from Nix: Renovate updates the Nix source instead.";
          matchFileNames = lib.attrNames config.files.file;
          enabled = false;
        }
      ];
      customManagers = [
        {
          customType = "regex";
          description = "GitHub Actions referenced from Nix sources, such as nix/files/ci-workflow.nix.";
          managerFilePatterns = [''/^nix/files/.+\.nix$/''];
          matchStrings = [''uses = "(?<depName>[^"@]+)@(?<currentValue>[^"]+)";''];
          datasourceTemplate = "github-tags";
        }
      ];
    };
  in {
    files.file.".github/renovate.json".text = render.json (
      {"$schema" = "https://docs.renovatebot.com/renovate-schema.json";}
      // (
        if exported
        then disabled
        else policy
      )
    );
  };
}
