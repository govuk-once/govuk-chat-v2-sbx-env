# GOV.UK Chat v2 SBX env

**⚠️ Experimental**

An [sbx env](https://docs.docker.com/reference/cli/sbx/env/) for working with
[GOV.UK Chat v2](https://github.com/govuk-once/govuk-chat-v2) on
[Docker sandboxes](https://docs.docker.com/ai/sandboxes/) with
[Claude Code](https://claude.com/product/claude-code).

It provides:

- Integration with the GDS AI Engineering Claude Code gateway
- Dependency installation
- Scoped GitHub access
- Optional AWS integration

It is a separate repo to be outside the environment as per [Docker
guidance][docker-env-guidance].

[docker-env-guidance]: https://docs.docker.com/ai/sandboxes/configuration/environment-files/#start-an-environment

## Technical documentation

### Prerequisites

- Docker Sandboxes [installed](https://docs.docker.com/ai/sandboxes/install/).
- GDS AI Engineering Claude Code configured at `~/.claude`.
- Git configured on your host machine
- [GDS CLI](https://github.com/alphagov/gds-cli) for AWS credentials

### Usage

For access to GitHub, this project uses [personal access
tokens][github-tokens], which an admin needs to approve in the
[govuk-once](https://github.com/govuk-once) GitHub organisation.

[github-tokens]: https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens

To set them up, run `scripts/setup-github-tokens.sh`. If they need approval,
ask your tech lead for help.

Once that's sorted:

- `scripts/setup.sh` to get set up.
- `sbx env run` to start the sandbox.
- `scripts/setup-aws-credentials.sh` to refresh the sandbox's AWS credentials.
- `sbx env rm` to delete the sandbox.

### Development

You need [mise](https://mise.jdx.dev/). Then:

- `mise install` for Node, pnpm and ShellCheck.
- `pnpm install` for dependencies.
- `scripts/format.sh` to format files.
- `scripts/shellcheck.sh` to lint the shell scripts.
- `scripts/validate-kits.sh` to check each kit builds.

### Known Issues

#### Dependencies are shared between the host and sandbox

The `govuk-chat-v2` workspace is shared between the host and the sandbox,
so `node_modules` and `.venv` are too. These only work on the system that
installed them, so after the sandbox starts you'll need to run
`scripts/install-dependencies.sh --reinstall` from `govuk-chat-v2` on the
host. A fix would be excluding these directories from the workspace, see
[docker/sbx-releases#40](https://github.com/docker/sbx-releases/issues/40).

## Licence

[MIT License](LICENCE)
