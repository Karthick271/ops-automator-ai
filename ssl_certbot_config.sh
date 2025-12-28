#!/bin/bash

# ============================================
# SSL CERTBOT CONFIGURATION SCRIPT
# ============================================
# Usage:
#   ./ssl_certbot_config.sh                    # Normal mode (uses ssl_config.env)
#   ./ssl_certbot_config.sh --dry-run          # Dry run mode (verify only)
#   ./ssl_certbot_config.sh domain.com         # Override domain
#   ./ssl_certbot_config.sh domain.com --dry-run

set -e

BASE_DIR=$(pwd)
CONFIG_FILE="$BASE_DIR/ssl_config.env"
DRY_RUN=false
DOMAIN_OVERRIDE=""

# ============================================
# PARSE ARGUMENTS
# ============================================
for arg in "$@"; do
    case $arg in
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        *)
            if [[ ! "$arg" =~ ^-- ]]; then
                DOMAIN_OVERRIDE="$arg"
            fi
            shift
            ;;
    esac
done

# ============================================
# LOAD CONFIGURATION
# ============================================
if [ -f "$CONFIG_FILE" ]; then
    echo "✓ Loading configuration from: $CONFIG_FILE"
    source "$CONFIG_FILE"
else
    echo "⚠ Configuration file not found: $CONFIG_FILE"
    echo "  Using default values..."
fi

# Use override or config file or hostname
if [ -n "$DOMAIN_OVERRIDE" ]; then
    DOMAIN="$DOMAIN_OVERRIDE"
elif [ -z "$DOMAIN" ]; then
    DOMAIN=$(hostname)
fi

# Clean domain name
DOMAIN=$(echo "$DOMAIN" | tr -cd '[:alnum:].-')

# Ensure .example.com suffix
if [[ "$DOMAIN" != *.example.com ]]; then
    DOMAIN="$DOMAIN.example.com"
fi

# Set defaults if not in config
EMAIL=${EMAIL:-"admin@example.com"}
CERT_DIR=${CERT_DIR:-"/opt/tomcat/latest/conf"}

# ============================================
# DRY RUN MODE
# ============================================
if [ "$DRY_RUN" = true ]; then
    echo ""
    echo "=========================================="
    echo "         DRY RUN MODE - VERIFICATION"
    echo "=========================================="
    echo ""
    echo "Configuration Summary:"
    echo "  Domain:              $DOMAIN"
    echo "  Email:               $EMAIL"
    echo "  Certificate Dir:     $CERT_DIR"
    echo "  Config File:         $CONFIG_FILE"
    echo ""
    echo "Dependencies Check:"

    # Check certbot
    if command -v certbot &>/dev/null; then
        echo "  ✓ Certbot:           Installed ($(certbot --version 2>&1 | head -n1))"
    else
        echo "  ✗ Certbot:           NOT INSTALLED (will be installed)"
    fi

    # Check APR libraries
    if dpkg -l | grep -q libapr1; then
        echo "  ✓ APR Libraries:     Installed"
    else
        echo "  ✗ APR Libraries:     NOT INSTALLED (will be installed)"
    fi

    # Check Tomcat Native
    if dpkg -l | grep -q libtcnative-1; then
        echo "  ✓ Tomcat Native:     Installed"
    else
        echo "  ✗ Tomcat Native:     NOT INSTALLED (will be installed)"
    fi

    # Check certificate directory
    if [ -d "$CERT_DIR" ]; then
        echo "  ✓ Cert Directory:    Exists"
    else
        echo "  ⚠ Cert Directory:    NOT FOUND (needs to be created)"
    fi

    # Check if certificate already exists
    if [ -d "/etc/letsencrypt/live/$DOMAIN" ]; then
        echo "  ✓ SSL Certificate:   Already exists for $DOMAIN"
        CERT_EXPIRY=$(sudo certbot certificates 2>/dev/null | grep -A1 "$DOMAIN" | grep "Expiry Date" | awk -F': ' '{print $2}')
        if [ -n "$CERT_EXPIRY" ]; then
            echo "  └─ Expiry:           $CERT_EXPIRY"
        fi
    else
        echo "  ○ SSL Certificate:   Will be created for $DOMAIN"
    fi

    echo ""
    echo "Next Steps:"
    echo "  1. Install/verify dependencies (certbot, APR, Tomcat Native)"
    echo "  2. Generate SSL certificate for: $DOMAIN"
    echo "  3. Copy certificates to: $CERT_DIR"
    echo "  4. Setup auto-renewal with cron"
    echo ""
    echo "To proceed with actual installation, run:"
    echo "  bash $0"
    echo ""
    exit 0
fi

# ============================================
# ACTUAL INSTALLATION
# ============================================
echo ""
echo "=========================================="
echo "    SSL CERTIFICATE SETUP - $DOMAIN"
echo "=========================================="
echo ""

# Install Certbot
echo "[1/4] Checking Certbot installation..."
if ! command -v certbot &>/dev/null; then
    echo "  → Installing Certbot..."
    sudo apt update
    sudo apt install -y certbot
    echo "  ✓ Certbot installed successfully"
else
    echo "  ✓ Certbot is already installed"
fi

# Install APR libraries
echo ""
echo "[2/4] Checking APR libraries..."
if ! dpkg -l | grep -q libapr1; then
    echo "  → Installing APR libraries..."
    sudo apt-get install -y libapr1 libapr1-dev
    echo "  ✓ APR libraries installed successfully"
else
    echo "  ✓ APR libraries are already installed"
fi

# Install Tomcat Native
echo ""
echo "[3/4] Checking Tomcat Native library..."
if ! dpkg -l | grep -q libtcnative-1; then
    echo "  → Installing Tomcat Native library..."
    sudo apt-get install -y libtcnative-1
    echo "  ✓ Tomcat Native library installed successfully"
else
    echo "  ✓ Tomcat Native library is already installed"
fi

# Mark libapr1 as auto-installed
sudo apt-mark auto libapr1 2>/dev/null || true

# Generate SSL certificates
echo ""
echo "[4/4] Generating SSL certificate..."
if [ -z "$DOMAIN" ]; then
    echo "✗ Error: Domain is empty. Cannot proceed."
    exit 1
fi

echo "  → Domain: $DOMAIN"
echo "  → Email:  $EMAIL"
echo ""

# Check if certificate already exists
if [ -d "/etc/letsencrypt/live/$DOMAIN" ]; then
    echo "  ⚠ Certificate already exists for $DOMAIN"
    read -p "  Do you want to renew it? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        sudo certbot certonly --standalone -d "$DOMAIN" --email "$EMAIL" --agree-tos --force-renewal
    else
        echo "  → Skipping certificate generation"
    fi
else
    sudo certbot certonly --standalone -d "$DOMAIN" --email "$EMAIL" --agree-tos
fi

echo ""
echo "✓ SSL certificate setup completed successfully!"
echo ""
echo "Certificate details:"
sudo certbot certificates | grep -A5 "$DOMAIN" || true

echo ""
echo "Next: Setting up auto-renewal..."
bash run_ssl_renew.sh "$DOMAIN"

echo ""
echo "=========================================="
echo "         SETUP COMPLETED"
echo "=========================================="