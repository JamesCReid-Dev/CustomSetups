#!/usr/bin/env fish

# setup_deploy.sh - Configure this machine to accept deployments from GitHub Actions
#
# This script sets up:
#   1. A deploy SSH key pair (if one doesn't already exist)
#   2. SSH config to accept connections from the deploy key
#   3. Prints instructions for setting GitHub secrets

set -f deploy_key_dir "$HOME/.ssh"
set -f deploy_key_file "$deploy_key_dir/deploy_key"
set -f deploy_key_pub "$deploy_key_dir/deploy_key.pub"
set -f authorized_keys_file "$deploy_key_dir/authorized_keys"
set -f deploy_user_key_dir "$HOME/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/Functions/.deploy-secrets"

echo "============================================"
echo "  GitHub Actions Deploy Setup"
echo "============================================"
echo ""

# Step 1: Generate deploy key if it doesn't exist
if not test -f "$deploy_key_file"
    echo "[1/4] Generating SSH deploy key..."
    ssh-keygen -t ed25519 -f "$deploy_key_file" -N "" -C "github-actions-deploy"
    echo "      Key generated: $deploy_key_file"
else
    echo "[1/4] SSH deploy key already exists: $deploy_key_file"
end

# Step 2: Add public key to authorized_keys
if not test -f "$authorized_keys_file"
    touch "$authorized_keys_file"
    chmod 600 "$authorized_keys_file"
    echo "# GitHub Actions deploy key" >> "$authorized_keys_file"
end

if grep -q "github-actions-deploy" "$authorized_keys_file" 2>/dev/null
    echo "[2/4] Deploy key already in authorized_keys"
else
    echo "[2/4] Adding deploy public key to authorized_keys..."
    cat "$deploy_key_pub" >> "$authorized_keys_file"
    echo "      Key added."
end

# Step 3: Save deploy key to project secrets directory
mkdir -p "$deploy_user_key_dir"
cp "$deploy_key_file" "$deploy_user_key_dir/"
chmod 600 "$deploy_user_key_dir/"*
echo "[3/4] Deploy key saved to: $deploy_user_key_dir/"

# Step 4: Print instructions
echo "[4/4] GitHub Secrets Setup Instructions"
echo ""
echo "Go to your GitHub repo settings:"
echo "  https://github.com/JamesCReid-Dev/CustomSetups/settings/secrets/actions"
echo ""
echo "Add the following repository secrets:"
echo ""

# Get the machine's network address
set -f hostname (hostname)
set -f local_ip ""
set -f ip_output (ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null)
if test -n "$ip_output"
    set local_ip "$ip_output"
end

echo "  SSH_DEPLOY_KEY   = Copy the contents of:"
echo "                     $deploy_key_file"
echo ""
echo "  HOST             = $hostname"
if test -n "$local_ip"
    echo "                     (or IP: $local_ip)"
end
echo ""
echo "  SSH_PORT         = 22  (change if using cloudflared tunnel: 443)"
echo ""
echo "  REMOTE_USER      = $USER"
echo ""
echo "  REMOTE_PATH      = /Users/$USER/SW_PROD/Projects/CustomSetups"
echo ""
echo "============================================"
echo "  IMPORTANT: Network Configuration"
echo "============================================"
echo ""
echo "GitHub Actions runners are in the cloud and cannot"
echo "initiate SSH connections to your local machine."
echo "You need ONE of the following:"
echo ""
echo "  Option A: Port forwarding"
echo "    Forward port 22 (or your SSH_PORT) on your router"
echo "    to this machine. Use your public IP as HOST."
echo ""
echo "  Option B: Cloudflare Tunnel (recommended)"
echo "    1. Install cloudflared: brew install cloudflare/cloudflare/cloudflared"
echo "    2. Run: cloudflared tunnel --url ssh://localhost:22"
echo "    3. Set HOST to the tunnel URL (e.g., ssh://your-tunnel.trycloudflare.com)"
echo "    4. Set SSH_PORT to 443"
echo ""
echo "  Option C: Self-hosted runner"
echo "    Run a GitHub Actions self-hosted runner on this machine."
echo "    See: https://docs.github.com/actions/hosting-your-own-runners"
echo ""
echo "============================================"
echo "  Done! Push to main to trigger a deploy."
echo "============================================"
