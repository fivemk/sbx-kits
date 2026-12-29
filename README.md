# Docker Sandbox Kits

Global environment file setup with pre-bundled kits aimed at fast sandbox creation times.

Includes a t3shell workload kit with pre-installed dependencies and other useful kits.

#### Default Setup Features:
- Python, Node.js, Docker
- [Vite+](https://viteplus.dev/guide/#quick-start) `npm, pnpm, yarn, bun`
- git & github cli
- T3 Code server (w/ browser deps)
- Codex & Claude (you can add any sbx/agent-mixin)

# Setup Instructions

Hypervisor and KVM setup is required to run local sandboxes

[`https://docs.docker.com/ai/sandboxes/install/`](https://docs.docker.com/ai/sandboxes/install/)

```bash
# Log in to docker (required for local as well)
sbx login
```

The install script drops `.sbxenv.yaml`, `sbx-context.sh` and `sbx-setup.sh` in your home directory.

### macOS / Linux
```bash
curl -fsSL https://raw.githubusercontent.com/fivemk/sbx-kits/main/install.sh | bash
```

### Windows
```powershell
irm https://raw.githubusercontent.com/fivemk/sbx-kits/main/install.ps1 | iex
```

> [!TIP]
> Add Git installed `sh` and `bash` commands to your Environment Path variable on Windows
> ```powershell
> [Environment]::SetEnvironmentVariable('Path', [Environment]::GetEnvironmentVariable('Path', 'User') + ';C:\Program Files\Git\bin', 'User')
> ```

Run the following to set up some defaults (policy, settings, local ssh)

```bash
sh sbx-setup.sh
```

### Add your own agents

You can add any available agent mixins from the official docker hub sbx directory.
https://hub.docker.com/u/sbx


```yaml
# .sbxenv.yaml
kits:
  - source: ghcr.io/fivemk/sbx/t3shell:${{ env.args.revision }}
  - source: docker.io/sbx/pi-mixin:1.10.0
  - source: docker.io/sbx/pi-sessions:1.1.0
  - ...
```

Comment out or delete the kits you don't need from `.sbxenv.yaml`

### Set up secrets

Go to [GitHub Tokens](https://github.com/settings/tokens) to create a scoped Personal Access Token

```bash
# Per sandbox GitHub Fine-grained Personal Access Token (PAT)
sbx secret set github --sandbox <SANDBOX_NAME>

# Global GitHub secret (if gh is authenticated)
sbx secret set github --command 'gh auth token'
# If you need workflow scope on the token run this first
gh auth refresh -h github.com -s workflow

# Codex OAuth
sbx secret set openai --oauth

# Claude OAuth
sbx secret set anthropic --oauth

# Set an environment variable on all sandboxes
sbx secret set-custom --env API_KEY --placeholder env-{rand}
# Scope it to a host domain
sbx secret set-custom --host api.example.com --env API_KEY --placeholder env-{rand}
# Set an environment variable on a specific sandbox
sbx secret set-custom --sandbox <SANDBOX_NAME> --env API_KEY --placeholder env-{rand}
```

### Create your first sandbox

First run is slower as it builds the kits and downloads the images.

```bash
# Uses .sbxenv.yaml config to create a mountless sandbox named `dev`
sbx env create --name dev

# Clone a repo during sandbox creation
# Optional: --env-arg ref=branch_tag_sha
sbx env create --name dev --env-arg repo=docker/docs

# Start and attach to the sandbox shell
sbx env run --name dev

# Open the TUI where you can view active sandboxes and network requests
sbx
```

Manage and stop sandboxes inside the TUI for ease of use

### T3 Code SSH Environment

Download the T3 Code app. https://t3.codes/

```bash
Settings > Environments > SSH

# The non-root user is agent@<SANDBOX_NAME>.sbx
agent@dev.sbx
```

### VS Code Remote SSH

Install the `Remote - SSH` VS Code extension. `ms-vscode-remote.remote-ssh`

```bash
# Sets up vscode remote on the sandbox the first time
ctrl/cmd + shift + P - "Remote SSH: Connect to Host..."

# Type the <SANDBOX_NAME>.sbx you wish to connect to
dev.sbx
```

## Additional Guidance

### Set up skills

```bash
# Import skills from common host directories. ex. ~/.agents/skills
sbx skills import

# Install skills from GitHub owner/repository
sbx skills add anthropics/skills --skill frontend-design --skill pdf
```

### MCP gateway

[`https://docs.docker.com/ai/sandboxes/mcp-gateway/`](https://docs.docker.com/ai/sandboxes/mcp-gateway/)

```bash
sbx mcp add neon --url https://mcp.neon.tech/mcp

sbx mcp add blender --command uv --args '--directory,"$HOME/blender_mcp/mcp",run,blender-mcp'
```

By default agents discover mcp servers they need dynamically.


### Set up git SSH signing

The `sbx/git-ssh-sign` kit passes your global `.gitconfig` name and email to the sandbox and sets up ssh signing so agents commits will be `Verified`.

```bash
# Generates an ssh key ~/.ssh/id_ed25519
ssh-keygen -t ed25519

# Start the ssh-agent in case it's not running
ssh-agent

# Load the identification file in the ssh agent
ssh-add ~/.ssh/id_ed25519

# Verify if the key is in the sandbox shell
ssh-add -L
```

Go to [GitHub SSH keys](https://github.com/settings/keys) and set up a Signing key using the public key `~/.ssh/id_ed25519.pub`

You might need to restart the daemon. `sbx daemon restart`

### Clone a repository from the host.

Clones the host repository in readonly mode at `/run/sandbox/source`.


```bash
cd repos/project

# ~/repos/project >
sbx env create --name project --clone
```

Working directory is the project's directory mapped to the sandbox.

```bash
# To fetch changes from the sandbox on the host
git fetch sandbox-<SANDBOX_NAME>
git log sandbox-<SANDBOX_NAME>/<branch>
git diff main..sandbox-<SANDBOX_NAME>/<BRANCH>

# Pull the branch to the host and push to origin
git checkout -b <BRANCH> sandbox-<SANDBOX_NAME>/<BRANCH>
git push -u origin <BRANCH>
gh pr create
```

Or just tell the agent to do it in the sandbox after setting up github credentials.


### Copy files between the host and the sandbox

```bash
# Copy a file from host to sandbox
sbx cp ~/agents/AGENTS.md <SANDBOX_NAME>:/home/agent/

# Copy a file from sandbox to host
sbx cp <SANDBOX_NAME>:/home/agent/output.log ~/sbx/

# Copy a directory
sbx cp ~/repos/project/ <SANDBOX_NAME>:/home/agent/workspace
```

### Sandbox Ports

```bash
# Publish a sandbox port the host to make it available on localhost
sbx port publish <SANDBOX_NAME> <HOST_PORT>:<SANDBOX_PORT>

# Close published ports
sbx port unpublish <SANDBOX_NAME> <SANDBOX_PORT>
```

### Sandbox Network Policy

```bash
# Global policy whitelist
sbx policy allow network api.example.com

# Whitelist a domain for a specific sandbox
sbx policy allow network --sandbox <SANDBOX_NAME> api.example.com
```

### Global AGENTS.md and CLAUDE.md

By default docker sandboxes add a bunch of context to the global agent contexts. The installed sandbox environment file comes with a `postCreate` command which runs `sbx-context.sh` after each sandbox creation and moves the default context to a `sbx_guidance_context.md` file in the home directory.

```md
<!-- AGENTS.md/CLAUDE.md -->
- **Docker Sandboxes Guidance** (`sbx`) — See only when needed `/home/agent/sbx_guidance_context.md`.
```

### Per Sandbox Persistent Data

If you tear down a sandbox and recreate it wth the same name. The following directories are preserved:

```bash
# Claude persisted data
~/.claude/projects
~/.claude/sessions
~/.claude/todos
~/.claude/shell-snapshots
~/.claude/statsig

# Codex persisted data
~/.codex/sessions
~/.codex/archived_sessions

# Antigravity persisted data
~/.gemini/antigravity-cli/brain

# T3 Code persisted data.
~/.t3/userdata
~/.t3/scratch
```


### Reset Everything

```bash
# Reset everything but preserve secrets
sbx reset --preserve-secrets

# Set up the default settings, policy and local ssh
sh sbx-setup
```
