#!/usr/bin/env bash
# Usage: ./backup-params.sh <device-ip> [ssh-key]
set -euo pipefail
IP="${1:?device ip}"; KEY="${2:-$HOME/.ssh/comma3_new_ed25519}"
OUT="params_backup_$(date +%Y%m%d_%H%M%S)_$(ssh -i "$KEY" comma@"$IP" 'cat /data/params/d/GitBranch').tgz"
ssh -i "$KEY" comma@"$IP" 'tar -C / -czhf - data/params/d' > "$OUT"   # -h: /data/params/d is a symlink
echo "Saved $OUT ($(tar -tzf "$OUT" | wc -l) entries)"
