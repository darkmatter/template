# Root tsconfig.json: typechecks vite.config.ts and configures the Effect
# language service for every package that extends @repo/tooling/tsconfig.
{
  lib,
  render,
  ...
}: {
  perSystem.files.file."tsconfig.json".text = render.json {
    "$schema" = "./node_modules/@effect/tsgo/schema.json";
    extends = "@repo/tooling/tsconfig";
    compilerOptions = {
      types = ["node" "bun"];
      plugins = [
        {
          # Keep this name: tsgo patches the plugin registered under it.
          name = "@effect/language-service";
          allowedDuplicatedPackages = ["@distilled.cloud/core"];
          diagnostics = false;
          ignoreEffectWarningsInTscExitCode = true;
          # Effect style rules are advisory outside Effect-owned code.
          diagnosticSeverity = lib.genAttrs [
            "abortControllerInEffect"
            "asyncFunction"
            "cryptoRandomUUID"
            "cryptoRandomUUIDInEffect"
            "extendsNativeError"
            "globalConsole"
            "globalConsoleInEffect"
            "globalDate"
            "globalDateInEffect"
            "globalFetch"
            "globalFetchInEffect"
            "globalRandom"
            "globalRandomInEffect"
            "globalTimers"
            "globalTimersInEffect"
            "instanceOfSchema"
            "newPromise"
            "nodeBuiltinImport"
            "preferSchemaOverJson"
            "processEnv"
            "processEnvInEffect"
            "unsafeEffectTypeAssertion"
          ] (_: "warning");
        }
      ];
    };
    include = ["vite.config.ts"];
    exclude = ["node_modules"];
  };
}
