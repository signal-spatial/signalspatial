# signalspatial

Website for [signalspatial.com](https://signalspatial.com/).

## Cloudflare Pages

This is a static HTML site. Cloudflare Pages should publish the `dist/` folder produced by the build script.

| Setting | Value |
| --- | --- |
| Framework preset | None |
| Build command | `bash scripts/build_site.sh` |
| Build output directory | `dist` |
| Root directory | `/` (repository root) |

The source files also work if Pages is pointed at the repository root with a blank build command. Prefer `dist/` so Python logo-build files and agent docs are not published.

Local check:

```sh
bash scripts/build_site.sh
python3 -m http.server 8080 --directory dist
```

## Development environment

The same Linux setup runs in GitHub Codespaces, Cursor cloud agents, CI, and a WSL2 dev container. From the repository root:

```sh
bash scripts/setup.sh
bash scripts/build_site.sh
python3 scripts/check_site.py --dist dist
bash scripts/preview.sh
```

`scripts/setup.sh` installs pinned uv, the Python version in `.python-version`, and the locked logo-script dependencies. `scripts/preview.sh` builds `dist/` and serves it on port 8080.

Pull requests also get a Cloudflare Pages preview at `https://<branch>.signalspatial.pages.dev`.

### Phone: GitHub Codespaces

Use Chrome on Android.

1. Open [github.com/codespaces](https://github.com/codespaces) and create a codespace for this repository, or open an existing one.
2. Wait until the container finishes `scripts/setup.sh` and the preview starts on port 8080.
3. Open the **Ports** tab, find **Site preview** (8080), and choose **Open in Browser**. Stay signed in to GitHub on the phone so the forwarded URL can load.

The preview binds `0.0.0.0:8080` so Codespaces can forward it. If port 8080 is missing, add it from the Ports tab.

### Cursor cloud agents

Cloud agents read [`.cursor/environment.json`](.cursor/environment.json). On boot they run `scripts/setup.sh`, then `scripts/preview.sh`, and expose port 8080.

### Windows PC: WSL2 and Reopen in Container

Clone the repository into the WSL2 Ubuntu filesystem.

1. Install Docker Desktop with the WSL2 backend, WSL2 Ubuntu, and Cursor or VS Code with the Dev Containers extension.
2. Clone this repository inside Ubuntu.
3. Open that folder in Cursor or VS Code.
4. Run **Dev Containers: Reopen in Container**.
5. After the container starts, open `http://localhost:8080`.

The container uses [`.devcontainer/devcontainer.json`](.devcontainer/devcontainer.json), which calls the same `scripts/setup.sh` and starts the preview.

### Secrets

This site build does not need secrets. Do not commit `.env` files, tokens, or keys.

If a later task needs a secret:

- GitHub Codespaces: repository or organization Codespaces secrets
- Cursor cloud agents: environment secrets in the Cloud Agents dashboard
- Local WSL2 container: a gitignored `.env` file, or the editor's secret store

Never put secret values in `environment.json`, the dev container config, workflow files, or README examples.

## Logo

The mark is the Tennessee River Gorge below Signal Mountain, built as stacked relief terraces so the meander reads as an S. Earth tones sit on a dark ground, with a soft shadow under each step.

| File | Use |
| --- | --- |
| `brand/logo.svg` | Mark on the dark ground |
| `brand/logo-mark.svg` | Mark only, transparent background |
| `brand/logo-lockup.svg` | Mark and the signal_spatial wordmark |
| `brand/logo.png` | Raster of the mark |
| `brand/logo-lockup.png` | Raster of the lockup |

`scripts/build_logo.py` rebuilds these from public elevation tiles. It needs network access. Behind a Zscaler proxy, point Python at the local certificate bundle.

The script runs on Python 3.13. Direct dependencies are pinned in `pyproject.toml` and locked in `uv.lock`. After `bash scripts/setup.sh`:

```sh
.venv/bin/python scripts/build_logo.py
```

That path works even when `uv` is installed in `~/.local/bin` and that directory is not on `PATH`.
