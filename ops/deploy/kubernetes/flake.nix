{
  description = "Web deployment module for Nixidy";

  outputs = {self}: {
    # Pin this flake with ?dir=ops/deploy/kubernetes, then set
    # applications.<name>.imports = [ inputs.template.nixidyModules.web ];
    # The consumer supplies the namespace, image and runtime configuration.
    nixidyModules.web = {
      kustomize.applications.web.kustomization = {
        src = ./base;
        path = ".";
      };
    };
  };
}
