# Renovate repository config, rendered to .github/renovate.json: one of the
# paths Renovate reads (it never looked under ops/policies/).
#
# Renovate must not edit rendered files: `nix flake check` would reject the
# drift. It updates their Nix sources instead.
{
  lib,
  render,
  ...
}: {
  perSystem = {config, ...}: {
    files.file.".github/renovate.json".text = render.json {
      "$schema" = "https://docs.renovatebot.com/renovate-schema.json";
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
  };
}
