# Swiftly (swiftly)

Installs [swiftly](https://github.com/swiftlang/swiftly), the official Swift toolchain manager, and by default the latest Swift toolchain.

## Example Usage

```json
"features": {
    "ghcr.io/hiimtmac/devcontainer-features/swiftly:1": {}
}
```

Pin both swiftly itself and the Swift toolchain for a fully reproducible build:

```json
"features": {
    "ghcr.io/hiimtmac/devcontainer-features/swiftly:1": {
        "version": "1.1.3",
        "swiftVersion": "6.3.3"
    }
}
```

Install swiftly only, no Swift toolchain:

```json
"features": {
    "ghcr.io/hiimtmac/devcontainer-features/swiftly:1": {
        "installSwift": false
    }
}
```

## Options

| Option            | Type    | Default  | Description                                                                                                      |
| ----------------- | ------- | -------- | ---------------------------------------------------------------------------------------------------------------- |
| `version`         | string  | `latest` | Version of swiftly itself, e.g. `1.1.3`. `latest` resolves the current release via the GitHub API at build time. |
| `verifySignature` | boolean | `true`   | Verify the downloaded swiftly archive against swift.org's PGP signing keys before installing.                    |
| `installSwift`    | boolean | `true`   | Also install a Swift toolchain via `swiftly install`. Set `false` to install swiftly only.                       |
| `swiftVersion`    | string  | `latest` | Swift toolchain version, e.g. `6.3.3`, or `main-snapshot`. Ignored if `installSwift` is `false`.                 |

## Caching the toolchain across rebuilds

There's no auth to persist for swiftly, but you can cache the downloaded Swift toolchain to skip re-downloading it on rebuild:

```json
"mounts": [
    "source=swiftly-toolchains-${devcontainerId},target=/home/<remoteUser>/.swiftly,type=volume"
]
```

Note: this feature already installs a toolchain into that same path during the image build. Mounting an empty volume there afterward shadows that pre-baked install, so `swiftly install` effectively runs again on first container start anyway. This is only worth doing if you frequently switch Swift versions and want the download cache to persist across those switches — it doesn't let you skip the feature's own install step.

## Requirements

- **Base image**: Debian/Ubuntu-based, with `apt-get` available. Tested against `mcr.microsoft.com/devcontainers/base:ubuntu-24.04`.
- **Ubuntu version**: swiftly's OS detection has rejected a floating `ubuntu` (no version tag) base image with `Error: Unsupported Linux platform` in testing — the untagged `:ubuntu` image tracks whatever the current LTS is, which may be ahead of what swiftly currently supports. Pin an explicit, known-supported tag such as `:ubuntu-24.04` rather than relying on the floating tag.
- **Runtime dependencies**: the Swift toolchain itself needs `libpython3-dev`, `libxml2-dev`, `libncurses-dev`, `libz3-dev`, and `pkg-config` present at runtime (not just build time) — without these, `swiftly install` reports success and registers the toolchain, but the `swift` binary itself fails at first invocation with an `error while loading shared libraries` error. This feature installs these packages as part of `install.sh`; if you're debugging a fork or modification of this feature and see `swift --version` fail after a clean-looking install, check for this first.

## How versions are resolved

- **swiftly itself**: downloaded directly from `download.swift.org/swiftly/linux/swiftly-<version>-<arch>.tar.gz`, swift.org's official distribution point. `latest` is resolved once at build time via the GitHub API (`swiftlang/swiftly` releases) and pinned into that exact URL — so even "latest" installs are a fixed, known version, not a moving target that changes on every container rebuild unless you rebuild against a newer GitHub release.
- **Swift toolchain**: resolved by `swiftly install <version>` itself, using whatever mechanism swiftly currently uses to look up releases. `--use` is passed so the toolchain is both installed and made active in one step.

## Auto-update behavior

Unlike Claude Code, swiftly does not auto-update itself in the background. Once installed, it stays at the resolved version until you rebuild the container. Swift toolchains installed via `swiftly install` behave the same way — nothing updates itself without an explicit `swiftly update` or `swiftly self-update` run inside the container.

## License

MIT. The installed tools are subject to the [Swift project's license](https://www.swift.org/legal/).
