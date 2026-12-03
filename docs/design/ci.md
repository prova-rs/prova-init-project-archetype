# CI

This document describes the GitHub Actions workflow a render writes to
`.github/workflows/proofs.yaml`.

Each normative statement carries a `<!-- claim: id -->` anchor, discharged by the proofs in
`proofs/render_test.lua`.

## The workflow

<!-- claim: ci-triggers -->
The workflow is valid YAML named `Proofs`. It runs on every pull request and on every push to
`main`.

<!-- claim: ci-runs-the-suite -->
The workflow checks out the repository with `actions/checkout@v5` and runs the suite with
`prova-rs/run-action@v1`. The action installs a released prova, puts it on PATH, and runs the same
`prova` you run locally.

Both actions ride floating major tags, so a project picks up compatible fixes without a bump. A
project whose policy requires commit SHAs pins them in its own copy.

## The spec gates

<!-- claim: ci-gates-the-chain -->
After the suite runs, the workflow runs `prova attest` and then `prova specs backfill`. A claim
without a passing proof, or a proof without a claim, fails the build.
