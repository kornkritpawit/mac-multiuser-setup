#!/bin/bash
# ดึงคำสั่ง ```bash จาก dev-tool/README.md ไปรันจริงใน home ชั่วคราว ไม่แตะ home ของเรา
# แต่ละหัวข้อรันพร้อมกัน แล้วเปิด zsh ใหม่ตรวจว่าเรียกเครื่องมือได้
#   ./tests/dev-tool.sh [เลขหัวข้อ ...]      ใช้เน็ตและพื้นที่ราว 3 GB ระหว่างทดสอบ
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
DOC=$PWD/dev-tool/README.md
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

block() { awk -v n="$1" '/^## /{on=($2==n".")} /^```/{if(c){c=0;next} if(on&&$0=="```bash"){c=1;next}} c' "$DOC"; }
expect() { case $1 in 4) echo node npm pnpm fallow ;; 5) echo uv ;; 6) echo dotnet ;; 7) echo rustc cargo ;;
                      8) echo gh glab ;; 9) echo java android adb ;; 10) echo go bun ;; esac; }
clean() { env -i HOME="$1" USER="$USER" SHELL=/bin/zsh TERM=dumb PATH=/usr/bin:/bin:/usr/sbin:/sbin "${@:2}"; }

section() {
    local n=$1 h="$T/$1" c v out rc=0
    mkdir -p "$h"
    { echo 'set -e'; block 2; block "$n"; } > "$h/run.sh"
    if ! clean "$h" /bin/zsh -f "$h/run.sh" > "$h/log" 2>&1 < /dev/null; then
        echo "FAIL  ข้อ $n: ติดตั้งไม่สำเร็จ"; tail -5 "$h/log" | sed 's/^/        /'; return 1
    fi
    for c in $(expect "$n"); do
        v=--version; [ "$c" = go ] && v=version
        out=$(clean "$h" /bin/zsh -ic "whence -p $c && $c $v" 2>/dev/null < /dev/null)
        case $out in "$h"/*) printf 'ok    %-8s %s\n' "$c" "$(sed -n 2p <<<"$out")" ;;
                     *) echo "FAIL  $c ไม่พบใน shell ใหม่: $out"; rc=1 ;; esac
    done
    return $rc
}

pids=(); for n in "${@:-4 5 6 7 8 9 10}"; do for i in $n; do section "$i" & pids+=($!); done; done
rc=0; for p in "${pids[@]}"; do wait "$p" || rc=1; done
exit $rc
