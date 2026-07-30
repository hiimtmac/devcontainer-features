# Claude Code (native installer) (claude-code)

Installs Claude Code via the official native installer (`claude.ai/install.sh`) rather than npm, avoiding a Node.js dependency.

## Example Usage

```json
"features": {
    "ghcr.io/hiimtmac/devcontainer-features/claude-code:1": {}
}
```

Pin a version for reproducible builds (this also disables Claude Code's own auto-updater):

```json
"features": {
    "ghcr.io/hiimtmac/devcontainer-features/claude-code:1": {
        "version": "2.1.89"
    }
}
```

## Options

| Option           | Type    | Default  | Description                                                                                                         |
| ---------------- | ------- | -------- | ------------------------------------------------------------------------------------------------------------------- |
| `version`        | string  | `latest` | `latest` or `stable` to track upstream and auto-update. An exact version pins that build and disables auto-update.  |
| `verifyManifest` | boolean | `true`   | Verify Anthropic's signed release manifest before trusting checksums. Only applies when an exact version is pinned. |

## Persistence

This feature does not mount or persist `~/.claude`. Add your own volume in `devcontainer.json`, scoped per-project:

```json
"mounts": [
    "source=claude-code-config-${devcontainerId},target=/home/<remoteUser>/.claude,type=volume"
]
```

## Authentication

Run `claude` inside the container and follow the browser sign-in prompt, or set `ANTHROPIC_API_KEY` / a third-party provider's credentials via `containerEnv`.

## License

MIT. The installed tool is subject to Anthropic's terms of service.

## Links

- [Claude Code install docs](https://code.claude.com/docs/en/setup.md)
- [Claude Code dev container docs](https://code.claude.com/docs/en/devcontainer.md)
- [Native installer](https://claude.ai/install.sh)
