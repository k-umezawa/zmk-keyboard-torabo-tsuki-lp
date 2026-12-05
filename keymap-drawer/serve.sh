#!/usr/bin/env bash
# キーマップの図を描き直して、ブラウザ表示用のローカルサーバを起動する。
# 使い方: ./serve.sh  → http://127.0.0.1:8765/ を開く（Ctrl+C で終了）
set -euo pipefail

DOCS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PORT="${PORT:-8765}"

"${DOCS_DIR}/draw.sh"

echo "ブラウザで開く: http://127.0.0.1:${PORT}/"
cd "${DOCS_DIR}"
exec python3 -m http.server "${PORT}" --bind 127.0.0.1
