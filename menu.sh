#!/bin/bash

# Quick Setup - Easy shortcuts for common tasks
# Usage: ./menu.sh [command]

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MAIN_SETUP="$SCRIPT_DIR/auto_deploy.sh"

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

show_menu() {
    echo ""
    echo "========================================"
    echo "   Quick Server Setup"
    echo "========================================"
    echo ""
    echo "Common Tasks:"
    echo ""
    echo "  1) Install Tomcat only"
    echo "  2) Setup SSL certificates only"
    echo "  3) Setup SSL renewal only"
    echo "  4) Setup SSL (certificates + renewal)"
    echo "  5) Install MySQL only"
    echo "  6) Install Java only"
    echo "  7) Setup monitoring only"
    echo ""
    echo "Complete Setups:"
    echo ""
    echo "  8) Full stack (everything)"
    echo "  9) Web server (Java + Tomcat + SSL)"
    echo "  10) Minimal (Java + Tomcat)"
    echo ""
    echo "  0) Exit"
    echo ""
    echo "========================================"
    echo ""
}

run_preset() {
    local preset="$1"
    local description="$2"

    echo ""
    echo -e "${BLUE}Running: $description${NC}"
    echo ""

    "$MAIN_SETUP" --preset "$preset"
}

# Check if main setup script exists
if [ ! -f "$MAIN_SETUP" ]; then
    echo "Error: auto_deploy.sh not found at $MAIN_SETUP"
    exit 1
fi

# If command provided as argument, run directly
if [ $# -gt 0 ]; then
    case $1 in
        tomcat)
            run_preset "tomcat_only" "Install Tomcat only"
            ;;
        ssl)
            run_preset "ssl_only" "Setup SSL certificates"
            ;;
        ssl-renewal)
            run_preset "ssl_renewal_only" "Setup SSL renewal"
            ;;
        ssl-full)
            run_preset "ssl_full" "Setup SSL (certificates + renewal)"
            ;;
        mysql)
            run_preset "mysql_only" "Install MySQL"
            ;;
        java)
            run_preset "java_only" "Install Java"
            ;;
        monitoring)
            run_preset "monitoring_only" "Setup monitoring"
            ;;
        full)
            run_preset "full_stack" "Full stack installation"
            ;;
        web)
            run_preset "web_server_only" "Web server setup"
            ;;
        minimal)
            run_preset "minimal" "Minimal setup"
            ;;
        *)
            echo "Unknown command: $1"
            echo ""
            echo "Available commands:"
            echo "  tomcat       - Install Tomcat only"
            echo "  ssl          - Setup SSL certificates only"
            echo "  ssl-renewal  - Setup SSL renewal only"
            echo "  ssl-full     - Setup SSL (certificates + renewal)"
            echo "  mysql        - Install MySQL only"
            echo "  java         - Install Java only"
            echo "  monitoring   - Setup monitoring only"
            echo "  full         - Full stack installation"
            echo "  web          - Web server setup"
            echo "  minimal      - Minimal setup"
            echo ""
            echo "Or run without arguments for interactive menu"
            exit 1
            ;;
    esac
    exit 0
fi

# Interactive menu
while true; do
    show_menu
    read -p "Enter your choice [0-10]: " choice

    case $choice in
        1)
            run_preset "tomcat_only" "Install Tomcat only"
            break
            ;;
        2)
            run_preset "ssl_only" "Setup SSL certificates"
            break
            ;;
        3)
            run_preset "ssl_renewal_only" "Setup SSL renewal"
            break
            ;;
        4)
            run_preset "ssl_full" "Setup SSL (certificates + renewal)"
            break
            ;;
        5)
            run_preset "mysql_only" "Install MySQL"
            break
            ;;
        6)
            run_preset "java_only" "Install Java"
            break
            ;;
        7)
            run_preset "monitoring_only" "Setup monitoring"
            break
            ;;
        8)
            run_preset "full_stack" "Full stack installation"
            break
            ;;
        9)
            run_preset "web_server_only" "Web server setup"
            break
            ;;
        10)
            run_preset "minimal" "Minimal setup"
            break
            ;;
        0)
            echo "Exiting..."
            exit 0
            ;;
        *)
            echo ""
            echo -e "${YELLOW}Invalid choice. Please enter a number between 0 and 10.${NC}"
            sleep 2
            ;;
    esac
done
