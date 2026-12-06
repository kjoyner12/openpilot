#!/usr/bin/env bash
# Usage: ./restore-params.sh <device-ip> <backup.tgz> [ssh-key]
# Only restore a backup taken on the SAME sunnypilot version. Device should be parked/offroad.
# NOTE: untested as of 2026-12-05.
set -euo pipefail
IP="${1:?device ip}"; TGZ="${2:?backup .tgz}"; KEY="${3:-$HOME/.ssh/comma3_new_ed25519}"
scp -i "$KEY" "$TGZ" comma@"$IP":/tmp/p.tgz
ssh -i "$KEY" comma@"$IP" 'rm -rf /tmp/pr && mkdir -p /tmp/pr && tar -C /tmp/pr -xzf /tmp/p.tgz && cp -a /tmp/pr/data/params/d/. /data/params/d/ && sync && echo restored && sudo reboot'
