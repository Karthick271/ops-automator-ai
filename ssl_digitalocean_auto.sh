#!/bin/bash
# Automated SSL Setup using DigitalOcean DNS API
# This works without updating DNS A records manually

set -e

DOMAIN="drivelocal.example.com"
EMAIL="team@example.com"
DO_TOKEN_FILE="/root/.secrets/digitalocean_token"

echo "=========================================="
echo "  SSL Setup with DigitalOcean DNS API"
echo "=========================================="
echo ""

# Check if token file exists
if [ ! -f "$DO_TOKEN_FILE" ]; then
    echo "DigitalOcean API token not found!"
    echo ""
    echo "Please create the token file:"
    echo "  1. Get your API token from: https://cloud.digitalocean.com/account/api/tokens"
    echo "  2. Run these commands:"
    echo ""
    echo "     sudo mkdir -p /root/.secrets"
    echo "     sudo chmod 700 /root/.secrets"
    echo "     echo 'dns_digitalocean_token = YOUR_TOKEN_HERE' | sudo tee $DO_TOKEN_FILE"
    echo "     sudo chmod 600 $DO_TOKEN_FILE"
    echo ""
    exit 1
fi

echo "✓ DigitalOcean API token found"
echo ""

# Install certbot and DigitalOcean plugin
echo "[1/3] Installing Certbot with DigitalOcean DNS plugin..."
if ! command -v certbot &>/dev/null || ! python3 -c "import certbot_dns_digitalocean" 2>/dev/null; then
    sudo apt update
    sudo apt install -y certbot python3-certbot-dns-digitalocean
    echo "✓ Certbot and DigitalOcean plugin installed"
else
    echo "✓ Already installed"
fi

# Install APR and Tomcat Native (for Tomcat SSL)
echo ""
echo "[2/3] Installing Tomcat SSL dependencies..."
if ! dpkg -l | grep -q libtcnative-1; then
    sudo apt-get install -y libapr1 libapr1-dev libtcnative-1
    echo "✓ Tomcat Native libraries installed"
else
    echo "✓ Already installed"
fi

# Generate SSL certificate using DigitalOcean DNS
echo ""
echo "[3/3] Obtaining SSL certificate for $DOMAIN..."
echo "  Using DigitalOcean DNS API for verification"
echo ""

sudo certbot certonly \
  --dns-digitalocean \
  --dns-digitalocean-credentials "$DO_TOKEN_FILE" \
  --dns-digitalocean-propagation-seconds 30 \
  --email "$EMAIL" \
  --agree-tos \
  --no-eff-email \
  -d "$DOMAIN" \
  --non-interactive

if [ $? -eq 0 ]; then
    echo ""
    echo "=========================================="
    echo "  ✓ SSL Certificate Obtained Successfully!"
    echo "=========================================="
    echo ""
    echo "Certificate location:"
    sudo certbot certificates | grep -A5 "$DOMAIN"
    echo ""
    echo "Next steps:"
    echo "  1. Configure Tomcat to use the certificates"
    echo "  2. Setup auto-renewal cron job"
    echo ""

    # Setup auto-renewal
    echo "Setting up auto-renewal..."
    bash run_ssl_renew.sh "$DOMAIN"
else
    echo ""
    echo "✗ Failed to obtain certificate"
    exit 1
fi
