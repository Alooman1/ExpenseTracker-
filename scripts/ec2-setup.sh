#!/bin/bash
# Run this once on a fresh Ubuntu EC2 instance to set up the server.
# Usage: ssh into EC2, then: bash ec2-setup.sh

set -euo pipefail

echo "=== Updating system ==="
sudo apt-get update && sudo apt-get upgrade -y

echo "=== Installing Docker ==="
sudo apt-get install -y ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc

echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

sudo usermod -aG docker $USER

echo "=== Creating app directory ==="
mkdir -p ~/expense-tracker

echo "=== Done! ==="
echo "1. Log out and back in (for docker group)"
echo "2. Copy your .env file to ~/expense-tracker/.env"
echo "3. Run: cd ~/expense-tracker && docker compose up -d"
