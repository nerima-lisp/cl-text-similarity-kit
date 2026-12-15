{
  description = "Text similarity measures and evaluation";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    cl-nix-forge = {
      url = "github:nerima-lisp/cl-nix-forge/v0.8.0";
      inputs.orgsite.follows = "orgsite";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.treefmt-nix.follows = "treefmt-nix";
    };
    orgsite = {
      url = "github:nerima-lisp/orgsite/v0.1.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    cl-weave = {
      url = "github:nerima-lisp/cl-weave/v1.7.0";
      flake = false;
    };
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs =
    {
      self,
      nixpkgs,
      cl-nix-forge,
      orgsite,
      cl-weave,
      treefmt-nix,
    }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];
    in
    cl-nix-forge.lib.${builtins.head systems}.mkPackageFlake {
      inherit self systems nixpkgs;
      pname = "cl-text-similarity-kit";
      asd = ./cl-text-similarity-kit.asd;
      root = ./.;
      meta = {
        description = "Text similarity measures and evaluation";
        homepage = "https://github.com/nerima-lisp/cl-text-similarity-kit";
        license = nixpkgs.lib.licenses.mit;
        platforms = nixpkgs.lib.platforms.unix;
      };
      lispCheckDependencies = ctx: [
        (ctx.cl.lispDerivation {
          pname = "cl-weave";
          version = ctx.cl.fromAsdSystem "${cl-weave}/cl-weave.asd";
          src = cl-weave;
          lispSystem = "cl-weave";
        })
      ];
      sourceInclude = [
        ./t/fixtures/units.tsv
        ./t/fixtures/consensus-D.txt
        ./t/fixtures/qrels.tsv
      ];
      overrideOutputs = ctx: {
        checks.default = ctx.generated.checks.default.overrideAttrs (old: {
          preBuild = (old.preBuild or "") + ''
            export ASDF_OUTPUT_TRANSLATIONS="/:$NIX_BUILD_TOP/fasl/:"
          '';
        });
      };
      docs.root = ./docs;
      docs.orgsite = orgsite;
      treefmt.evalModule = treefmt-nix.lib.evalModule;
    };
}
