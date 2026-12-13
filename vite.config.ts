import {
  antipattern,
  effectNative,
  recommended,
  style,
} from "@effect/tsgo/oxlint-presets";
import { organizationConfig } from "@repo/tooling/organization";
import { readFileSync } from "node:fs";
import type { OxlintConfig } from "vite-plus/lint";
import { configDefaults, defineConfig } from "vite-plus";

// Files rendered from Nix (nix/files/, ADR 0013) are listed in .gitattributes
// as linguist-generated. Their renderer owns the layout and `nix flake check`
// rejects drift, so oxfmt leaves them alone. Template slices ship without
// .gitattributes and format everything.
function generatedFiles(): string[] {
  let attributes: string;
  try {
    attributes = readFileSync(
      new URL(".gitattributes", import.meta.url),
      "utf8",
    );
  } catch {
    return [];
  }
  return attributes
    .split("\n")
    .filter(
      (line) => line.startsWith("/") && line.includes("linguist-generated"),
    )
    .map((line) => line.slice(1, line.indexOf(" ")));
}

type ImportExtensionsRule = NonNullable<
  OxlintConfig["rules"]
>["import/extensions"];

// Oxlint 1.78 ignores ignorePackages in per-extension mode. Match public
// package specifiers explicitly, preserving checks for relative and private
// aliases.
// SAFETY: the native parser accepts flat options; its generated type models
// pattern.
const explicitTypeScriptImports = [
  "warn",
  {
    ts: "always",
    tsx: "always",
    mts: "always",
    cts: "always",
    pathGroupOverrides: [
      { pattern: "@?*/**", action: "ignore" },
      { pattern: "[!./@#~]*{,/**}", action: "ignore" },
      // Single-segment `#` specifiers (`#theme.ts`) are package-`imports`
      // aliases, not bare packages: oxlint's `import/extensions` misclassifies
      // them as external packages (multi-segment `#foo/bar.ts` classifies
      // correctly) and warns even with the extension present.
      { pattern: "#*", action: "ignore" },
    ],
    checkTypeImports: true,
  },
] as ImportExtensionsRule;

const organizationRoots: readonly string[] = ["apps/*/src", "packages/*/src"];

export default defineConfig({
  test: {
    // Vitest v4 compatibility: preserve mock call history.
    // Remove after tests no longer rely on calls from setup or earlier tests.
    // https://viteplus.dev/guide/vitest-v5#remove-unneeded-compatibility-settings
    // https://vitest.dev/guide/migration/#clearmocks-is-enabled-by-default
    clearMocks: false,
    environment: "node",
    exclude: [...configDefaults.exclude, ".direnv/**", "vendor/**"],
    include: ["**/*.test.ts"],
  },
  lint: {
    plugins: ["eslint", "import", "node", "typescript", "unicorn"],
    jsPlugins: [{ name: "vite-plus", specifier: "vite-plus/oxlint-plugin" }],
    extends: [
      recommended,
      antipattern,
      effectNative,
      style,
      organizationConfig({
        roots: organizationRoots,
      }),
    ],
    ignorePatterns: [
      ".agents/**",
      "vendor/**",
      "**/*.sops.yaml",
      "**/*.sops.json",
      "**/routeTree.gen.ts",
      "**/pages.gen.ts",
      "**/*.{test,spec}.{ts,tsx,mts,cts,js,jsx}",
      "**/{test,tests,__tests__,e2e}/**",
      "nix/bun.nix",
    ],
    rules: {
      "vite-plus/prefer-vite-plus-imports": "error",
      "eslint/max-lines": [
        "warn",
        { max: 300, skipComments: true, skipBlankLines: true },
      ],
      "node/no-process-env": "error",
      "eslint/no-extra-bind": "error",
      "eslint/complexity": ["error", { max: 15 }],
      "import/extensions": explicitTypeScriptImports,
      "max-depth": ["error", { max: 2 }],
      "max-nested-callbacks": ["error", { max: 2 }],
      "unicorn/max-nested-calls": ["error", { max: 3 }],
    },
    overrides: [
      {
        files: [
          "apps/**",
          "ops/**",
          "packages/*/src/**",
          "packages/*/test/**",
          "packages/*/tests/**",
        ],
        rules: { "effecttsgo/missing-pipeable-signature": "off" },
      },
      {
        files: ["apps/web/**/*.{ts,tsx}"],
        rules: { "effecttsgo/duplicate-package": "off" },
      },
      {
        // Waku's contract: server components, getConfig, and API handlers
        // are async functions.
        files: ["apps/web/src/pages/**"],
        rules: { "effecttsgo/async-function": "off" },
      },
    ],
    options: {
      typeAware: true,
      typeCheck: true,
    },
  },
  fmt: {
    printWidth: 80,
    ignorePatterns: [
      "**/*.sops.yaml",
      "**/routeTree.gen.ts",
      "**/pages.gen.ts",
      ".agents/**",
      "packages/tooling/src/secrets.yaml",
      "vendor/**",
      ...generatedFiles(),
    ],
    sortPackageJson: true,
  },
});
