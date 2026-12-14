#!/usr/bin/env bash
# İsteğe bağlı git kancalarını kurar: core.hooksPath depodaki .githooks/ klasörüne çevrilir; pre-push
# her itişten önce scripts/sir-tara.sh çalıştırır. Geri almak: git config --unset core.hooksPath
# Kullanım: scripts/kancalari-kur.sh
set -euo pipefail
kok="$(cd "$(dirname "$0")/.." && pwd)"
cd "$kok"
git rev-parse --git-dir >/dev/null
chmod +x .githooks/*
git config core.hooksPath .githooks
echo "kancalar kuruldu: core.hooksPath=.githooks (pre-push: scripts/sir-tara.sh)"
