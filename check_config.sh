#!/bin/bash

# Configuration Validator
# Validates JSON configuration files for the server setup system

CONFIG_FILE="${1:-server_config.json}"

echo "========================================="
echo "  Configuration Validator"
echo "========================================="
echo ""

# Check if file exists
if [ ! -f "$CONFIG_FILE" ]; then
    echo "Error: Configuration file '$CONFIG_FILE' not found."
    exit 1
fi

# Check if jq is installed
if ! command -v jq &> /dev/null; then
    echo "Error: jq is required but not installed."
    echo "Install it with: sudo apt-get install jq"
    exit 1
fi

echo "Validating: $CONFIG_FILE"
echo ""

# Validate JSON syntax
if ! jq empty "$CONFIG_FILE" 2>/dev/null; then
    echo "❌ Invalid JSON syntax"
    echo ""
    echo "Details:"
    jq empty "$CONFIG_FILE"
    exit 1
fi

echo "✓ JSON syntax is valid"
echo ""

# Check required fields
echo "Checking configuration..."
echo ""

# Server info
PROJECT_NAME=$(jq -r '.server_info.project_name // empty' "$CONFIG_FILE")
ENVIRONMENT=$(jq -r '.server_info.environment // empty' "$CONFIG_FILE")

if [ -n "$PROJECT_NAME" ]; then
    echo "✓ Project name: $PROJECT_NAME"
else
    echo "⚠ Warning: No project name specified"
fi

if [ -n "$ENVIRONMENT" ]; then
    echo "✓ Environment: $ENVIRONMENT"
else
    echo "⚠ Warning: No environment specified"
fi

echo ""

# Installation flags
echo "Installation Configuration:"
JAVA=$(jq -r '.installation.java // false' "$CONFIG_FILE")
MYSQL=$(jq -r '.installation.mysql // false' "$CONFIG_FILE")
TOMCAT=$(jq -r '.installation.tomcat // false' "$CONFIG_FILE")
SSL=$(jq -r '.installation.ssl // false' "$CONFIG_FILE")

echo "  Java:   $JAVA"
echo "  MySQL:  $MYSQL"
echo "  Tomcat: $TOMCAT"
echo "  SSL:    $SSL"
echo ""

# SSL Configuration
SSL_ENABLED=$(jq -r '.ssl_config.enabled // false' "$CONFIG_FILE")
if [ "$SSL_ENABLED" = "true" ]; then
    echo "SSL Configuration:"
    DOMAIN_COUNT=$(jq -r '.ssl_config.domains | length' "$CONFIG_FILE" 2>/dev/null || echo "0")

    if [ "$DOMAIN_COUNT" -gt 0 ]; then
        echo "  ✓ Found $DOMAIN_COUNT domain(s)"

        for ((i=0; i<$DOMAIN_COUNT; i++)); do
            DOMAIN=$(jq -r ".ssl_config.domains[$i].name" "$CONFIG_FILE")
            EMAIL=$(jq -r ".ssl_config.domains[$i].email" "$CONFIG_FILE")
            NOTIFICATIONS=$(jq -r ".ssl_config.domains[$i].renewal_email_notifications // false" "$CONFIG_FILE")

            echo ""
            echo "  Domain $((i+1)): $DOMAIN"
            echo "    Email: $EMAIL"
            echo "    Renewal notifications: $NOTIFICATIONS"

            # Validate domain format (basic check)
            if [[ ! "$DOMAIN" =~ \. ]]; then
                echo "    ⚠ Warning: Domain might be invalid"
            fi

            # Validate email format (basic check)
            if [[ ! "$EMAIL" =~ @.*\. ]]; then
                echo "    ⚠ Warning: Email format might be invalid"
            fi
        done
    else
        echo "  ⚠ Warning: SSL enabled but no domains configured"
    fi
    echo ""
fi

# Check for presets
PRESET_COUNT=$(jq -r '.presets | keys | length' "$CONFIG_FILE" 2>/dev/null || echo "0")
if [ "$PRESET_COUNT" -gt 0 ]; then
    echo "Available Presets:"
    jq -r '.presets | keys[]' "$CONFIG_FILE" | while read preset; do
        DESC=$(jq -r ".presets.${preset}.description // \"No description\"" "$CONFIG_FILE")
        echo "  - $preset: $DESC"
    done
    echo ""
fi

# Installation order
ORDER=$(jq -r '.installation_order[]' "$CONFIG_FILE" 2>/dev/null)
if [ -n "$ORDER" ]; then
    echo "Installation Order:"
    echo "$ORDER" | nl
    echo ""
else
    echo "ℹ Using default installation order"
    echo ""
fi

# Summary
echo "========================================="
echo "  Validation Summary"
echo "========================================="
echo ""
echo "✓ Configuration file is valid and ready to use"
echo ""
echo "To use this configuration, run:"
echo "  ./auto_deploy.sh --config $CONFIG_FILE"
echo ""
