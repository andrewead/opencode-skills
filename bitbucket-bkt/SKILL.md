---
name: bitbucket-bkt
description: Manage Bitbucket Cloud repositories and pull requests with the bkt CLI. Use when the user mentions bitbucket, bkt, repos, pull requests, PRs, workspace sodexoead, or Equilibrio Bitbucket. Covers list/create/view/clone repositories and list/create pull requests.
---

# Bitbucket Cloud with `bkt`

`bkt` is a `gh`-like CLI for Bitbucket Cloud and Data Center. Every command
supports `--json` / `--yaml`, plus `--jq` and `--template` for filtering.

Binary: `/home/rambar/go/bin/bkt` (also available as `bkt` if `$HOME/go/bin` is on PATH).

## Authentication (Bitbucket Cloud)

Login is non-interactive with an Atlassian **API token with scopes** (must be
created with **Bitbucket** selected as the application):

```bash
bkt auth login https://bitbucket.org --kind cloud \
  --username <atlassian-email> --token <api-token>
```

- Username is the **Atlassian account email**, not the Bitbucket username.
- Credentials are stored in the OS keychain (Secret Service on this machine).
- Check state: `bkt auth status`
- Diagnose keychain issues: `bkt auth doctor`

> OAuth `--web` requires a release binary; this install is a `go install`
> source build, so use an API token instead.

Environment variables for headless/CI use (no keychain): `BKT_TOKEN`,
`BKT_HOST=https://bitbucket.org`, `BKT_USERNAME=<email>`, `BKT_WORKSPACE=sodexoead`.

## Context

The active context `pluxee` binds host `api.bitbucket.org` with workspace
`sodexoead`, so `--workspace` can be omitted.

```bash
bkt context list
bkt context use pluxee
```

## Common workflows

### Repositories

```bash
# List repositories in the configured workspace
bkt repo list --json
bkt repo list --workspace sodexoead --limit 0 --json   # all

# View one repository
bkt repo view <repo> --json

# Create a repository (private by default)
bkt repo create <name> --description "<desc>" --json
bkt repo create <name> --public --json

# Clone
bkt repo clone <repo> --dest ~/projects/<repo>
bkt repo clone <repo> --ssh

# Print the web URL
bkt repo browse <repo>

# Effective default reviewers
bkt repo default-reviewers <repo>
```

### Pull requests

```bash
# List (state: OPEN, MERGED, DECLINED)
bkt pr list --repo <repo> --state OPEN --json
bkt pr list --mine --json
bkt pr list --reviewer --repo <repo> --json

# Create (title/target/source default to sensible git values)
bkt pr create --repo <repo> --title "<title>" --source <branch> --target main \
  --description "<body>" --json
bkt pr create --repo <repo> --title "<title>" --reviewer alice --close-source

# Inspect
bkt pr view <pr-id> --json
bkt pr checks <pr-id> --wait
bkt status pr <pr-id> --json

# Comments and tasks
bkt pr comment list <pr-id>
bkt pr comment add <pr-id> --body "<text>"
bkt pr task list <pr-id>
bkt pr task create <pr-id> --body "<text>"

# Act
bkt pr approve <pr-id>
bkt pr merge <pr-id>
bkt pr checkout <pr-id>
bkt pr diff <pr-id>
```

### Pipelines, issues, variables (Cloud only)

```bash
bkt pipeline list --repo <repo> --json
bkt pipeline view <pipeline-id> --repo <repo> --json
bkt issue list --repo <repo> --json
bkt variable list --repo <repo>
```

### Raw API escape hatch

```bash
bkt api /repositories/sodexoead/<repo> --json
```

## Filtering JSON

```bash
bkt repo list --json --jq '.repositories[].slug'
bkt pr list --repo <repo> --state OPEN --json --jq '.pull_requests[] | .title'
```

## Troubleshooting

- **401 "API Token provided has no Bitbucket scopes"** — the token was created
  as a general Atlassian token. Recreate it as an *API token with scopes*,
  select **Bitbucket** as the application, and grant `read:user:bitbucket`,
  Repositories Read/Write, Pull requests Read/Write.
- **401 on a workspace with enforced SSO** — SSO does not block API tokens, but
  the token must still be Bitbucket-scoped. If it persists, check the org's
  authentication policy (`admin.atlassian.com → Security`).
- **`--web` fails** — source build without embedded OAuth client; use an API
  token.
- **Debug HTTP**: prefix commands with `BKT_HTTP_DEBUG=1`.
