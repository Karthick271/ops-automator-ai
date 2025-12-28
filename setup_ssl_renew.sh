#!/bin/bash
# Quick shortcut to setup SSL renewal only
# Usage: ./setup_ssl_renew.sh

echo "Setting up SSL auto-renewal..."
./auto_deploy.sh --preset ssl_renewal_only
