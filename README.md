# astral plugins

Lua ports of [SnowPlugins](https://github.com/xMimiez/SnowPlugins) for astral's third-party Marketplace.

## Development

Use `astral-dev` from the [astral plugin SDK](https://github.com/astral-app/astral/blob/v0.10.0/docs/plugins.md#third-party-repositories). Run these checks from the repository root.

```sh
astral-dev lint plugins/*
astral-dev test plugins/*
```

With Developer Mode enabled on a paired test client, run `astral-dev push plugins/<id>` to load a port for device testing.

## Releases

Copy `index.toml` and `plugins/` into a staging directory. Sign that directory with `astral-dev sign --key /path/to/repo-signing.pem <staging-directory>`. Keep the private key outside the repository and reuse the same key for updates.

Serve the signed staging directory over HTTPS. Pass the resulting catalog URL and the public key to `astral-dev link` to generate the link users can open in astral.

See [LICENSE](./LICENSE) for the repository license.
