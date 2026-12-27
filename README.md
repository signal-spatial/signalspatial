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

The script runs on Python 3.11. Its packages are pinned in `requirements.txt`. Windows and WSL each need their own virtual environment.

WSL, from the repository root:

```sh
python3.11 -m venv .venv
.venv/bin/python -m pip install --upgrade pip
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python scripts/build_logo.py
```

Windows PowerShell, from the repository root:

```powershell
py -3.11 -m venv .venv-win
.\.venv-win\Scripts\python.exe -m pip install --upgrade pip
.\.venv-win\Scripts\python.exe -m pip install -r requirements.txt
.\.venv-win\Scripts\python.exe scripts\build_logo.py
```
