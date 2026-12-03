# signalspatial

Website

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
