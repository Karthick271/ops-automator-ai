#!/bin/bash
set -e
# set -x

# =============================================================================
# Flexible Server Setup Script
# Supports JSON configuration for multi-client, multi-domain deployments
# =============================================================================

CONFIG_FILE="server_config.json"
USE_PRESET=""

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --config)
            CONFIG_FILE="$2"
            shift 2
            ;;
        --preset)
            USE_PRESET="$2"
            shift 2
            ;;
        --help)
            echo "Usage: $0 [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  --config FILE    Use specified JSON config file (default: server_config.json)"
            echo "  --preset NAME    Use a preset configuration (full_stack, web_server_only, database_only, minimal)"
            echo "  --help           Show this help message"
            echo ""
            echo "Examples:"
            echo "  $0                                    # Use default config"
            echo "  $0 --preset full_stack                # Use full stack preset"
            echo "  $0 --config my_server.json            # Use custom config file"
            echo "  $0 --config client1.json --preset minimal"
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            echo "Use --help for usage information"
            exit 1
            ;;
    esac
done

# Check if jq is installed
if ! command -v jq &> /dev/null; then
    echo "Error: jq is required but not installed."
    echo "Install it with: sudo apt-get install jq"
    exit 1
fi

# Check if config file exists
if [ ! -f "$CONFIG_FILE" ]; then
    echo "Error: Configuration file '$CONFIG_FILE' not found."
    echo "Please create a configuration file or use --config to specify a different file."
    exit 1
fi

echo "========================================="
echo "  Flexible Server Setup Script"
echo "========================================="
echo "Configuration file: $CONFIG_FILE"

# Load configuration
ops_load_config() {
    local key="$1"
    local default="${2:-false}"

    # If using a preset, try to get value from preset first
    if [ -n "$USE_PRESET" ]; then
        local preset_value=$(jq -r ".presets.${USE_PRESET}.${key} // empty" "$CONFIG_FILE" 2>/dev/null)
        if [ -n "$preset_value" ] && [ "$preset_value" != "null" ]; then
            echo "$preset_value"
            return
        fi
    fi

    # Fall back to main configuration
    local value=$(jq -r ".${key} // empty" "$CONFIG_FILE" 2>/dev/null)
    if [ -n "$value" ] && [ "$value" != "null" ]; then
        echo "$value"
    else
        echo "$default"
    fi
}

# Display preset info if used
if [ -n "$USE_PRESET" ]; then
    PRESET_DESC=$(jq -r ".presets.${USE_PRESET}.description // \"Unknown preset\"" "$CONFIG_FILE")
    echo "Using preset: $USE_PRESET"
    echo "Description: $PRESET_DESC"
    echo ""
fi

# Load installation flags
INSTALL_SETUP_UTILS=$(ops_load_config "installation.setup_utils")
INSTALL_SYSTEM_ALIASES=$(ops_load_config "installation.system_aliases")
JAVA=$(ops_load_config "installation.java")
MYSQL=$(ops_load_config "installation.mysql")
MYSQL_PASSWD_SETUP=$(ops_load_config "installation.mysql_password_setup")
TOMCAT=$(ops_load_config "installation.tomcat")
MV_TOMCAT_LIB_JARS=$(ops_load_config "installation.tomcat_lib_jars")
SSL=$(ops_load_config "installation.ssl")
SSL_RENEWAL=$(ops_load_config "installation.ssl_renewal")

# Load monitoring flags
TOMCAT_MONITOR=$(ops_load_config "monitoring.tomcat_monitor")
MYSQL_MONITOR=$(ops_load_config "monitoring.mysql_monitor")

# Display what will be installed
echo "Installation Plan:"
echo "  Setup Utils:           $INSTALL_SETUP_UTILS"
echo "  System Aliases:        $INSTALL_SYSTEM_ALIASES"
echo "  Java:                  $JAVA"
echo "  MySQL:                 $MYSQL"
echo "  MySQL Password Setup:  $MYSQL_PASSWD_SETUP"
echo "  MySQL Monitor:         $MYSQL_MONITOR"
echo "  Tomcat:                $TOMCAT"
echo "  Tomcat JAR Migration:  $MV_TOMCAT_LIB_JARS"
echo "  Tomcat Monitor:        $TOMCAT_MONITOR"
echo "  SSL:                   $SSL"
echo "  SSL Renewal:           $SSL_RENEWAL"
echo "========================================="
echo ""

# Ask for confirmation
read -p "Proceed with this installation? (y/n): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Installation cancelled."
    exit 0
fi

echo "Starting the server setup process..."

# Grant execution permissions
chmod +x ops_install_utils.sh 2>/dev/null || true
chmod +x system_aliases.sh 2>/dev/null || true

# Function to check the success of the previous command
ops_check_success() {
    if [ $? -ne 0 ]; then
        echo "Error: $1 failed. Exiting."
        exit 1
    fi
}

# =============================================================================
# Installation Functions
# =============================================================================

ops_install_utils() {
    if [ "$INSTALL_SETUP_UTILS" = true ]; then
        echo "Installing ops_install_utils.sh..."
        bash ops_install_utils.sh
        ops_check_success "Setup utilities installation"
    else
        echo "Skipping ops_install_utils.sh"
    fi
}

ops_install_aliases() {
    if [ "$INSTALL_SYSTEM_ALIASES" = true ]; then
        echo "Installing system_aliases.sh..."
        bash system_aliases.sh
        ops_check_success "System aliases installation"
    else
        echo "Skipping system_aliases.sh"
    fi
}

ops_install_java() {
    if [ "$JAVA" = true ]; then
        echo "Installing Java 17..."
        bash install_java_17.sh
        ops_check_success "Java 17 installation"
    else
        echo "Java 17 installation skipped."
    fi
}

ops_install_mysql() {
    if [ "$MYSQL" = true ]; then
        echo "Installing MySQL 8..."
        MYSQL=true MYSQL_PASSWD_SETUP=false bash install_mysql_8.sh
        ops_check_success "MySQL installation"
    else
        echo "MySQL installation skipped."
    fi
}

ops_config_mysql_pwd() {
    if [ "$MYSQL_PASSWD_SETUP" = true ]; then
        echo "Setting up MySQL password..."
        MYSQL=false MYSQL_PASSWD_SETUP=true bash install_mysql_8.sh
        ops_check_success "MySQL password setup"
    else
        echo "MySQL password setup skipped."
    fi
}

ops_install_mysql_mon() {
    if [ "$MYSQL_MONITOR" = true ]; then
        echo "Installing MySQL monitor..."
        bash systemd-monitor.sh 2
        ops_check_success "MySQL monitor installation"
    else
        echo "MySQL monitor installation skipped."
    fi
}

ops_install_tomcat() {
    # Source the Tomcat installation script
    source install_tomcat_9.sh

    if [ "${TOMCAT:-false}" = true ]; then
        echo "Installing Tomcat..."
        ops_install_tomcat
        ops_check_success "Tomcat installation"
    else
        echo "Tomcat installation skipped."
    fi
}

ops_migrate_tomcat_jars() {
    if [ "${MV_TOMCAT_LIB_JARS:-false}" = true ]; then
        echo "Moving JARs to Tomcat lib..."
        move_jars_to_tomcat_lib
        ops_check_success "Tomcat JARs migration"
    else
        echo "Tomcat JARs migration skipped."
    fi
}

ops_install_tomcat_mon() {
    if [ "$TOMCAT_MONITOR" = true ]; then
        echo "Installing Tomcat monitor..."
        bash systemd-monitor.sh 1
        ops_check_success "Tomcat monitor installation"
    else
        echo "Tomcat monitor installation skipped."
    fi
}

ops_install_ssl() {
    if [ "$SSL" = true ]; then
        echo "Installing SSL certificates..."

        # Check if using JSON config for SSL
        SSL_ENABLED=$(jq -r '.ssl_config.enabled // false' "$CONFIG_FILE")

        if [ "$SSL_ENABLED" = true ]; then
            echo "  → Using SSL configuration from $CONFIG_FILE"

            # Export SSL configuration for ssl_certbot_config.sh to use
            export SSL_CONFIG_FILE="$CONFIG_FILE"

            # Process each domain from JSON
            DOMAIN_COUNT=$(jq -r '.ssl_config.domains | length' "$CONFIG_FILE")
            echo "  → Found $DOMAIN_COUNT domain(s) to configure"

            for ((i=0; i<$DOMAIN_COUNT; i++)); do
                DOMAIN=$(jq -r ".ssl_config.domains[$i].name" "$CONFIG_FILE")
                EMAIL=$(jq -r ".ssl_config.domains[$i].email" "$CONFIG_FILE")
                echo "  → Processing domain: $DOMAIN (email: $EMAIL)"

                # Export for ssl_certbot_config.sh
                export DOMAIN="$DOMAIN"
                export EMAIL="$EMAIL"

                bash ssl_certbot_config.sh
                ops_check_success "SSL setup for $DOMAIN"
            done
        else
            # Fall back to ssl_config.env
            echo "  → Configuration will be loaded from ssl_config.env"
            bash ssl_certbot_config.sh
            ops_check_success "SSL setup"
        fi
    else
        echo "SSL setup skipped."
    fi
}

ops_install_ssl_renew() {
    if [ "$SSL_RENEWAL" = true ]; then
        echo "Setting up SSL auto-renewal..."

        # Check if using JSON config
        SSL_ENABLED=$(jq -r '.ssl_config.enabled // false' "$CONFIG_FILE")

        if [ "$SSL_ENABLED" = true ]; then
            echo "  → Using SSL renewal configuration from $CONFIG_FILE"

            # Export config file for run_ssl_renew.sh
            export SSL_CONFIG_FILE="$CONFIG_FILE"

            # Check email notification preference for each domain
            DOMAIN_COUNT=$(jq -r '.ssl_config.domains | length' "$CONFIG_FILE")

            for ((i=0; i<$DOMAIN_COUNT; i++)); do
                DOMAIN=$(jq -r ".ssl_config.domains[$i].name" "$CONFIG_FILE")
                ENABLE_NOTIFICATIONS=$(jq -r ".ssl_config.domains[$i].renewal_email_notifications // false" "$CONFIG_FILE")

                echo "  → Domain: $DOMAIN - Email notifications: $ENABLE_NOTIFICATIONS"

                # Export for run_ssl_renew.sh
                export DOMAIN="$DOMAIN"
                export SSL_EMAIL_NOTIFICATIONS="$ENABLE_NOTIFICATIONS"
            done
        else
            echo "  → Configuration will be loaded from ssl_config.env"
        fi

        bash run_ssl_renew.sh
        ops_check_success "SSL auto-renewal setup"
    else
        echo "SSL auto-renewal setup skipped."
    fi
}

# =============================================================================
# Execute Installation in Order
# =============================================================================

echo ""
echo "========================================="
echo "  Starting Installation"
echo "========================================="
echo ""

# Get installation order from JSON or use default
INSTALLATION_ORDER=$(jq -r '.installation_order[]' "$CONFIG_FILE" 2>/dev/null)

if [ -z "$INSTALLATION_ORDER" ]; then
    # Default order if not specified in JSON
    INSTALLATION_ORDER="setup_utils system_aliases java mysql mysql_password_setup mysql_monitor tomcat tomcat_lib_jars tomcat_monitor ssl ssl_renewal"
fi

# Execute installations in order
for component in $INSTALLATION_ORDER; do
    case $component in
        setup_utils)
            ops_install_utils
            ;;
        system_aliases)
            ops_install_aliases
            ;;
        java)
            ops_install_java
            ;;
        mysql)
            ops_install_mysql
            ;;
        mysql_password_setup)
            ops_config_mysql_pwd
            ;;
        mysql_monitor)
            ops_install_mysql_mon
            ;;
        tomcat)
            ops_install_tomcat
            ;;
        tomcat_lib_jars)
            ops_migrate_tomcat_jars
            ;;
        tomcat_monitor)
            ops_install_tomcat_mon
            ;;
        ssl)
            ops_install_ssl
            ;;
        ssl_renewal)
            ops_install_ssl_renew
            ;;
        *)
            echo "Warning: Unknown component '$component' in installation order"
            ;;
    esac
done

echo ""
echo "========================================="
echo "  Setup Completed Successfully!"
echo "========================================="
echo ""

# Display summary
PROJECT_NAME=$(jq -r '.server_info.project_name // "Unknown"' "$CONFIG_FILE")
ENVIRONMENT=$(jq -r '.server_info.environment // "Unknown"' "$CONFIG_FILE")

echo "Server Information:"
echo "  Project:     $PROJECT_NAME"
echo "  Environment: $ENVIRONMENT"
echo ""
echo "Installation completed at: $(date)"
