# Local setup on this machine

Installed from https://github.com/caru-ini/stack-diagram (`main` @ `1b37594`, after release v0.8.0).

## Interpreters

- **HTML / TSX output** (`scripts/fetch_icons.py`, `scripts/build.py`, `scripts/share.py`) — plain `python3` is fine. It is Xcode Python 3.9.6 here, and those scripts use only the standard library.
- **PNG export** (`scripts/render_png.py`) — needs Playwright, which requires Python >= 3.10. Use the dedicated venv:

```bash
~/.venvs/stack-diagram/bin/python ~/.agents/skills/stack-diagram/scripts/render_png.py \
  diagram.html diagram.png --scale 2
```

The venv is Python 3.12 (`/Volumes/MacExtDisk/System/homebrew/bin/python3.12`) with `playwright` 1.65.3 and headless Chromium 159 installed under `~/Library/Caches/ms-playwright`.

Plain `python3 scripts/render_png.py` will fail with "playwright not installed" — this is expected, not a broken install.

## Notes

- On macOS do not pass `--with-deps` to `playwright install`; that flag is Linux-only.
- Re-create the venv if needed:

```bash
/Volumes/MacExtDisk/System/homebrew/bin/python3.12 -m venv ~/.venvs/stack-diagram
~/.venvs/stack-diagram/bin/python -m pip install playwright
~/.venvs/stack-diagram/bin/python -m playwright install chromium
```

- Keep this file local to the install; upstream `SKILL.md` is unmodified.
