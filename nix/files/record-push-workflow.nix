# darkmatter/template is exported from the template/ folder of
# darkmatter/internal. Its import job copies a pull request opened here
# without a review only when a push-triggered run on the pull request's branch
# shows someone with write access to darkmatter/internal pushing exactly its
# head: GitHub sets each run's actor to whoever pushed. This workflow exists to
# leave that run behind on every branch push; the job only logs what the run
# records. Keep its name and path: the import job looks for these runs.
{render, ...}: {
  perSystem.files.file.".github/workflows/record-push.yaml".text = render.yaml {
    source = "nix/files/record-push-workflow.nix";
    value = {
      name = "record push";
      on.push.branches-ignore = ["main"];
      permissions = {};
      jobs.record = {
        runs-on = "ubuntu-latest";
        timeout-minutes = 1;
        steps = [
          {
            run = ''echo "$ACTOR pushed $SHA to $BRANCH"'';
            env = {
              ACTOR = "\${{ github.actor }}";
              SHA = "\${{ github.sha }}";
              BRANCH = "\${{ github.ref_name }}";
            };
          }
        ];
      };
    };
  };
}
