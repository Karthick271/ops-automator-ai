#!/bin/bash
# SSL Certificate Setup using DNS Challenge
# This works even if DNS doesn't point to this server yet

DOMAIN="drivelocal.example.com"
EMAIL="team@example.com"

echo "=========================================="
echo "  SSL Setup using DNS Challenge Method"
echo "=========================================="
echo ""
echo "Domain: $DOMAIN"
echo "Email:  $EMAIL"
echo ""

# Install certbot if not present
if ! command -v certbot &>/dev/null; then
    echo "Installing Certbot..."
    sudo apt update
    sudo apt install -y certbot
fi

echo ""
echo "Starting DNS challenge..."
echo ""
echo "IMPORTANT: You will need to add a DNS TXT record manually"
echo "Certbot will tell you what record to add."
echo ""

# Run certbot with manual DNS challenge
sudo certbot certonly \
  --manual \
  --preferred-challenges dns \
  --email "$EMAIL" \
  --agree-tos \
  --no-eff-email \
  -d "$DOMAIN"

if [ $? -eq 0 ]; then
    echo ""
    echo "=========================================="
    echo "  SSL Certificate Obtained Successfully!"
    echo "=========================================="
    echo ""
    echo "Certificate location:"
    echo "  /etc/letsencrypt/live/$DOMAIN/"
    echo ""

    # Copy certificates to Tomcat
    CERT_DIR="/opt/tomcat/latest/conf"
    if [ -d "$CERT_DIR" ]; then
        echo "Setting up certificates for Tomcat..."
        # Note: Tomcat configuration will be done separately
        echo "Certificates ready at: /etc/letsencrypt/live/$DOMAIN/"
    fi
else
    echo ""
    echo "Failed to obtain certificate. Please check the error messages above."
    exit 1
fi
