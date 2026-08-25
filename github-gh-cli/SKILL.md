---
name: github-gh-cli
description: GitHub authentication and repository operations using gh CLI. Use when the user needs to authenticate with GitHub, fork repos, clone repos, manage PRs/issues/releases, or interact with the GitHub API. Supports device flow auth and token management.
---

# GitHub CLI (gh)

## Authentication

### Device Flow (interactive)
```bash
gh auth login -h github.com -p https -w
```
1. Copy the one-time code
2. Open the URL in browser
3. Enter the code and authorize

### Check auth status
```bash
gh auth status
```

### Login with token (non-interactive)
```bash
echo "{TOKEN}" | gh auth login -h github.com -p https --with-token
```

## Repository Operations

### List user repos
```bash
gh api /users/{user}/repos --paginate --jq '.[].name'
```

### List org repos
```bash
gh api /orgs/{org}/repos --paginate --jq '.[].name'
```

### List forks of a repo
```bash
gh api /repos/{org}/{repo}/forks --jq '.[].owner.login'
```

### Find specific fork by user
```bash
gh api /repos/{org}/{repo}/forks --jq '.[] | select(.owner.login == "{user}") | .name'
```

### Fork a repo
```bash
gh repo fork {org}/{repo} --clone=false
```

### Clone repo
```bash
gh repo clone {owner}/{repo}
```

### Search repos
```bash
gh search repos "query" --limit 50
gh search repos "org:{org}" --limit 50
gh search repos "owner:{user}" --limit 50
```

## Pull Requests

### List PRs
```bash
gh pr list --repo {owner}/{repo}
```

### Create PR
```bash
gh pr create --repo {owner}/{repo} --title "Title" --body "Description"
```

### Checkout PR
```bash
gh pr checkout {pr-number} --repo {owner}/{repo}
```

## Issues

### List issues
```bash
gh issue list --repo {owner}/{repo}
```

### Create issue
```bash
gh issue create --repo {owner}/{repo} --title "Title" --body "Description"
```

## Releases

### List releases
```bash
gh release list --repo {owner}/{repo}
```

### Download release asset
```bash
gh release download {tag} --repo {owner}/{repo} --pattern "*.zip"
```

## API Direct Access

### Generic API call
```bash
gh api /endpoint --jq '.field'
```

### Paginated request
```bash
gh api /endpoint --paginate --jq '.[].name'
```

### POST request
```bash
gh api /endpoint -f field=value -f field2=value2
```

## Tips

- Use `--paginate` for endpoints that return paginated results
- Use `--jq` for filtering output with jq queries
- Token is stored in system keyring after first auth
- Device flow requires browser interaction but is the most reliable method
- For CI/CD, use `GH_TOKEN` environment variable instead
