# .gitignore for the whole repository.
{render, ...}: {
  perSystem.files.file.".gitignore".text = render.lines {
    source = "nix/files/gitignore.nix";
    lines = [
      # Dependencies and build output
      "node_modules/"
      ".direnv/"
      ".turbo/"
      "dist/"
      "result"
      "result-*"
      "work/"
      "*.tsbuildinfo"
      ".wrangler"
      "gen"
      "target"
      "contracts/out/"
      "contracts/cache/"
      "contracts/broadcast/"
      ".alchemy"
      "apps/fumadocs/.source"
      "**/routeTree.gen.ts"
      ".beads"
      ".vitest/"

      # Plaintext secrets and private keys never enter the repository
      # (ADR 0003); .envrc and .env.example carry no secrets.
      ".env"
      ".env.*"
      "!.envrc"
      "!.env.example"
      "*.agekey"

      # Linked by the nix devshell from the darkmatter-skills input
      ".agents/"
    ];
  };
}
