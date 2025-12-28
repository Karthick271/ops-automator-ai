#!/bin/bash

# Update the package repository
sudo apt update

# Install the OpenJDK 17 package
# sudo apt install -y openjdk-17-jdk
sudo apt install -y openjdk-17-jdk-headless


# Verify the installation
java -version
