# Shared Kamal Deployment Scripts

This repository centralizes generic, reusable Kamal deployment scripts for Spring Boot applications. These scripts are designed to work with any Spring Boot project that uses Kamal for deployment.

## Scripts

- **`deploy.sh`** - Standard deployment script (runs `kamal deploy` with optional log following)
- **`setup-buildkit.sh`** - Generates `buildkitd.toml` for remote Docker builds
- **`setup-server-cleanup.sh`** - Sets up automated Docker cleanup cron job on the server
- **`initial-deploy.sh`** - First-time deployment script (installs Docker, kamal-proxy, SSL)

## Requirements

All scripts expect:
- `.env.local` file with deployment configuration
- `config/deploy.yml` file with Kamal deployment configuration
- Service name defined in `config/deploy.yml` (line: `service: servicename`)

## Environment Variables

Scripts read from `.env.local`:
- `CONTABO_VM_IP` - VPS server IP address
- `ENV_ENCRYPTION_KEY` - Key for decrypting `.env.local.encrypted`
- `GHCR_USERNAME` - GitHub Container Registry username (optional)
- `GHCR_TOKEN` - GitHub Container Registry token (optional)
- Domain variables (project-specific, e.g., `CONTABO_DOMAIN_1`, `MARKETOVERLOAD_DOMAIN`)

## Usage via Git Subtree

These scripts are shared across multiple repositories using git subtree.

### First-time Setup

From a consuming repository:

```bash
# Add the shared repository as a remote
git remote add shared-kamal-scripts <remote-url>

# Add the subtree
git subtree add --prefix scripts shared-kamal-scripts main --squash
```

### Updating Scripts

To pull the latest version of shared scripts:

```bash
git subtree pull --prefix scripts shared-kamal-scripts main --squash
```

Or use a centralized sync script if you have one:
```bash
<path-to-your-sync-script>/sync-subtrees.sh --pull
```

### Making Changes

⚠️ **DO NOT edit scripts directly in consuming repositories!**

1. Make changes in this repository (`2025-shared-kamal-scripts`)
2. Commit and push to `main` branch
3. Pull updates in consuming repositories using `git subtree pull`

## Project-Specific Scripts

Some projects may need project-specific deployment scripts (e.g., `initial-deploy.sh` with custom domain handling). These should:
- Be kept in the project's `scripts/` directory
- Not be part of the shared subtree
- Reference shared scripts when possible

## Notifications

This repository uses Discord and Slack notifications via the shared GitHub workflows repository. The notifications workflow is included via git subtree from `2025-shared-githubworkflows`.

To set up notifications:
1. Add the shared workflows as a subtree (see `.subtrees` file)
2. Configure `DISCORD_WEBHOOK_URL` and/or `SLACK_WEBHOOK_URL` as GitHub repository secrets
3. Notifications will fire on pushes, issues, PRs, and other GitHub events

## License

MIT - Same as other 2025 projects
