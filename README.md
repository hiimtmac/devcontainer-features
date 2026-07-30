# Devcontainer Features

A small collection of dev container features, built to avoid two things common in community features: host-shared credential mounts baked into the feature itself, and unpinned `curl | bash` installs with no way to reproduce a build.

## Usage

Reference any feature in your `devcontainer.json`:

```json
{
  "image": "mcr.microsoft.com/devcontainers/base:ubuntu",
  "features": {
    "ghcr.io/hiimtmac/devcontainer-features/claude-code:1": {},
    "ghcr.io/hiimtmac/devcontainer-features/grok-build:1": {},
    "ghcr.io/hiimtmac/devcontainer-features/swiftly:1": {}
  }
}
```

## Available Features

| Feature                                    | Description                                                                                                                                          |
| ------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------- |
| [`claude-code`](src/claude-code/README.md) | Installs Claude Code via the official native installer instead of npm. Pinning a version disables auto-update; `stable`/`latest` track upstream.     |
| [`grok-build`](src/grok-build/README.md)   | Installs the xAI Grok Build CLI. No mounts — persistence is left to the consuming `devcontainer.json`.                                               |
| [`swiftly`](src/swiftly/README.md)         | Installs swiftly and, by default, the latest Swift toolchain. Both swiftly's own version and the Swift toolchain version are independently pinnable. |

## Design principles

- **No mounts inside a feature.** Persistence, if you want it, is a decision made in your own `devcontainer.json` — a `${devcontainerId}`-scoped named volume for per-project isolation, or a host bind mount if you deliberately want state shared across projects. No feature here forces one choice on you.
- **Pin what upstream lets you pin, and verify what upstream lets you verify.** Where the upstream project publishes signed manifests or PGP keys (Claude Code, swiftly), this repo uses them. Where it doesn't (xAI's installer), that's called out explicitly rather than implied.
- **Idempotent installs, least-privilege where possible.** Installers run as the container's `remoteUser` rather than root wherever the upstream tool supports it, so installed files land in the right home directory without recursive `chown` fixups at every container start.

## Persisting authentication across rebuilds

Neither `claude-code` nor `grok-build` mount or persist auth state themselves — that's a deliberate choice (see [Design principles](#design-principles) above). To avoid re-authenticating on every rebuild, add volumes to your own `devcontainer.json`:

```json
{
  "remoteUser": "vscode",
  "mounts": [
    "source=claude-code-config-${devcontainerId},target=/home/vscode/.claude,type=volume",
    "source=grok-build-config-${devcontainerId},target=/home/vscode/.grok,type=volume"
  ]
}
```

Replace `/home/vscode` with your `remoteUser`'s actual home directory. The `${devcontainerId}` suffix scopes each volume to this specific project, so auth survives rebuilds but stays isolated from other projects. Docker creates named volumes automatically on first use — no extra setup required.

If you'd rather share one login across every project on your machine instead of per-project isolation, use a host bind mount in place of the volume (`source=${localEnv:HOME}/.claude,...,type=bind`), plus an `initializeCommand` to pre-create the host directory since binds require the source to already exist.

## Registry

Features are published to `ghcr.io/hiimtmac/devcontainer-features/<feature-id>:<version>`.

| Tag       | Resolves to                                    |
| --------- | ---------------------------------------------- |
| `:1`      | Latest within major version 1 (recommended)    |
| `:1.0`    | Latest within minor version 1.0                |
| `:1.0.0`  | Exact version                                  |
| `:latest` | Latest published, may include breaking changes |

## Development

Each feature lives under `src/<id>/` with a matching `test/<id>/test.sh`. Run tests locally with the [devcontainer CLI](https://github.com/devcontainers/cli):

```bash
devcontainer features test --features <id> --base-image mcr.microsoft.com/devcontainers/base:ubuntu .
```

Publishing happens automatically via `.github/workflows/release.yml` on push to `main`.

## License

MIT.
