#!/usr/bin/env bash
# apply.sh — pilih versi sing-box → clone/unduh → apply patch OneRing
# Developer: JhopanStore  |  https://github.com/jhopan/singbox-onering
#
#   bash apply.sh
#   bash apply.sh v1.11.0
#   bash apply.sh --force v1.11.0
#   bash apply.sh --list
#   SB_VER=v1.11.0 bash apply.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

OUT_DIR="${OUT_DIR:-sing-box}"
PATCH="${PATCH:-onering.patch}"
ONERING_GO="${ONERING_GO:-onering.go}"
DEFAULT_VER="v1.11.0"
MARKER="func ParseOneRing"
FORCE=0
SB_VER="${SB_VER:-}"

usage() {
  cat <<'EOF'
usage:
  bash apply.sh [options] [version]

options:
  --force, -f     re-clone even if tree exists
  --list, -l      list recent sing-box tags
  --help, -h

version:
  sing-box tag, e.g. v1.11.0  (default: v1.11.0)

env:
  SB_VER=...  OUT_DIR=...  PATCH=...
EOF
}

list_tags() {
  echo "[*] recent sing-box tags..."
  git ls-remote --tags --refs https://github.com/SagerNet/sing-box.git 2>/dev/null \
    | awk -F/ '{print $NF}' | grep -v '\^{}' | sort -V | tail -20 || true
}

while [ $# -gt 0 ]; do
  case "$1" in
    --force|-f) FORCE=1; shift ;;
    --list|-l) list_tags; exit 0 ;;
    --help|-h) usage; exit 0 ;;
    -*)
      echo "[-] unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
    *) SB_VER="$1"; shift ;;
  esac
done

SB_VER="${SB_VER:-$DEFAULT_VER}"
case "$SB_VER" in v*) ;; *) SB_VER="v$SB_VER" ;; esac

if [ ! -f "$PATCH" ] || [ ! -f "$ONERING_GO" ]; then
  echo "[-] missing $PATCH or $ONERING_GO" >&2
  exit 1
fi

need_clone=0
if [ "$FORCE" -eq 1 ]; then
  need_clone=1
elif [ ! -d "$OUT_DIR/.git" ]; then
  need_clone=1
else
  pinned=""
  [ -f "$OUT_DIR/.onering-base" ] && pinned="$(tr -d '\r\n' < "$OUT_DIR/.onering-base")"
  if [ -n "$pinned" ] && [ "$pinned" != "$SB_VER" ]; then
    echo "[*] base pin $pinned → $SB_VER (re-clone)"
    need_clone=1
  fi
fi

if [ "$need_clone" -eq 1 ]; then
  echo "[*] clone sing-box $SB_VER → $OUT_DIR"
  rm -rf "$OUT_DIR"
  if ! git clone --depth 1 --branch "$SB_VER" https://github.com/SagerNet/sing-box.git "$OUT_DIR"; then
    echo "[-] clone gagal. cek tag: bash apply.sh --list" >&2
    exit 1
  fi
else
  echo "[*] $OUT_DIR ada (base $SB_VER) — skip clone"
fi

echo "$SB_VER" > "$OUT_DIR/.onering-base"

TLS_DIR="$OUT_DIR/common/tls"
STD="$TLS_DIR/std_client.go"
UTLS="$TLS_DIR/utls_client.go"
ONERING_DST="$TLS_DIR/onering.go"

if [ ! -f "$STD" ]; then
  echo "[-] missing $STD" >&2
  exit 1
fi

if grep -q "$MARKER" "$ONERING_DST" 2>/dev/null; then
  echo "[+] OneRing already applied. skip."
else
  echo "[*] copy onering.go → $ONERING_DST"
  cp "$ROOT/$ONERING_GO" "$ONERING_DST"

  echo "[*] apply $PATCH"
  if ! git -C "$OUT_DIR" apply --whitespace=nowarn "$ROOT/$PATCH"; then
    echo "[-] git apply failed for base $SB_VER" >&2
    echo "    try: git -C $OUT_DIR apply --reject $ROOT/$PATCH" >&2
    rm -f "$ONERING_DST"
    exit 1
  fi
  grep -q "$MARKER" "$STD" || { echo "[-] patch verify failed"; rm -f "$ONERING_DST"; exit 1; }
  echo "[+] OneRing patch applied"
fi

echo "[+] core ready: $ROOT/$OUT_DIR  (base=$SB_VER)"
echo "[+] next: bash build.sh [target]  |  bash build.sh --ver $SB_VER all"
