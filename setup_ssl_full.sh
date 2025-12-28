#!/bin/bash
# Quick shortcut to setup SSL certificates and renewal
# Usage: ./setup_ssl_full.sh

echo "Setting up SSL certificates and auto-renewal..."
./auto_deploy.sh --preset ssl_full
