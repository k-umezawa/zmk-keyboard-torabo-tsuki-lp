#!/usr/bin/env bash
# torabo-tsuki LP のキーマップを SVG に描く。
# 使い方: ./draw.sh  （config/keymap.keymap を編集したら再実行）
set -euo pipefail

DOCS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "${DOCS_DIR}/.." && pwd)"
KEYMAP="${REPO_DIR}/config/keymap.keymap"
LAYOUTS="${REPO_DIR}/boards/shields/torabo_tsuki_lp/torabo_tsuki_lp_layouts.dtsi"
CONFIG="${DOCS_DIR}/keymap-drawer.yaml"
OUT_YAML="${DOCS_DIR}/keymap.yaml"
OUT_SVG="${DOCS_DIR}/keymap.svg"

if [ ! -f "${KEYMAP}" ]; then
    echo "keymap が見つかりません: ${KEYMAP}" >&2
    exit 1
fi

# keymap-drawer 0.21.0 は tree-sitter 0.25 系で解析に失敗するため、動作確認済みの組み合わせに固定する
keymap_cmd() {
    uvx -q --from 'keymap-drawer==0.20.0' \
        --with 'tree-sitter==0.23.2' --with 'tree-sitter-devicetree==0.12.1' \
        keymap "$@"
}

# compatible は shield 側の .dtsi で後付けされているため、描画用の一時ファイルで補う
TMP_LAYOUT="$(mktemp -t torabo_layout).dtsi"
trap 'rm -f "${TMP_LAYOUT}"' EXIT
sed 's/physical_layout_l: physical_layout_2 {/physical_layout_l: physical_layout_2 {\
        compatible = "zmk,physical-layout";/' "${LAYOUTS}" > "${TMP_LAYOUT}"

LAYER_NAMES=("L0 基本" "L1 マウス" "L2 数字・記号" "L3 F・矢印" "L4 スクロール")

keymap_cmd -c "${CONFIG}" parse -z "${KEYMAP}" \
    -l "${LAYER_NAMES[@]}" \
    -o "${OUT_YAML}"

keymap_cmd -c "${CONFIG}" draw -d "${TMP_LAYOUT}" -l physical_layout_l \
    "${OUT_YAML}" -o "${OUT_SVG}"
echo "出力: ${OUT_SVG}"

# index.html のレイヤー別タブ用
for i in "${!LAYER_NAMES[@]}"; do
    keymap_cmd -c "${CONFIG}" draw -d "${TMP_LAYOUT}" -l physical_layout_l \
        -o "${DOCS_DIR}/layer-${i}.svg" "${OUT_YAML}" -s "${LAYER_NAMES[${i}]}"
done
echo "出力: ${DOCS_DIR}/layer-0.svg 〜 layer-$(( ${#LAYER_NAMES[@]} - 1 )).svg"

CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
if [ -x "${CHROME}" ]; then
    OUT_PNG="${DOCS_DIR}/keymap.png"
    SIZE="$(sed -n 's/^<svg width="\([0-9]*\)" height="\([0-9]*\)".*/\1,\2/p' "${OUT_SVG}")"
    "${CHROME}" --headless=new --disable-gpu --hide-scrollbars \
        --force-device-scale-factor=1.5 --window-size="${SIZE}" \
        --screenshot="${OUT_PNG}" "file://${OUT_SVG}" 2>/dev/null
    echo "出力: ${OUT_PNG}"
fi
