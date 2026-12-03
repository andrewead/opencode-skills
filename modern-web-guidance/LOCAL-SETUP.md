# Local setup on this machine

Vendored from https://github.com/GoogleChrome/modern-web-guidance (`main` @ `9eb7c28`, release v1.0.3, Apache-2.0).

`SKILL.md` is upstream, unmodified. It drives the agent to the published CLI:

```bash
npx -y modern-web-guidance@latest search "<2-5 word query>" --skill-version 2026_11_26-0b45137d
npx -y modern-web-guidance@latest retrieve "<guide-id>"
```

## Runtime requirements

- Node >= 22 (this machine: v24.22).
- Network on first use: `npx` fetches `modern-web-guidance@1.0.3` (16.9 MB unpacked, zero dependencies) into `~/.npm/_npx`, then serves it from cache.
- The pinned `--skill-version 2026_11_26-0b45137d` matches `skill-version.txt` inside npm `modern-web-guidance@1.0.3`, so the pin and `@latest` agree today.
- If a sandbox blocks network, retry with `npx --offline …` once the package is cached, or set `NPM_CONFIG_CACHE=/tmp/npm-cache` when `~/.npm` is read-only.

## Offline fallback

The full guide corpus is vendored here: `guides/<category>/<file>.md` (17 categories, 214 guides, 2.05 MiB). When the CLI cannot run, read the matching guide directly — the file name is the guide id.

`accessibility` · `built-in-ai` · `css` · `forms` · `html` · `js` · `performance` · `privacy` · `pwa` · `security` · `ui-atoms` · `ui-behaviors` · `ui-components` · `user-experience` · `visual-design` · `wasm` · `webmcp`

## Notes

- Skill source repo also ships `skills/chrome-extensions/`; it was deliberately not installed.
- Keep this file local to the install; upstream `SKILL.md` stays byte-identical for future re-vendoring.
