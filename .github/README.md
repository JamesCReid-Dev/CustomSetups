# GitHub Actions — Deploy to Local Workstation

## Overview

When changes are pushed to `main`, this workflow automatically deploys the project
to your local workstation at `/Users/jcreid/SW_PROD/Projects/CustomSetups`
using rsync over SSH.

## Workflow

See `.github/workflows/deploy.yml`.

Triggered by:
- **Push to `main`** — automatic deployment
- **Manual dispatch** — trigger from the Actions tab

## How It Works

The workflow runs on GitHub's `ubuntu-latest` runner:

1. **Checkout** — checks out the repo
2. **SSH setup** — writes the deploy key to `~/.ssh/deploy_key`
3. **known_hosts** — adds the remote host fingerprint
4. **Create directory** — ensures `REMOTE_PATH` exists on the target machine
5. **rsync** — syncs files via `rsync -avz --delete` over SSH

Files excluded from deploy: `.git/`, `.github/`, `.idea/`, `.DS_Store`, `.gitignore`.

## Prerequisites

### 1. Run the setup script

```fish
fish .github/scripts/setup_deploy.sh
```

This generates an SSH deploy key and prints instructions for configuring GitHub secrets.

### 2. Configure GitHub Secrets

Go to: **https://github.com/JamesCReid-Dev/CustomSetups/settings/secrets/actions**

Add these repository secrets:

| Secret | Value |
|--------|-------|
| `SSH_DEPLOY_KEY` | Contents of `~/.ssh/deploy_key` (the private key) |
| `HOST` | Your machine's hostname or public IP |
| `SSH_PORT` | `22` (change if using cloudflared tunnel: `443`) |
| `REMOTE_USER` | Your macOS username (e.g., `jcreid`) |
| `REMOTE_PATH` | `/Users/jcreid/SW_PROD/Projects/CustomSetups` |

### 3. Network Configuration

The GitHub Actions runner is a cloud VM — it **cannot** initiate SSH to your local
machine without network access. You must choose one approach:

#### Option A: Router Port Forwarding

1. Find your public IP: visit [https://whatismyipaddress.com/](https://whatismyipaddress.com/)
2. Set `HOST` to that public IP
3. Forward port 22 (or your `SSH_PORT`) on your router to your Mac's local IP
4. Ensure your Mac's firewall allows incoming SSH connections
   (**System Settings → General → Network → Options → Allow incoming connections**)

> ⚠️ **Warning**: Exposing SSH directly to the internet carries risk. Use a non-standard
> port and strong keys. Consider Option B for better security.

#### Option B: Cloudflare Tunnel (Recommended)

Creates a secure outbound tunnel from your machine to the internet. No port forwarding needed.

1. Install cloudflared:
   ```fish
   brew install cloudflare/cloudflare/cloudflared
   ```

2. Start the tunnel (keep this running on your Mac):
   ```fish
   cloudflared tunnel --url ssh://localhost:22
   ```

3. Note the tunnel URL (e.g., `https://bright-mare-summer-cave.trycloudflare.com`)
   Convert it to an SSH URL: `ssh://bright-mare-summer-cave.trycloudflare.com`

4. Set secrets:
   - `HOST` = `bright-mare-summer-cave.trycloudflare.com` (without `ssh://` or `https://`)
   - `SSH_PORT` = `443`

5. Start the tunnel as a background service (so it survives restarts):
   ```fish
   # Create a launch daemon
   cat > ~/Library/LaunchAgents/com.cloudflare.tunnel.plist << 'EOF'
   <?xml version="1.0" encoding="UTF-8"?>
   <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
   <plist version="1.0">
   <dict>
       <key>Label</key>
       <string>com.cloudflare.tunnel</string>
       <key>ProgramArguments</key>
       <array>
           <string>/opt/homebrew/bin/cloudflared</string>
           <string>tunnel</string>
           <string>--url</string>
           <string>ssh://localhost:22</string>
       </array>
       <key>RunAtLoad</key>
       <true/>
       <key>KeepAlive</key>
       <true/>
       <key>StandardOutPath</key>
       <string>/tmp/cloudflared-tunnel.log</string>
       <key>StandardErrorPath</key>
       <string>/tmp/cloudflared-tunnel.log</string>
   </dict>
   </plist>
   EOF
   launchctl load ~/Library/LaunchAgents/com.cloudflare.tunnel.plist
   ```

#### Option C: Self-Hosted Runner

Run a GitHub Actions runner directly on your Mac. The runner polls GitHub for jobs
and executes them locally. No network exposure needed.

1. Go to your repo settings: **https://github.com/JamesCReid-Dev/CustomSetups/settings/actions**
2. Click **New self-hosted runner** under "Actions"
3. Follow the setup instructions for macOS
4. Run the runner as a background service

With a self-hosted runner, the deploy workflow simplifies to a simple `cp` — no SSH needed.

## Manual Trigger

You can trigger a deploy manually from the GitHub Actions tab:

1. Go to **https://github.com/JamesCReid-Dev/CustomSetups/actions**
2. Click **"Deploy to Local Workstation"** workflow
3. Click **"Run workflow"** → green button

## Troubleshooting

### "Connection timed out"

Your machine is not reachable from the internet. Check:
- Port forwarding is configured correctly
- Cloudflare tunnel is running
- Router/firewall isn't blocking the connection

### "Permission denied (publickey)"

- Verify `SSH_DEPLOY_KEY` contains the correct private key
- Ensure the public key is in `~/.ssh/authorized_keys`
- Check key permissions: `chmod 600 ~/.ssh/deploy_key`

### "rsync: connection failed"

- Verify `HOST` and `SSH_PORT` are correct
- Test connectivity manually: `ssh -i ~/.ssh/deploy_key -p PORT user@HOST`

### Deployment didn't run

- Check the Actions tab for error logs
- Verify the push was to the `main` branch
- Ensure all required secrets are set
