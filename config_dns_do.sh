#!/bin/bash
# DigitalOcean DNS Setup Script
# Automatically creates DNS A records using DigitalOcean API

set -e

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

print_header() {
    echo ""
    echo "=========================================="
    echo "  $1"
    echo "=========================================="
    echo ""
}

print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

print_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

# Configuration
DO_API_KEY="YOUR_DIGITALOCEAN_API_TOKEN_HERE"
DOMAIN="example.com"
SUBDOMAIN="local"
IP_ADDRESS="1.2.3.4"
RECORD_TYPE="A"
TTL="3600"

print_header "DigitalOcean DNS Setup"

echo "Configuration:"
echo "  Domain: $SUBDOMAIN.$DOMAIN"
echo "  IP Address: $IP_ADDRESS"
echo "  Record Type: $RECORD_TYPE"
echo "  TTL: $TTL seconds"
echo ""

# Check if curl is installed
if ! command -v curl &>/dev/null; then
    print_error "curl is not installed"
    echo "Install it with: sudo apt-get install curl"
    exit 1
fi

# Check if jq is installed (for parsing JSON responses)
if ! command -v jq &>/dev/null; then
    print_info "jq not installed (optional, but recommended)"
    echo "Install it with: sudo apt-get install jq"
fi

# Step 1: Check if record already exists
print_info "Checking if DNS record already exists..."

EXISTING_RECORDS=$(curl -s -X GET \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $DO_API_KEY" \
  "https://api.digitalocean.com/v2/domains/$DOMAIN/records?type=$RECORD_TYPE&name=$SUBDOMAIN")

if echo "$EXISTING_RECORDS" | grep -q "\"name\":\"$SUBDOMAIN\""; then
    print_info "DNS record for $SUBDOMAIN.$DOMAIN already exists"

    # Get existing record ID and IP
    if command -v jq &>/dev/null; then
        RECORD_ID=$(echo "$EXISTING_RECORDS" | jq -r ".domain_records[] | select(.name==\"$SUBDOMAIN\") | .id")
        CURRENT_IP=$(echo "$EXISTING_RECORDS" | jq -r ".domain_records[] | select(.name==\"$SUBDOMAIN\") | .data")

        echo "  Current IP: $CURRENT_IP"
        echo "  New IP: $IP_ADDRESS"

        if [ "$CURRENT_IP" == "$IP_ADDRESS" ]; then
            print_success "DNS record already points to correct IP!"
            echo ""
            echo "DNS Record Details:"
            echo "  $SUBDOMAIN.$DOMAIN → $IP_ADDRESS"
            echo ""
            exit 0
        else
            echo ""
            read -p "Update existing record to new IP? (y/n): " UPDATE_CONFIRM
            if [[ $UPDATE_CONFIRM =~ ^[Yy]$ ]]; then
                # Update existing record
                print_info "Updating DNS record..."

                RESPONSE=$(curl -s -X PUT \
                  -H "Content-Type: application/json" \
                  -H "Authorization: Bearer $DO_API_KEY" \
                  -d "{\"data\":\"$IP_ADDRESS\"}" \
                  "https://api.digitalocean.com/v2/domains/$DOMAIN/records/$RECORD_ID")

                if echo "$RESPONSE" | grep -q "\"domain_record\""; then
                    print_success "DNS record updated successfully!"
                    echo ""
                    echo "Updated DNS Record:"
                    echo "  $SUBDOMAIN.$DOMAIN → $IP_ADDRESS"
                    echo ""
                else
                    print_error "Failed to update DNS record"
                    echo "Response: $RESPONSE"
                    exit 1
                fi
            else
                echo "Aborted."
                exit 0
            fi
        fi
    else
        echo ""
        echo "Install jq to manage existing records: sudo apt-get install jq"
        exit 0
    fi
else
    # Step 2: Create new DNS record
    print_info "Creating new DNS record..."

    RESPONSE=$(curl -s -X POST \
      -H "Content-Type: application/json" \
      -H "Authorization: Bearer $DO_API_KEY" \
      -d "{\"type\":\"$RECORD_TYPE\",\"name\":\"$SUBDOMAIN\",\"data\":\"$IP_ADDRESS\",\"ttl\":$TTL}" \
      "https://api.digitalocean.com/v2/domains/$DOMAIN/records")

    # Check if successful
    if echo "$RESPONSE" | grep -q "\"domain_record\""; then
        print_success "DNS record created successfully!"
        echo ""
        echo "New DNS Record:"
        echo "  $SUBDOMAIN.$DOMAIN → $IP_ADDRESS"
        echo ""

        # Show details if jq is available
        if command -v jq &>/dev/null; then
            RECORD_ID=$(echo "$RESPONSE" | jq -r '.domain_record.id')
            echo "Record ID: $RECORD_ID"
        fi
    else
        print_error "Failed to create DNS record"
        echo ""
        echo "Response from DigitalOcean:"
        echo "$RESPONSE" | jq '.' 2>/dev/null || echo "$RESPONSE"
        echo ""

        # Check for common errors
        if echo "$RESPONSE" | grep -q "unauthorized"; then
            print_error "API key is invalid or doesn't have permission"
        elif echo "$RESPONSE" | grep -q "not found"; then
            print_error "Domain $DOMAIN not found in your DigitalOcean account"
        fi
        exit 1
    fi
fi

# Step 3: Verify DNS propagation
echo ""
print_info "Waiting for DNS propagation (this may take a few minutes)..."
echo ""

for i in {1..5}; do
    sleep 2
    echo -n "Checking DNS... attempt $i/5: "

    DNS_RESULT=$(dig +short "$SUBDOMAIN.$DOMAIN" @8.8.8.8 2>/dev/null || echo "")

    if [ "$DNS_RESULT" == "$IP_ADDRESS" ]; then
        print_success "DNS is propagating! ($DNS_RESULT)"
        break
    else
        echo "Still propagating..."
    fi
done

echo ""
print_header "DNS Setup Complete!"

echo "DNS Record:"
echo "  Domain: $SUBDOMAIN.$DOMAIN"
echo "  IP: $IP_ADDRESS"
echo "  Type: $RECORD_TYPE"
echo "  TTL: $TTL seconds"
echo ""

echo "DNS Propagation:"
echo "  This may take 5-30 minutes to fully propagate globally"
echo ""

echo "Verify DNS:"
echo "  dig $SUBDOMAIN.$DOMAIN"
echo "  nslookup $SUBDOMAIN.$DOMAIN"
echo "  ping $SUBDOMAIN.$DOMAIN"
echo ""

echo "Next Steps:"
echo "  1. Wait for DNS propagation (5-30 minutes)"
echo "  2. Add SSH key: ./add_ssh_key_to_dev.sh"
echo "  3. Deploy: ./deploy_remote_wrapper.sh --install-all"
echo ""
