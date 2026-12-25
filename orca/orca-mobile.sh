#!/bin/bash
# ให้มือถือต่อ Orca ของแต่ละบัญชีผ่าน VPN (ใช้ได้กับ bash 3.2 ที่ติดมากับ macOS)
#
# ผู้ดูแล (ต้องใช้ sudo):
#   orca-mobile setup USER [--ip VPN_IP] [--port PORT]
#                                          เปิดให้บัญชีนั้น และเปิดเองทุกครั้งที่บูต
#   orca-mobile remove USER                ปิดและถอนออก ข้อมูลของ Orca ยังอยู่
#   orca-mobile list                       ดูทุกบัญชี
#   orca-mobile update                     ลงรุ่นใหม่จาก repo แล้วเริ่มใหม่ทุกบัญชี
#   orca-mobile pair USER                  ออก QR แทนผู้ใช้
#
# ผู้ใช้ (บัญชีตัวเอง ไม่ต้องใช้ sudo):
#   orca-mobile pair                       ออก QR ให้มือถือ
#   orca-mobile devices | revoke DEVICE_ID | status | restart | logs
#
# ครั้งแรกเรียกจาก repo ด้วย sudo ./orca-mobile.sh setup USER
# ใส่ --dry-run ไว้หน้าคำสั่ง setup, remove หรือ update เพื่อดูว่าจะทำอะไรโดยไม่แก้เครื่อง
set -euo pipefail
export LC_ALL=C PATH=/usr/bin:/bin:/usr/sbin:/sbin

BIN=/usr/local/bin/orca-mobile
LIB=/usr/local/lib/orca-mobile
UNITS=/Library/LaunchDaemons
DOMAIN=system
PORT_BASE=7600          # พอร์ตของมือถือ = 7600 + UID - 500 เช่น UID 501 ได้ 7601
OWNER="-o root -g wheel"
DRY=no

HERE=$(cd "$(dirname "$0")" && pwd -P)
SELF="$HERE/$(basename "$0")"
SRC="$HERE/files/orca-mobile-proxy.py"
PROXY="$LIB/orca-mobile-proxy.py"

die()  { echo "error: $*" >&2; exit 1; }
info() { echo "==> $*"; }
run()  { if [ "$DRY" = yes ]; then printf '+'; printf ' %q' "$@"; echo; else "$@"; fi; }

need_root() { [ "$DRY" = yes ] || [ "$(id -u)" -eq 0 ] || die "'$1' ต้องรันด้วย sudo"; }
user_home() { dscl . -read "/Users/$1" NFSHomeDirectory | sed 's/^NFSHomeDirectory: //'; }
label()     { echo "local.$1.orca-mobile"; }
unit()      { echo "$UNITS/$(label "$1").plist"; }
unit_arg()  { [ -f "$(unit "$1")" ] && /usr/libexec/PlistBuddy -c "Print :ProgramArguments:$2" "$(unit "$1")" 2>/dev/null; }
unit_ip()   { unit_arg "$1" 3; }
unit_port() { unit_arg "$1" 4; }        # ว่างถ้าลงไว้ด้วยรุ่นเก่าที่ย้ายพอร์ตตาม Remote
loaded()    { launchctl print "$DOMAIN/$(label "$1")" >/dev/null 2>&1; }
proxy_pid() { launchctl print "$DOMAIN/$(label "$1")" 2>/dev/null | awk '$1 == "pid" {print $3; exit}' || true; }

check_user() {
    [[ $1 =~ ^[A-Za-z_][A-Za-z0-9._-]*$ ]] || die "ชื่อผู้ใช้ไม่ถูกต้อง: $(printf %q "$1")"
    local uid; uid=$(dscl . -read "/Users/$1" UniqueID 2>/dev/null | awk '{print $2}') || true
    [ -n "$uid" ] || die "ไม่มีผู้ใช้ $1"
    [ "$uid" -ge 501 ] || die "$1 เป็นบัญชีของระบบ"
}

check_ip() {
    [[ $1 =~ ^([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})$ ]] || die "ไม่ใช่ IPv4: $1"
    local n; for n in "${BASH_REMATCH[@]:1}"; do [ "$((10#$n))" -le 255 ] || die "ไม่ใช่ IPv4: $1"; done
    case $1 in 0.*|127.*) die "ใช้ $1 ไม่ได้ ให้ใช้ IP ของ Mac ในวง VPN" ;; esac
}

# มือถือจำพอร์ตนี้ไว้ จึงต้องไม่เปลี่ยนเอง: ใช้ที่ตั้งไว้ > ที่รุ่นเก่าฟังอยู่ > ค่าเริ่มต้นตาม UID
fixed_port() {
    local at uid
    ! unit_port "$1" || return 0
    at=$(listening "$1"); [ -z "$at" ] || { echo "${at##*:}"; return 0; }
    uid=$(id -u "$1"); [ "$uid" -lt 600 ] || die "UID ของ $1 คือ $uid ไม่มีพอร์ตเริ่มต้นให้ ระบุ --port"
    echo $((PORT_BASE + uid - 500))
}

check_port() {
    local user=$1 ip=$2 port=$3 other pid
    [[ $port =~ ^[1-9][0-9]{3,4}$ ]] && [ "$port" -ge 1024 ] && [ "$port" -le 65535 ] || die "พอร์ตต้องอยู่ระหว่าง 1024 ถึง 65535: $port"
    for other in $(each_user); do
        [ "$other" = "$user" ] || [ "$(unit_port "$other")" != "$port" ] || die "พอร์ต $port เป็นของ $other แล้ว ระบุ --port อื่น"
    done
    pid=$(lsof -nP -iTCP:"$port" -sTCP:LISTEN -Fpn 2>/dev/null |
        awk -v own="$(proxy_pid "$user")" -v at="n$ip:$port" -v any="n*:$port" \
            '/^p/ {pid = substr($0, 2)} ($0 == at || $0 == any) && pid != own {print pid; exit}') || true
    [ -z "$pid" ] || die "พอร์ต $port มีโปรแกรมอื่นใช้อยู่ ($(ps -o user=,comm= -p "$pid")) ระบุ --port อื่น"
}

# WireGuard บน Mac ใช้ชื่อ utun ตามด้วยเลขที่เปลี่ยนได้ จึงหาจาก IP แทนชื่อ
vpn_ip() {
    local ips; ips=$(ifconfig | awk '/^[a-z]/ {i = $1} $1 == "inet" && i ~ /^utun/ {print $2}')
    case $(echo "$ips" | grep -c .) in
        1) echo "$ips" ;;
        0) die "ไม่พบ VPN ที่เปิดอยู่ เปิด WireGuard ก่อน หรือระบุ --ip" ;;
        *) die "มี VPN หลายตัว ($(echo $ips)) ระบุ --ip" ;;
    esac
}

# รันในนามผู้ใช้ด้วย env ที่สะอาด ไม่อย่างนั้นตัวแปรของเทอร์มินัลใน Orca จะพาไปคุยกับตัวอื่น
as_user() {
    local user=$1 home; shift; home=$(user_home "$user")
    set -- /usr/bin/env -i HOME="$home" USER="$user" LOGNAME="$user" PATH="$PATH" \
        TERM="${TERM:-dumb}" LANG=en_US.UTF-8 "$@"
    if [ "$(id -un)" = "$user" ]; then (cd / && "$@"); else (cd / && sudo -H -u "$user" "$@"); fi
}

orca_cli() {
    local user=$1 cli; shift; cli="$(user_home "$user")/.orca/cli/bin/orca"
    [ -x "$cli" ] || die "$user ยังไม่เคยเปิด Orca ผ่าน SSH ให้ต่อ SSH target จากคอมพิวเตอร์ก่อน"
    as_user "$user" "$cli" "$@" --environment local
}

remote_port() {
    # shellcheck disable=SC2016
    as_user "$1" /usr/bin/python3 -I -c '
import json, os, pathlib, urllib.parse
r = json.loads((pathlib.Path.home() / ".orca/orca-runtime.json").read_text())
os.kill(r["pid"], 0)
print(next(urllib.parse.urlsplit(t["endpoint"]).port for t in r["transports"] if t["kind"] == "websocket"))' 2>/dev/null
}

# ที่อยู่ที่ proxy ฟังอยู่จริง ว่างถ้ายังรอ VPN
listening() {
    local pid; pid=$(proxy_pid "$1"); [ -n "$pid" ] || return 0
    lsof -nP -a -p "$pid" -iTCP -sTCP:LISTEN -Fn 2>/dev/null | sed -n 's/^n//p' | head -1 || true
}

wait_listening() {
    local _ at; for _ in $(seq 30); do
        at=$(listening "$1"); [ -z "$at" ] || { echo "$at"; return 0; }; sleep 0.5
    done; return 1
}

report() {
    local at
    if ! at=$(wait_listening "$1"); then
        info "ลงแล้ว แต่ยังเปิดพอร์ตไม่ได้ ส่วนใหญ่เพราะ VPN ยังไม่เปิด เปิดเมื่อไรจะต่อให้เอง ดูด้วย: orca-mobile logs"
    elif ! remote_port "$1" >/dev/null; then
        info "เปิดที่ $at แล้ว แต่ Remote ของ $1 ยังไม่เปิด ต่อ SSH target จากคอมพิวเตอร์ก่อนจึงจะใช้ได้"
    else
        info "พร้อมแล้วที่ $at ออก QR ด้วย: orca-mobile pair (รันเป็น $1)"
    fi
}

plist() {
    cat <<XML
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$(label "$1")</string>
    <key>UserName</key>
    <string>$1</string>
    <key>ProgramArguments</key>
    <array>
        <string>/usr/bin/python3</string>
        <string>-I</string>
        <string>$PROXY</string>
        <string>$2</string>
        <string>$3</string>
    </array>
    <key>EnvironmentVariables</key>
    <dict>
        <key>HOME</key>
        <string>$4</string>
    </dict>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>StandardOutPath</key>
    <string>$4/Library/Logs/orca-mobile.log</string>
    <key>StandardErrorPath</key>
    <string>$4/Library/Logs/orca-mobile.log</string>
</dict>
</plist>
XML
}

install_files() {
    if [ ! -f "$SRC" ]; then
        [ -f "$PROXY" ] || die "ไม่พบ $SRC ให้รันจากโฟลเดอร์ orca ใน repo"
        return 0
    fi
    info "ลงคำสั่ง orca-mobile"
    # โฟลเดอร์ที่มีอยู่แล้วไม่แตะเจ้าของ เพราะบน Intel เป็นของ Homebrew
    # shellcheck disable=SC2086
    {
        [ -d "$(dirname "$BIN")" ] || run install -d $OWNER -m 755 "$(dirname "$BIN")"
        run install -d $OWNER -m 755 "$LIB"
        run install $OWNER -m 644 "$SRC" "$PROXY"
        run install $OWNER -m 755 "$SELF" "$BIN"
    }
}

stop_unit() {
    loaded "$1" || return 0
    run launchctl bootout "$DOMAIN/$(label "$1")" || true
    [ "$DRY" = no ] || return 0
    local _; for _ in $(seq 40); do loaded "$1" || return 0; sleep 0.25; done
    die "ปิด $(label "$1") ไม่สำเร็จ"
}

start_unit() {
    local user=$1 ip=$2 port=$3 home tmp; home=$(user_home "$user")
    [[ $home =~ ^/[A-Za-z0-9._/-]+$ ]] || die "path ของ home ใช้ไม่ได้: $home"
    if [ "$DRY" = yes ]; then echo "+ sudo -u $user mkdir -p $home/Library/Logs"
    else as_user "$user" mkdir -p "$home/Library/Logs"; fi
    stop_unit "$user"
    if [ "$DRY" = yes ]; then
        echo "+ เขียน $(unit "$user")"; plist "$user" "$ip" "$port" "$home" | sed 's/^/    /'
    else
        tmp=$(mktemp); plist "$user" "$ip" "$port" "$home" > "$tmp"
        plutil -lint "$tmp" >/dev/null || die "plist ไม่ถูกต้อง"
        # shellcheck disable=SC2086
        install $OWNER -m 644 "$tmp" "$(unit "$user")"; rm -f "$tmp"
    fi
    run launchctl bootstrap "$DOMAIN" "$(unit "$user")"
}

cmd_setup() {
    need_root setup
    local user=${1:-} ip="" port="" other
    [ -n "$user" ] || die "วิธีใช้: setup USER [--ip VPN_IP] [--port PORT]"
    shift
    while [ $# -gt 0 ]; do
        case $1 in
            --ip) [ $# -ge 2 ] || die "--ip ต้องมี IP"; ip=$2; shift 2 ;;
            --port) [ $# -ge 2 ] || die "--port ต้องมีเลขพอร์ต"; port=$2; shift 2 ;;
            *) die "ไม่รู้จักตัวเลือก: $1" ;;
        esac
    done
    check_user "$user"
    [ -n "$ip" ] || ip=$(vpn_ip)
    check_ip "$ip"
    [ -n "$port" ] || port=$(fixed_port "$user")
    check_port "$user" "$ip" "$port"
    for other in $(each_user); do       # proxy ใช้ไฟล์เดียวกัน ลงรุ่นใหม่ทับแล้วบัญชีที่ยังไม่มีพอร์ตจะเปิดไม่ขึ้น
        [ "$other" = "$user" ] || unit_port "$other" >/dev/null || die "$other ยังใช้รุ่นเก่า รันก่อน: sudo ./orca-mobile.sh update"
    done
    xcode-select -p >/dev/null 2>&1 || die "ต้องมี /usr/bin/python3 ลงด้วย: xcode-select --install"
    /usr/bin/python3 -I -c 'import sys; sys.exit(sys.version_info < (3, 8))' || die "/usr/bin/python3 ใช้ไม่ได้"
    ifconfig | grep -qF "inet $ip " || info "คำเตือน: ตอนนี้เครื่องนี้ไม่มี IP $ip"
    ! dseditgroup -o checkmember -m "$user" admin >/dev/null 2>&1 ||
        info "คำเตือน: $user เป็น admin มือถือที่จับคู่จะเข้าถึงบัญชี admin ได้"

    install_files
    info "เปิดให้ $user ที่ $ip:$port"
    start_unit "$user" "$ip" "$port"
    [ "$DRY" = yes ] || report "$user"
}

cmd_remove() {
    need_root remove
    local user=${1:-}; [ -n "$user" ] || die "วิธีใช้: remove USER"
    [[ $user =~ ^[A-Za-z_][A-Za-z0-9._-]*$ ]] || die "ชื่อผู้ใช้ไม่ถูกต้อง: $(printf %q "$user")"
    [ -f "$(unit "$user")" ] || loaded "$user" || die "$user ยังไม่ได้ setup"
    stop_unit "$user"
    run rm -f "$(unit "$user")"
    info "ปิดของ $user แล้ว มือถือที่เคยจับคู่ยังมีสิทธิ์ค้างอยู่ ถอนได้ด้วย: orca-mobile revoke DEVICE_ID"
}

each_user() {
    local f; for f in "$UNITS"/local.*.orca-mobile.plist; do
        [ -f "$f" ] || continue
        f=$(basename "$f" .orca-mobile.plist); echo "${f#local.}"
    done
}

cmd_list() {
    need_root list
    local user at port
    printf '%-24s %-22s %-10s %s\n' USER MOBILE PROXY REMOTE
    for user in $(each_user); do
        at=$(listening "$user"); port=$(remote_port "$user") || port=""
        printf '%-24s %-22s %-10s %s\n' "$user" "$(unit_ip "$user"):$(unit_port "$user" || echo '?')" \
            "$([ -n "$at" ] && echo up || echo down)" "${port:-down}"
    done
}

cmd_update() {
    need_root update
    [ -f "$SRC" ] || die "ให้รันจากโฟลเดอร์ orca ใน repo: sudo ./orca-mobile.sh update"
    local user ip port
    for user in $(each_user); do        # ตรวจให้ครบก่อนลงไฟล์ จะได้ไม่ค้างครึ่งทาง
        port=$(fixed_port "$user"); check_port "$user" "$(unit_ip "$user")" "$port"
    done
    install_files
    for user in $(each_user); do
        ip=$(unit_ip "$user"); port=$(fixed_port "$user")
        info "เริ่มใหม่ของ $user ที่ $ip:$port"
        unit_port "$user" >/dev/null || info "ของเดิมยังไม่มีพอร์ตคงที่ จึงใช้ $port ต่อไป ถ้ามือถือไม่กลับมาให้จับคู่ใหม่"
        start_unit "$user" "$ip" "$port"
    done
    info "เสร็จ ดูผลด้วย: sudo orca-mobile list"
}

# บัญชีที่จะทำงานด้วย: ผู้ดูแลระบุชื่อได้ ผู้ใช้ทั่วไปได้เฉพาะของตัวเอง
target_user() {
    if [ "$(id -u)" -eq 0 ]; then
        [ -n "${1:-}" ] || die "รันโดยไม่ใช้ sudo หรือระบุชื่อบัญชี"
        check_user "$1"; echo "$1"
    else
        [ -z "${1:-}" ] || [ "$1" = "$(id -un)" ] || die "ทำของบัญชีอื่นต้องใช้ sudo"
        id -un
    fi
}

# ตั้งค่า ip และ port ของบัญชีที่เปิดใช้แล้ว
load_unit() {
    ip=$(unit_ip "$1") || die "$1 ยังไม่ได้เปิดใช้ ให้ผู้ดูแลรัน: sudo orca-mobile setup $1"
    port=$(unit_port "$1") || die "ของ $1 เป็นรุ่นเก่าที่พอร์ตไม่คงที่ ให้ผู้ดูแลรันจากโฟลเดอร์ orca ใน repo: sudo ./orca-mobile.sh update"
}

cmd_pair() {
    local user ip port
    [ "${1:-}" != --mobile ] || shift
    user=$(target_user "${1:-}")
    load_unit "$user"
    remote_port "$user" >/dev/null || die "Remote ของ $user ยังไม่เปิด ต่อ SSH target จากคอมพิวเตอร์ก่อน"
    [ "$(listening "$user")" = "$ip:$port" ] || wait_listening "$user" >/dev/null ||
        die "ยังไม่ได้ฟังที่ $ip:$port ตรวจ VPN แล้วดู: orca-mobile logs"
    orca_cli "$user" pair --mobile --address "$ip:$port"      # พอร์ตของ proxy ไม่ใช่ของ Remote ซึ่งเปลี่ยนได้
}

cmd_status() {
    local user ip port at remote; user=$(target_user "${1:-}")
    load_unit "$user"
    at=$(listening "$user"); remote=$(remote_port "$user") || remote=""
    if [ -n "$at" ]; then echo "มือถือ     ต่อที่ $at"
    else echo "มือถือ     ยังไม่เปิด $ip:$port ดู: orca-mobile logs"; fi
    if [ -n "$remote" ]; then echo "Remote   เปิดอยู่ที่ 127.0.0.1:$remote เลขนี้เปลี่ยนเองได้"
    else echo "Remote   ยังไม่เปิด ต่อ SSH target จากคอมพิวเตอร์ก่อน"; fi
    [ -n "$at" ] && [ -n "$remote" ]
}

cmd_restart() {
    local user pid; user=$(target_user "${1:-}")
    pid=$(proxy_pid "$user"); [ -n "$pid" ] || die "proxy ของ $user ไม่ได้รันอยู่"
    kill "$pid"         # launchd เปิดให้ใหม่เอง ผู้ใช้จึงไม่ต้องใช้ sudo
    while [ "$(proxy_pid "$user")" = "$pid" ]; do sleep 0.2; done
    report "$user"
}

cmd_devices() {
    local user; user=$(target_user "${1:-}")
    orca_cli "$user" pair devices
}

cmd_revoke() {
    [ -n "${1:-}" ] || die "วิธีใช้: revoke DEVICE_ID"
    local user; user=$(target_user "${2:-}")
    orca_cli "$user" pair revoke "$1"
}

cmd_logs() {
    local user; user=$(target_user "${1:-}")
    as_user "$user" tail -n 50 "$(user_home "$user")/Library/Logs/orca-mobile.log"
}

usage() { sed -n '2,17p' "$SELF" | sed 's/^# \{0,1\}//'; }

if [ "${1:-}" = --dry-run ]; then DRY=yes; shift; fi
cmd=${1:-help}; [ $# -eq 0 ] || shift
case $cmd in setup|remove|update|help) ;; *) [ "$DRY" = no ] || die "--dry-run ใช้กับ setup, remove และ update เท่านั้น" ;; esac
case $cmd in
    setup)   cmd_setup "$@" ;;
    remove)  cmd_remove "$@" ;;
    list)    cmd_list ;;
    update)  cmd_update ;;
    pair)    cmd_pair "$@" ;;
    devices) cmd_devices "$@" ;;
    revoke)  cmd_revoke "$@" ;;
    status)  cmd_status "$@" ;;
    restart) cmd_restart "$@" ;;
    logs)    cmd_logs "$@" ;;
    help|-h|--help) usage ;;
    *) usage >&2; exit 1 ;;
esac
