#!/bin/bash

# ============================================
# SSL AUTO-RENEWAL CONFIGURATION SCRIPT
# ============================================
# Sets up automatic SSL certificate renewal with deploy hooks
# Usage:
#   ./run_ssl_renew.sh                    # Uses ssl_config.env
#   ./run_ssl_renew.sh domain.com         # Override domain

set -e

BASE_DIR=$(pwd)
CONFIG_FILE="$BASE_DIR/ssl_config.env"
STATIC_PATH="$BASE_DIR/static"
DEPLOY_HOOK_PATH="/usr/local/bin/restart_tomcat_after_ssl.sh"
SOURCE_DEPLOY_SCRIPT="$STATIC_PATH/restart_tomcat_after_ssl.sh"
CERTBOT_RENEWAL_PATH="/etc/letsencrypt/renewal/"

# ============================================
# LOAD CONFIGURATION
# ============================================
if [ -f "$CONFIG_FILE" ]; then
    echo "✓ Loading configuration from: $CONFIG_FILE"
    source "$CONFIG_FILE"
fi

# Use argument or config file or hostname
if [ -n "$1" ]; then
    DOMAIN="$1"
elif [ -z "$DOMAIN" ]; then
    DOMAIN=$(hostname)
fi

# Clean domain name
DOMAIN=$(echo "$DOMAIN" | tr -cd '[:alnum:].-')

# Ensure .example.com suffix
if [[ "$DOMAIN" != *.example.com ]]; then
    DOMAIN="$DOMAIN.example.com"
fi

echo ""
echo "=========================================="
echo "    SSL AUTO-RENEWAL SETUP - $DOMAIN"
echo "=========================================="
echo ""

# ============================================
# SETUP DEPLOY HOOK SCRIPT
# ============================================
echo "[1/3] Setting up deploy hook script..."

# Check if deploy script exists at target location
if [ ! -f "$DEPLOY_HOOK_PATH" ]; then
    echo "  → Deploy script not found at $DEPLOY_HOOK_PATH"

    # Check if source deploy script exists
    if [ -f "$SOURCE_DEPLOY_SCRIPT" ]; then
        echo "  → Copying deploy script from $SOURCE_DEPLOY_SCRIPT"
        sudo cp "$SOURCE_DEPLOY_SCRIPT" "$DEPLOY_HOOK_PATH"
        echo "  ✓ Deploy script copied successfully"
    else
        echo "  ✗ Error: Source deploy script not found at $SOURCE_DEPLOY_SCRIPT"
        exit 1
    fi
else
    echo "  ✓ Deploy script already exists at $DEPLOY_HOOK_PATH"
fi

# Ensure the deploy script is executable
sudo chmod +x "$DEPLOY_HOOK_PATH"
echo "  ✓ Deploy script is executable"

# ============================================
# CONFIGURE CERTBOT RENEWAL
# ============================================
echo ""
echo "[2/3] Configuring Certbot renewal..."

CONFIG_FILE_CERT="$CERTBOT_RENEWAL_PATH${DOMAIN}.conf"

if [ -f "$CONFIG_FILE_CERT" ]; then
    if grep -q "deploy_hook" "$CONFIG_FILE_CERT"; then
        echo "  ✓ Deploy hook already configured in $CONFIG_FILE_CERT"
    else
        echo "  → Adding deploy hook to $CONFIG_FILE_CERT"
        echo "deploy_hook = $DEPLOY_HOOK_PATH" | sudo tee -a "$CONFIG_FILE_CERT" > /dev/null
        echo "  ✓ Deploy hook added successfully"
    fi
else
    echo "  ⚠ Warning: No configuration file found for domain: $DOMAIN"
    echo "     Certificate may not exist yet. Run ssl_certbot_config.sh first."
fi

# ============================================
# SETUP CRON JOB
# ============================================
echo ""
echo "[3/3] Setting up cron job for auto-renewal..."

# Check if cron job already exists
if sudo crontab -l 2>/dev/null | grep -q "certbot renew"; then
    echo "  ✓ Certbot renewal already scheduled in cron"
    echo ""
    echo "  Current cron schedule:"
    sudo crontab -l 2>/dev/null | grep "certbot renew" | sed 's/^/    /'
else
    echo "  → Adding Certbot renewal to cron (runs twice daily)"
    (sudo crontab -l 2>/dev/null; echo "0 2,14 * * * certbot renew --quiet --deploy-hook $DEPLOY_HOOK_PATH") | sudo crontab -
    echo "  ✓ Cron job added: Runs at 2:00 AM and 2:00 PM daily"
fi

# ============================================
# VERIFICATION
# ============================================
echo ""
echo "=========================================="
echo "         SETUP COMPLETED"
echo "=========================================="
echo ""
echo "Configuration Summary:"
echo "  Domain:              $DOMAIN"
echo "  Deploy Hook:         $DEPLOY_HOOK_PATH"
echo "  Renewal Config:      $CONFIG_FILE_CERT"
echo ""
echo "Testing:"
echo "  Dry run renewal:     sudo certbot renew --dry-run"
echo "  Manual renewal:      sudo certbot renew --force-renewal"
echo "  Check certificates:  sudo certbot certificates"
echo ""
echo "Auto-renewal is now configured and will run automatically!"
echo ""
