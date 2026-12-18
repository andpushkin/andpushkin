#!/bin/sh
# One-time setup of the Ubuntu server (run as the deploy user, needs sudo).
#   - installs the Docker Compose plugin
#   - opens ports 80/443 in the host firewall (Oracle Cloud images block them)
# Ports 80/443 must also be allowed in the OCI VCN security list / NSG.
set -eu

if ! docker compose version >/dev/null 2>&1 || ! command -v rsync >/dev/null; then
  sudo apt-get update -q
  sudo apt-get install -y -q docker-compose-v2 rsync
fi

for port in 80 443; do
  if ! sudo iptables -C INPUT -p tcp --dport "$port" -m state --state NEW -j ACCEPT 2>/dev/null; then
    # insert before the final REJECT rule
    pos=$(sudo iptables -L INPUT --line-numbers | awk '/REJECT/ {print $1; exit}')
    sudo iptables -I INPUT "${pos:-1}" -p tcp --dport "$port" -m state --state NEW -j ACCEPT
  fi
done
if ! sudo iptables -C INPUT -p udp --dport 443 -j ACCEPT 2>/dev/null; then
  pos=$(sudo iptables -L INPUT --line-numbers | awk '/REJECT/ {print $1; exit}')
  sudo iptables -I INPUT "${pos:-1}" -p udp --dport 443 -j ACCEPT   # HTTP/3
fi

if command -v netfilter-persistent >/dev/null 2>&1; then
  sudo netfilter-persistent save
else
  sudo sh -c 'iptables-save > /etc/iptables/rules.v4'
fi

mkdir -p "$HOME/andpushkin"
echo "server ready"
