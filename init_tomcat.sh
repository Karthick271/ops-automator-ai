#!/bin/bash
# Quick shortcut to install Tomcat only
# Usage: ./init_tomcat.sh

echo "Installing Tomcat..."
./auto_deploy.sh --preset tomcat_only
