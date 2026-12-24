#!/bin/bash
# จัดการผู้ใช้ทั่วไปบน Mac ที่ใช้ร่วมกัน (ใช้ได้กับ bash 3.2 ที่ติดมากับ macOS)
#
# ผู้ดูแล (ต้องใช้ sudo):
#   mac-user.sh init                                  สร้างกลุ่มและโฟลเดอร์ทำงานร่วม
#   mac-user.sh add USER --key FILE.pub [--name NAME] เพิ่มผู้ใช้ที่ login ด้วย SSH key
#   mac-user.sh remove USER [--delete-home]           ลบบัญชี (ปกติเก็บ home ไว้)
#
# ใครก็รันได้ (อ่านอย่างเดียว):
#   mac-user.sh check                                 ตรวจสิทธิ์ของทุกบัญชี
#
# ใส่ --dry-run ไว้หน้าคำสั่ง เพื่อดูว่าจะทำอะไรโดยไม่แก้เครื่อง เช่น
#   mac-user.sh --dry-run add alice --key alice.pub
set -euo pipefail
export LC_ALL=C PATH=/usr/bin:/bin:/usr/sbin:/sbin

HERE=$(cd "$(dirname "$0")" && pwd -P)
GROUP=workspace
SHARE=/Users/Shared/workspace
SSH_GROUP=com.apple.access_ssh
ACE="group:$GROUP allow list,add_file,search,add_subdirectory,delete_child,readattr,writeattr,readextattr,writeextattr,readsecurity,file_inherit,directory_inherit"
BREW=/opt/homebrew
LOGIN_SHELL=$BREW/bin/bash; [ -x "$LOGIN_SHELL" ] || LOGIN_SHELL=/bin/zsh     # ยังไม่มี Homebrew ใช้ค่าเริ่มต้นของ macOS ไปก่อน
DRY=no

die()  { echo "error: $*" >&2; exit 1; }
info() { echo "==> $*"; }
run()  { if [ "$DRY" = yes ]; then printf '+'; printf ' %q' "$@"; echo; else "$@"; fi; }

need_root() { [ "$DRY" = yes ] || [ "$(id -u)" -eq 0 ] || die "'$1' ต้องรันด้วย sudo"; }
user_exists()  { dscl . -read "/Users/$1" UniqueID >/dev/null 2>&1; }
group_exists() { dscl . -read "/Groups/$1" PrimaryGroupID >/dev/null 2>&1; }
in_group()     { dseditgroup -o checkmember -m "$1" "$2" >/dev/null 2>&1; }
user_home()    { dscl . -read "/Users/$1" NFSHomeDirectory | sed 's/^NFSHomeDirectory: //'; }
has_ace()      { [[ $(ls -lde "$SHARE" 2>/dev/null) == *"group:$GROUP allow"*"file_inherit,directory_inherit"* ]]; }
user_uid()     { dscl . -read "/Users/$1" UniqueID | awk '{print $2}'; }

valid_name() {
    [[ $1 =~ ^[a-z][a-z0-9_-]{0,30}$ ]] || die "ชื่อผู้ใช้ไม่ถูกต้อง: $(printf %q "$1") (ใช้ a-z 0-9 _ - ขึ้นต้นด้วยตัวอักษร)"
}

cmd_init() {
    need_root init
    if group_exists "$GROUP"; then
        info "มีกลุ่ม $GROUP แล้ว"
    else
        info "สร้างกลุ่ม $GROUP"
        run dseditgroup -o create -r "Shared workspace" "$GROUP"
    fi
    # /Users/Shared เขียนได้ทุกคน จึงอาจมีคนวาง symlink หรือโฟลเดอร์ดักไว้ก่อน
    if [ -L "$SHARE" ] || { [ -e "$SHARE" ] && [ "$(stat -f %u "$SHARE")" -ne 0 ]; }; then
        die "$SHARE มีอยู่แล้วและไม่ใช่ของ root ตรวจและย้ายออกก่อน"
    fi
    info "ตั้งโฟลเดอร์ $SHARE"
    run install -d -o root -g "$GROUP" -m 770 "$SHARE"
    if has_ace; then
        info "มี ACL ของกลุ่มแล้ว"
    else
        run chmod +a "$ACE" "$SHARE"
    fi
}

cmd_add() {
    need_root add
    local user=${1:-} key="" name=""
    [ -n "$user" ] || die "วิธีใช้: add USER --key FILE.pub [--name NAME]"
    shift
    while [ $# -gt 0 ]; do
        case $1 in
            --key)  [ $# -ge 2 ] || die "--key ต้องมีไฟล์"; key=$2; shift 2 ;;
            --name) [ $# -ge 2 ] || die "--name ต้องมีชื่อ"; name=$2; shift 2 ;;
            *) die "ไม่รู้จักตัวเลือก: $1" ;;
        esac
    done
    valid_name "$user"
    [ -n "$key" ] || die "ต้องระบุ --key FILE.pub ของผู้ใช้"
    [ -f "$key" ] || die "ไม่พบไฟล์ $key"
    ! grep -q 'PRIVATE KEY' "$key" || die "$key เป็น private key ให้ขอไฟล์ .pub จากผู้ใช้แทน"
    ssh-keygen -lf "$key" >/dev/null 2>&1 || die "$key ไม่ใช่ SSH public key"
    group_exists "$GROUP" || [ "$DRY" = yes ] || die "ยังไม่มีกลุ่ม $GROUP ให้รัน init ก่อน"

    local home="/Users/$user" created=no
    if user_exists "$user"; then
        [ "$(user_uid "$user")" -ge 501 ] || die "$user เป็นบัญชีของระบบ"
        ! in_group "$user" admin || die "$user เป็น admin สคริปต์นี้ใช้กับผู้ใช้ทั่วไปเท่านั้น"
        home=$(user_home "$user")
        info "มีบัญชี $user แล้ว ตั้งค่าส่วนที่เหลือต่อ"
    else
        [ ! -e "$home" ] || die "มี $home ค้างอยู่ ตรวจและย้ายออกก่อน"
        created=yes
        info "สร้างบัญชี $user (ไม่ใช่ admin)"
        # รหัสสุ่มที่ไม่มีใครรู้ ถ้าไม่ตั้งเลย บัญชีจะมีรหัสผ่านว่าง
        if [ "$DRY" = yes ]; then
            echo "+ sysadminctl -addUser $user -fullName ${name:-$user} -shell $LOGIN_SHELL -password <สุ่ม>"
        else
            sysadminctl -addUser "$user" -fullName "${name:-$user}" -shell "$LOGIN_SHELL" \
                -password "$(openssl rand -base64 33)" 2>&1 | sed 's/^/    /'
            user_exists "$user" || die "สร้างบัญชีไม่สำเร็จ"
        fi
    fi
    if [ "$DRY" = no ] && [ ! -d "$home" ]; then
        createhomedir -c -u "$user" >/dev/null
    fi

    info "ปิด home ไม่ให้คนอื่นอ่าน"
    run chmod 700 "$home"

    info "ลง SSH key: $(ssh-keygen -lf "$key" | head -1)"
    # ทำในนามผู้ใช้ เพื่อไม่ให้ symlink ใน home พา root ไปเขียนที่อื่น
    if [ "$DRY" = yes ]; then
        echo "+ เพิ่ม $key ใน $home/.ssh/authorized_keys"
    else
        # shellcheck disable=SC2016
        { cat "$key"; echo; } | (cd / && sudo -H -u "$user" /bin/sh -c '
            umask 077; cd && mkdir -p .ssh && touch .ssh/authorized_keys || exit 1
            chmod 700 .ssh; chmod 600 .ssh/authorized_keys
            while IFS= read -r line; do
                [ -z "$line" ] || grep -qxF -- "$line" .ssh/authorized_keys || printf "%s\n" "$line" >> .ssh/authorized_keys
            done')
    fi

    info "เพิ่มเข้ากลุ่ม"
    run dseditgroup -o edit -a "$user" -t user "$GROUP"
    if group_exists "$SSH_GROUP"; then
        run dseditgroup -o edit -a "$user" -t user "$SSH_GROUP"
    else
        info "ไม่มีกลุ่ม $SSH_GROUP แปลว่า Remote Login ไม่ได้จำกัดผู้ใช้"
    fi
    # เฉพาะบัญชีที่เพิ่งสร้าง เพื่อไม่ให้ทับฟอนต์ที่ผู้ใช้เดิมเลือกเอง
    if [ "$created" = yes ]; then
        info "ตั้ง terminal, ฟอนต์ และลง Rust กับ dsh"
        run "$HERE/../setup/mac-setup.sh" user "$user" || info "ตั้งไม่ครบ แต่บัญชีใช้ได้แล้ว ลองใหม่ด้วย setup/mac-setup.sh user $user"
    fi
    info "เสร็จ ให้ $user ลอง: ssh $user@$(hostname)"
}

cmd_remove() {
    need_root remove
    local user=${1:-} delete=no
    [ -n "$user" ] || die "วิธีใช้: remove USER [--delete-home]"
    case ${2:-} in "") ;; --delete-home) delete=yes ;; *) die "ไม่รู้จักตัวเลือก: $2" ;; esac
    valid_name "$user"
    user_exists "$user" || die "ไม่มีผู้ใช้ $user"
    [ "$(user_uid "$user")" -ge 501 ] || die "$user เป็นบัญชีของระบบ"
    ! in_group "$user" admin || die "$user เป็น admin สคริปต์นี้ไม่ลบบัญชี admin"
    [ "$user" != "${SUDO_USER:-}" ] || die "ลบบัญชีของตัวเองไม่ได้"
    local home g; home=$(user_home "$user")

    for g in "$GROUP" "$SSH_GROUP"; do
        if group_exists "$g" && in_group "$user" "$g"; then
            run dseditgroup -o edit -d "$user" -t user "$g"
        fi
    done
    info "ปิดโปรแกรมที่ $user เปิดค้าง"
    run launchctl bootout "user/$(user_uid "$user")" 2>/dev/null || true
    run pkill -KILL -u "$user" || true
    if [ "$delete" = yes ]; then
        info "ลบบัญชีและ $home"
        run sysadminctl -deleteUser "$user"
    else
        info "ลบบัญชี เก็บ $home ไว้"
        # sysadminctl -keepHome ใช้ไม่ได้บน macOS 27 แม้ยังอยู่ใน -help
        run dscl . -delete "/Users/$user"
    fi
    [ "$DRY" = yes ] || ! user_exists "$user" || die "ลบบัญชีไม่สำเร็จ"
}

cmd_check() {
    local problems=0 user uid home mode admin ws ssh note
    printf '%-20s %-5s %-6s %-6s %-10s %-4s %s\n' USER UID HOME ADMIN WORKSPACE SSH NOTE
    while read -r user uid; do
        [ "$uid" -ge 501 ] && [ "$uid" -lt 60000 ] || continue
        home=$(user_home "$user"); note=""
        mode=$(stat -f %Lp "$home" 2>/dev/null || echo -)
        admin=no; in_group "$user" admin && admin=yes
        ws=no;    in_group "$user" "$GROUP" && ws=yes
        ssh=yes;  if group_exists "$SSH_GROUP" && ! in_group "$user" "$SSH_GROUP"; then ssh=no; fi
        if [ "$mode" != 700 ] && [ "$mode" != - ]; then
            note="ผู้ใช้อื่นอ่าน home ได้ แก้: chmod 700 $home"; problems=$((problems + 1))
        fi
        printf '%-20s %-5s %-6s %-6s %-10s %-4s %s\n' "$user" "$uid" "$mode" "$admin" "$ws" "$ssh" "$note"
    done < <(dscl . -list /Users UniqueID)

    echo
    if [ -d "$SHARE" ]; then
        if has_ace; then
            echo "ok    $SHARE มี ACL ของกลุ่ม $GROUP"
        else
            echo "FAIL  $SHARE ไม่มี ACL ของกลุ่ม $GROUP รัน init ใหม่"; problems=$((problems + 1))
        fi
    else
        echo "-     ยังไม่มี $SHARE (สร้างด้วย init)"
    fi
    # root ที่ปิดอยู่มี Password เป็น * ตัวเดียว ถ้าเปิดด้วย dsenableroot จะเป็น ********
    if [ "$(dscl . -read /Users/root Password 2>/dev/null)" != "Password: *" ]; then
        echo "FAIL  บัญชี root เปิดอยู่ ปิดด้วย: dsenableroot -d"; problems=$((problems + 1))
    else
        echo "ok    บัญชี root ปิดอยู่"
    fi
    # ใครเขียน /opt/homebrew ได้ จะแทรกโปรแกรมให้ผู้ดูแลรันได้
    if [ -d "$BREW" ]; then
        local owner; owner=$(stat -f %Su "$BREW")
        if ! in_group "$owner" admin; then
            echo "FAIL  $BREW เป็นของ $owner ซึ่งไม่ใช่ admin"; problems=$((problems + 1))
        elif [ -n "$(find "$BREW" "$BREW/bin" "$BREW/Cellar" "$BREW/Caskroom" -maxdepth 0 \( -perm -o+w -o -perm -g+w ! -group admin \) 2>/dev/null)" ]; then
            echo "FAIL  ผู้ใช้ที่ไม่ใช่ admin เขียน $BREW ได้"; problems=$((problems + 1))
        else
            echo "ok    Homebrew เป็นของ $owner และผู้ใช้ทั่วไปแก้ไม่ได้"
        fi
    else
        echo "-     ยังไม่มี Homebrew"
    fi
    if nc -z -G 2 127.0.0.1 22 >/dev/null 2>&1; then echo "ok    Remote Login เปิดอยู่"; else echo "-     Remote Login ปิดอยู่"; fi
    fdesetup status 2>/dev/null | head -1 | sed 's/^/-     /'
    [ "$problems" -eq 0 ] || { echo; echo "พบ $problems เรื่องที่ควรแก้"; return 1; }
}

usage() { sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'; }

if [ "${1:-}" = --dry-run ]; then DRY=yes; shift; fi
cmd=${1:-help}; [ $# -eq 0 ] || shift
case $cmd in
    init)   cmd_init ;;
    add)    cmd_add "$@" ;;
    remove) cmd_remove "$@" ;;
    check)  cmd_check ;;
    help|-h|--help) usage ;;
    *) usage >&2; exit 1 ;;
esac
