# cl-text-similarity-kit

Common Lisp text similarity measures and evaluation statistics. The library has no runtime dependencies beyond Common Lisp.

Load the ASDF system `cl-text-similarity-kit`. Callers tokenize text and create units; the library does not read files or parse Markdown. See [the API guide](docs/src/index.md) for the unit format and search options.

Run tests with `nix run path:.#test` and all checks with `nix flake check path:.`.

Licensed under the MIT license.
