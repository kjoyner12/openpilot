#!/usr/bin/env bash
# Usage: ./health-check.sh <device-ip> [ssh-key]   (read-only)
IP="${1:?device ip}"; KEY="${2:-$HOME/.ssh/comma3_new_ed25519}"
ssh -i "$KEY" comma@"$IP" '
grep -o "\"[^\"]*\"" /data/openpilot/common/version.h
cd /data/openpilot && git branch --show-current && git log -1 --oneline
printf "AGNOS: "; cat /VERSION
for p in DisableUpdates CarModel; do printf "%s: " $p; cat /data/params/d/$p; echo; done'
