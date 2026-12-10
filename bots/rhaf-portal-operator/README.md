# RHAF Portal Operator coding bot

This Amaru Light bot uses Codex to work on issues labeled
`needs-implementation` in [rhaf-ai/rhaf-portal-operator](https://github.com/rhaf-ai/rhaf-portal-operator).
It pushes to `orp-bot/rhaf-portal-operator` and opens pull requests against
`main` for `orpiske` to review.

## Toolchain and checks

The image copies Go 1.27.4 from the official Go image for each architecture.
The version comes from the operator's `go.mod`, which its PR workflow also
reads. The operator Makefile installs its pinned versions of `goimports`,
`controller-gen`, `golangci-lint`, and `govulncheck` on first use. These
checks require network access for Go dependencies and the vulnerability database.

- `make test-image-manifest` tests the manifest publication script with a stub container command.
- `make fmt-check` verifies Go formatting.
- `make generate manifests && git diff --exit-code` verifies generated Go code, CRDs and RBAC.
- `make check` runs lint and vulnerability checks.
- `make build && make test` compiles the operator and runs Go tests and vet.

Operator image builds run in upstream CI. Deployment and reconciliation
checks require a Kubernetes or OpenShift cluster.

## Setup

Create the `needs-implementation` label upstream and ensure
`orp-bot/rhaf-portal-operator` is available as the bot's fork. Build with
`make build BOT=rhaf-portal-operator` or use
`quay.io/orpiske/amaru-light-rhaf-portal-operator:latest`.
Pass `GH_TOKEN` at runtime and install and sign in to Codex on the web
interface's **Agents > Runtimes** page. The bot listens on container port 8765.

## Operator test requests

Label an issue or pull request in `rhaf-ai/rhaf-portal-operator` with
`needs-test` to request tests in `rhaf-ai/rhaf-portal-tests`. The bot opens
a linked pull request from `orp-bot/rhaf-portal-tests` under
`feat/operator-tests/`. The image includes Temurin 21 and Maven 3.9.11 for
the tests project. It runs the tests repository's Maven PR build and
static analysis.

Operator deployment and reconciliation tests require a Kubernetes or
OpenShift cluster. The existing Full Integration Test workflow builds
Portal Core, so it does not verify an operator pull request. Create the
`needs-test` label in the operator repository and ensure the bot can push
to the tests fork.
