# Deep-module enforcement for dependency-cruiser (ADR 0008), rendered to
# .config/dependency-cruiser.json for `bun run lint:boundaries`.
#
# Each package under the packages root is a DEEP MODULE: a lot of behaviour
# behind a small interface. A package's PUBLIC SURFACE is its ENTRY POINT:
# src/index.ts, re-exported through the package manifest's "." export.
# Everything else in src/ is private implementation. Apps (in apps/) are not
# packages: they import packages through their entry points and each other
# not at all.
#
# The only thing you should ever need to edit here is `root`.
{render, ...}: let
  # Where packages live. One immediate child dir per package (flat, no nesting).
  root = "packages";

  # A package's private internals: anything inside src/ except the entry point
  # itself. src/index.ts is NOT matched (it stays importable from outside);
  # every other file in src/ IS matched, at root level or nested.
  internals = ''^${root}/[^/]+/src/(?!index\.ts$).+'';

  # Test folders: a package's test/ directory.
  tests = ''^${root}/([^/]+)/tests?/'';
  ownTests = ''^${root}/$1/tests?/'';
in {
  perSystem.files.file.".config/dependency-cruiser.json".text = render.json {
    forbidden = [
      {
        name = "entrypoint-boundary-from-app";
        comment = "App/root code may import a package's entry point (its src/index.ts, re-exported as the package root), but nothing else inside the package.";
        severity = "error";
        # importer is NOT inside any package
        from.pathNot = "^${root}/";
        to.path = internals;
      }
      {
        name = "entrypoint-boundary-across-packages";
        comment = "A package's own files import each other freely, but may reach OTHER packages only through their entry points, never their internals.";
        severity = "error";
        # importer is inside a package ($1), but is not a test file
        from = {
          path = "^${root}/([^/]+)/";
          pathNot = tests;
        };
        to = {
          path = internals;
          # same package: intra-package freedom
          pathNot = "^${root}/$1/";
        };
      }
      {
        name = "tests-through-entrypoints";
        comment = "A package's tests exercise it through its entry points like everyone else: they may import any package's entry points and their own test/ fixtures, but never any package's internals, not even their own.";
        severity = "error";
        # a test file, in package $1
        from.path = tests;
        to = {
          path = internals;
          # own tests/ fixtures are allowed
          pathNot = ownTests;
        };
      }
      {
        name = "apps-are-top-level";
        comment = "Ported from the retired turbo boundaries tag rule `app` (dependents: app only): nothing outside apps/ may import app code. Package-level (manifest) edges are not checked; imports are.";
        severity = "error";
        from.pathNot = "^apps/";
        to.path = "^apps/";
      }
      {
        name = "internal-only-below-service";
        comment = "Ported from the retired turbo boundaries tag rule `internal` (dependencies: internal, leaf): the internal packages may not depend on service packages.";
        severity = "error";
        from.path = "^${root}/(sandbox-client|web-core)/";
        to.path = "^${root}/(agent-core|agent-demo|agent-runtime|agent-testkit|infra)/";
      }
      {
        name = "leaf-depends-on-no-package";
        comment = "Ported from the retired turbo boundaries tag rule `leaf` (dependencies: none): the tooling package depends on no other package.";
        severity = "error";
        from.path = "^${root}/tooling/";
        to = {
          path = "^${root}/";
          pathNot = "^${root}/tooling/";
        };
      }
      {
        name = "tests-folder-is-private";
        comment = "A package's tests/ folder is reachable only from tests: nothing else may import fixtures.";
        severity = "error";
        # importer is not itself a test
        from.pathNot = tests;
        to.path = ''^${root}/[^/]+/tests?/'';
      }
      {
        name = "no-circular";
        comment = "No dependency cycles.";
        severity = "error";
        from = {};
        to.circular = true;
      }
    ];
    options = {
      # TypeScript 7 has no stable API; parse with SWC so .ts files are
      # actually cruised (without this depcruise silently skips them).
      parser = "swc";
      doNotFollow.path = "node_modules";
      exclude.path = ''(^|/)(node_modules|dist|target|\.direnv|\.alchemy)/'';
      tsConfig.fileName = "tsconfig.json";
      enhancedResolveOptions.extensions = [".ts" ".tsx" ".js" ".jsx" ".json"];
    };
  };
}
