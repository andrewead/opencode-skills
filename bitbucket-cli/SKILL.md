---
name: bitbucket-cli
description: 'Interact with Bitbucket Cloud and Data Center using the bkt CLI. USE FOR: authentication, contexts, repositories, pull requests, PR checks, API debugging. DO NOT USE FOR: GitHub or GitLab operations (use github-gh-cli).'
---

# Bitbucket CLI (bkt) Skill

## Overview
Use this skill when interacting with Bitbucket Cloud or Data Center via the `bkt` command-line interface.

## Core Workflows

### 1. Authentication
- **Cloud (Web OAuth):** `bkt auth login https://bitbucket.org --kind cloud --web`
- **Cloud (API Token):** `bkt auth login https://bitbucket.org --kind cloud --username <email> --token <token>`
- **Data Center:** `bkt auth login <host> --web-token`
- **Status Check:** `bkt auth status`

### 2. Context Management
- **Create Cloud Context:** `bkt context create <name> --host api.bitbucket.org --workspace <workspace-slug> --set-active`
- **List Contexts:** `bkt context list`

### 3. Repositories & PRs
- **List Repos:** `bkt repo list`
- **Clone Repo:** `bkt repo clone <repo-name>`
- **List Pull Requests:** `bkt pr list --state OPEN`
- **Create Pull Request:** `bkt pr create --title "<title>" --source <branch> --target <target>`
- **Check PR Builds:** `bkt pr checks <pr-id> --wait`

### Troubleshooting & Notes
- If `parent: null` appears on old forks due to workspace transfers or repo re-creation, PR creation may fail. Create a fresh fork within the correct workspace using `fork_policy: "no_public_forks"`.
- Use `BKT_HTTP_DEBUG=1` prefix for debugging API requests.
