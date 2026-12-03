# Registry identity

This document describes what `archetype.yaml` declares so a prova package-registry can register the
archetype. Registration derives this archetype's `archetypes/<init_key>.toml` entry from these
fields. It skips a repository that declares no `prova.init_key`, and it skips silently, so these
claims are the local tripwire.

Each normative statement carries a `<!-- claim: id -->` anchor, discharged by the proofs in
`proofs/registry_identity_test.lua`. Whether `prova init project` then resolves the key is prova's
business, proven in its own suite.

## The declaration

<!-- claim: init-key -->
`archetype.yaml` declares `prova.init_key = "project"`, the key `prova init project` resolves.

<!-- claim: creates-a-package -->
`archetype.yaml` declares `prova.in_package = "deny"`. The archetype creates a package, so rendering
it over an existing manifest is an error.

<!-- claim: identity-well-formed -->
The declared identity is well-formed for a registry entry. `in_package` is exactly `deny` or
`allow`. `init_key` is lowercase alphanumeric with `-` or `_`, so it survives as a filename and a CLI
argument. `description` is not empty.
