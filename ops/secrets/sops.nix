# SOPS creation rules (ADR 0003), rendered to the repository-root .sops.yaml.
#
# sops looks for .sops.yaml from the directory it runs in, walking upward, and
# matches path_regex against the file's path relative to that config. One
# root config therefore applies the same rules from any directory; a nested
# ops/secrets/.sops.yaml only applied when sops ran inside ops/secrets.
{render, ...}: let
  age = {
    githubActions = "age1eqcj2g0fdekj2wpqp4y0fg9c5myydjdt9zlr5scr0grk6fxszymqkpw5jf";
    # keyservice runs on our internal network, and allows us to decrypt so
    # long as we are connected to tailscale.
    keyservice = "age16wuzuxnkcgfuxzvzgk5e5a5f6hhs386adjewyv54m9esr4yj6uuslpn6tp";
    cooper = "age1vapyvpjzqg8wdfay055s574qt0u6avtzv4ch7kv0epvtycpyjqzqk3m4yr";
    # Deploy-time recipient for Kubernetes Secret manifests under ops/secrets/.
    deploy = "age1p0932hjrntvqqlu6pg7q68llgvvwyfj4fyzfjf2f80tcup8urckqle387e";
  };
in {
  perSystem.files.file.".sops.yaml".text = render.yaml {
    source = "ops/secrets/sops.nix";
    value.creation_rules = [
      # Kubernetes Secret manifests: encrypt only the secret payload so
      # metadata stays reviewable and KSOPS can still route the object.
      {
        path_regex = ''^ops/secrets/.+\.sops\.(json|ya?ml)$'';
        encrypted_regex = "^(data|stringData)$";
        age = age.deploy;
      }
      # Everything else: whole-file encryption for CI, keyservice, and Cooper.
      # A trailing `safe` marks a comment that may stay in plaintext.
      {
        path_regex = ".*";
        unencrypted_comment_regex = ''.*\bsafe$'';
        age = [age.githubActions age.keyservice age.cooper];
      }
    ];
  };
}
