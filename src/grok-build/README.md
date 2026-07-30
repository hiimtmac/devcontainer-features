# Grok Build (grok-build)

Installs the xAI Grok Build CLI (`grok` and `agent`) via the upstream installer. Unlike some community versions of this feature, this one does not mount or persist any state — that's a decision left entirely to the consuming `devcontainer.json`.

## Example Usage

```json
"features": {
    "ghcr.io/hiimtmac/devcontainer-features/grok-build:1": {}
}
```

Pin a specific version for deterministic builds:

```json
"features": {
    "ghcr.io/hiimtmac/devcontainer-features/grok-build:1": {
        "version": "0.2.114"
    }
}
```

Use the `alpha` channel for pre-release builds:

```json
"features": {
    "ghcr.io/hiimtmac/devcontainer-features/grok-build:1": {
        "channel": "alpha"
    }
}
```

## Options

| Option    | Type   | Default  | Description                                                                                                                                                                                      |
| --------- | ------ | -------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `version` | string | `latest` | Version to install, e.g. `0.2.114`. Use `latest` for the current channel release.                                                                                                                |
| `channel` | string | `stable` | Release channel when `version` is `latest`. One of `stable`, `alpha`, or `enterprise` — `enterprise` is an xAI-defined channel name; consult your xAI enterprise agreement for what it provides. |

## Persistence

This feature installs only the `grok`/`agent` binaries into `/usr/local/bin`. It does not touch `~/.grok`. To persist auth and session state across rebuilds, add a volume scoped to your project in `devcontainer.json`:

```json
"mounts": [
    "source=grok-build-config-${devcontainerId},target=/home/<remoteUser>/.grok,type=volume"
]
```

Omit this entirely if you're fine re-authenticating on rebuild, or use a host bind mount instead of a named volume if you want state shared across every project on your machine — see the [devcontainer-features spec](https://containers.dev/implementors/features/) for mount syntax.

## Implementation notes

The upstream installer may itself symlink `grok`/`agent` into `/usr/local/bin` if it's writable at install time (which it is here, since features install as root). `install.sh` accounts for this by clearing any pre-existing binaries at that path before installing its own copy, avoiding an "are the same file" error from `install` when the upstream installer has already placed a symlink there.

## Authentication

Sign in inside the container with `grok login`, or provide credentials via whatever environment variable the installed CLI version expects (check `grok --help`).

## License

MIT. The installed tool is subject to xAI's terms of service.

## Links

- [Grok Build announcement](https://x.ai/news/grok-build-cli)
- [Grok CLI install script](https://x.ai/cli/install.sh)
