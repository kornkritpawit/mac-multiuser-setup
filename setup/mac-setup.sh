#!/bin/bash
# ตั้ง Mac เครื่องใหม่ให้เหมือนเครื่องนี้ และตั้ง terminal ให้ผู้ใช้ใหม่ (ใช้ได้กับ bash 3.2 ที่ติดมากับ macOS)
#
#   mac-setup.sh screen          ช่วงแรก ลงแอปและทุกอย่างที่ต้องมีคนกดที่หน้าจอ รันซ้ำจนไม่เหลืออะไรให้กด
#   mac-setup.sh machine         ทำ screen แล้วลงส่วนที่เหลือซึ่งใช้เวลานาน จบด้วย user ของบัญชีเรา ไม่ต้องมีคนอยู่
#   mac-setup.sh user USER       ให้ USER ใช้โฟลเดอร์ร่วม ตั้ง bash, prompt และฟอนต์ terminal แล้วลง Rust กับ dsh
#   mac-setup.sh save-rustdesk   เก็บค่าเซิร์ฟเวอร์ RustDesk ของเครื่องนี้ลง rustdesk.conf ไว้ใช้กับเครื่องใหม่
#   mac-setup.sh check           ดูว่าขาดอะไร ทั้งเครื่องและทุกบัญชี (อ่านอย่างเดียว)
#
# รันซ้ำได้ ใช้บัญชี admin ที่ sudo ไม่ถามรหัสผ่าน และไม่ต้องใส่ sudo ข้างหน้า
# ใส่ --dry-run ไว้หน้าคำสั่ง เพื่อดูว่าจะทำอะไรโดยไม่แก้เครื่อง
# ใส่ --background ไว้หน้าคำสั่ง ให้ทำต่อแม้ SSH หรือ Orca หลุด ดูผลใน ~/mac-setup.log
set -euo pipefail
export LC_ALL=C PATH=/usr/bin:/bin:/usr/sbin:/sbin HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ENV_HINTS=1

HERE=$(cd "$(dirname "$0")" && pwd -P)
REPO=${HERE%/*}
PREFIX=/opt/homebrew
FONT_FILE=/Library/Fonts/CaskaydiaMonoNerdFont-Regular.ttf
RD=/Applications/RustDesk.app/Contents/MacOS/RustDesk
RD_CONF="$HERE/rustdesk.conf"        # .gitignore กัน *.conf ไว้แล้ว
RD_KEYS="custom-rendezvous-server relay-server api-server key verification-method"
DSH_VERSION=0.3.0-rc.4               # ให้ตรงกับ dsh/README.md
BASH_BIN=$PREFIX/bin/bash            # bash ที่มากับ macOS เป็นรุ่น 3.2 ใช้ ble.sh และ completion ไม่ได้
BLE_COMMIT=152942758f567e51fd17bdc7b3783d27b3c476aa     # รุ่นที่ทดสอบ ให้ตรงกับ terminal-setup/README.md
ORCA_REMOTE='\.orca-remote/.*(orcad|daemon-entry)\.js'
GROUP=workspace                      # GROUP และ SHARE ให้ตรงกับ share-user/mac-user.sh
SHARE=/Users/Shared/workspace
ME=$(id -un)
DRY=no
TODO=""
STAGE=""
trap '[ -z "$STAGE" ] || rm -rf "$STAGE"' EXIT

die()  { echo "error: $*" >&2; exit 1; }
info() { echo "==> $*"; }
todo() { TODO="$TODO  - $*"$'\n'; }
run()  { if [ "$DRY" = yes ]; then printf '+'; printf ' %q' "$@"; echo; else "$@"; fi; }

need_sudo() { sudo -n true 2>/dev/null || die "sudo ยังถามรหัสผ่าน ตั้งตาม AGENTS.md ข้อ 1 ก่อน"; }
in_group()  { dseditgroup -o checkmember -m "$1" "$2" >/dev/null 2>&1; }
user_uid()  { dscl . -read "/Users/$1" UniqueID 2>/dev/null | awk '{print $2}'; }
user_login_shell() { dscl . -read "/Users/$1" UserShell 2>/dev/null | awk '{print $2}'; }
# Orca remote จำ shell ตอนที่มันเริ่มไว้ พิมพ์ shell เก่าถ้ายังไม่ตรงกับ shell หลักของบัญชี
orca_old_shell() {
    local p s
    # -a รวมโปรเซสแม่ด้วย ไม่อย่างนั้นถ้ารันจากใน Orca จะไม่เห็นตัวหลัก
    for p in $(pgrep -a -u "$1" -f "$ORCA_REMOTE"); do
        s=$(sudo -n ps eww -o command= -p "$p" 2>/dev/null | tr ' ' '\n' | sed -n 's/^SHELL=//p' | head -1)
        if [ -n "$s" ] && [ "$s" != "$(user_login_shell "$1")" ]; then echo "$s"; return 0; fi
    done
}
all_users() { dscl . -list /Users UniqueID | awk '$2 >= 501 && $2 < 60000 {print $1}'; }
# ออกจากโฟลเดอร์ปัจจุบันก่อน เพราะผู้ใช้คนอื่นเปิด home ของเราไม่ได้
as_user()   { local u=$1; shift; if [ "$u" = "$ME" ]; then (cd / && "$@"); else (cd / && sudo -n -H -u "$u" "$@"); fi; }

# ผู้ใช้คนอื่นอ่าน repo ใน home ของเราไม่ได้ จึงวางสำเนาไฟล์ที่ต้องใช้ไว้ให้ชั่วคราว
stage() {
    [ -z "$STAGE" ] || return 0
    STAGE=$(mktemp -d /private/tmp/mac-setup.XXXXXX)
    cp "$REPO/font/mac-font.sh" "$REPO/dev-tool/bashrc" "$REPO/dev-tool/bash_profile" "$REPO/terminal-setup/paradox.omp.json" "$STAGE/"
    cp "$REPO/terminal-setup/bashrc" "$STAGE/bashrc-terminal"
    chmod 755 "$STAGE" "$STAGE/mac-font.sh"
    chmod 644 "$STAGE/bashrc" "$STAGE/bashrc-terminal" "$STAGE/bash_profile" "$STAGE/paradox.omp.json"
}

# ---------- Homebrew และแอป ----------

# Homebrew มีเจ้าของได้บัญชีเดียว ถ้าไม่ใช่เรา ให้รันในนามเจ้าของ ไม่อย่างนั้นสิทธิ์ของไฟล์จะปนกัน
brew_run() { as_user "$(stat -f %Su "$PREFIX")" env HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ENV_HINTS=1 "$PREFIX/bin/brew" "$@"; }

# บรรทัดใน Brewfile ที่ยังไม่ได้ลง
missing_lines() {
    local line name
    while IFS= read -r line; do
        case $line in
            brew\ *|cask\ *) name=${line#*\"}; name=${name%%\"*} ;;
            *) continue ;;
        esac
        case $line in
            *"# app: "*) [ ! -d "/Applications/${line##*# app: }.app" ] || continue ;;
            brew\ *)     [ ! -d "$PREFIX/Cellar/$name" ] || continue ;;
            cask\ *)     [ ! -d "$PREFIX/Caskroom/${name%@latest}" ] && [ ! -d "$PREFIX/Caskroom/${name%@latest}@latest" ] || continue ;;     # claude-code กับ claude-code@latest ลงคู่กันไม่ได้ มีตัวไหนก็พอ
        esac
        echo "$line"
    done < "$HERE/Brewfile"
}

missing_manual() {
    local line name
    while IFS= read -r line; do
        case $line in "# manual: "*) line=${line#"# manual: "}; name=${line%% | *} ;; *) continue ;; esac
        [ -d "/Applications/$name.app" ] || echo "$name (${line#* | })"
    done < "$HERE/Brewfile"
}

# ใส่ cask เพื่อลงเฉพาะแอปและโปรแกรมที่ macOS อาจถามที่หน้าจอ
setup_brew() {
    if [ ! -x "$PREFIX/bin/brew" ]; then
        info "ลง Homebrew"
        if [ "$DRY" = yes ]; then echo "+ ตัวติดตั้งจาก https://brew.sh"
        else NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"; fi
    fi
    local lines; lines=$(missing_lines | grep "^${1:-}" || true)
    if [ -z "$lines" ]; then
        if [ -n "${1:-}" ]; then info "แอปใน Brewfile ครบแล้ว"; else info "แอปและเครื่องมือใน Brewfile ครบแล้ว"; fi
    else
        info "จะลง $(echo "$lines" | wc -l | tr -d ' ') รายการ"
        echo "$lines" | sed 's/^/    /'
        if [ "$DRY" = no ]; then
            stage
            echo "$lines" > "$STAGE/Brewfile"; chmod 644 "$STAGE/Brewfile"
            brew_run bundle install --no-upgrade --file "$STAGE/Brewfile" || todo "มีบางตัวลงไม่สำเร็จ ดูข้อความข้างบน แล้วรัน machine ใหม่"
        fi
    fi
}

# macOS กักโปรแกรมที่ brew เพิ่งโหลดไว้จนกว่าจะมีคนกด Open ที่หน้าจอ ถ้าเรียกผ่าน SSH หรือ Orca จะค้างเงียบๆ
# พิมพ์ที่อยู่ของตัวที่ยังติดป้ายกักไว้ บิต 0x40 แปลว่ามีคนกดอนุญาตแล้ว แต่คำสั่งที่ไม่ใช่ .app อาจอนุญาตแล้วโดยป้ายไม่เปลี่ยน
flagged_programs() {
    local line name f q
    while IFS= read -r line; do
        case $line in cask\ *) name=${line#*\"}; name=${name%%\"*} ;; *) continue ;; esac
        case $line in
            *"# app: "*) set -- "/Applications/${line##*# app: }.app" ;;
            *)           name=${name##*/}; name=${name%@latest}
                         set -- "$PREFIX/Caskroom/$name"/*/* "$PREFIX/Caskroom/$name@latest"/*/* ;;
        esac
        for f in "$@"; do
            q=$(xattr -p com.apple.quarantine "$f" 2>/dev/null) || continue
            [ -d "$f" ] || [ -x "$f" ] || continue
            [ $(( 0x${q%%;*} & 0x40 )) -ne 0 ] || echo "$f"
        done
    done < "$HERE/Brewfile"
}

# คำสั่งที่ถูกกักจะค้าง จึงรอแค่ 5 วินาที
runs_ok() { perl -e 'alarm 5; exec @ARGV or exit 1' "$1" --version </dev/null >/dev/null 2>&1; }

# ปลดเฉพาะตัวที่ลายเซ็นถูกต้องและ Apple ตรวจแล้ว (notarized) ตัวอื่นให้เจ้าของเครื่องเปิดเองที่หน้าจอ
release_held() {
    local f released=no
    while IFS= read -r f; do
        [ -n "$f" ] || continue
        if codesign --verify --strict --check-notarization -R="notarized" "$f" 2>/dev/null; then     # ไฟล์ที่เพิ่งโหลดต้องถาม Apple ออนไลน์
            info "ปลดการกักของ macOS: $f"
            if run sudo -n xattr -dr com.apple.quarantine "$f"; then released=yes; else todo "เปิดที่หน้าจอหนึ่งครั้งแล้วกด Open: $f"; fi
        elif [ -d "$f" ] || ! runs_ok "$f"; then
            todo "เปิดที่หน้าจอหนึ่งครั้งแล้วกด Open: $f"
        fi
    done <<< "$(flagged_programs)"
    # ตัวที่เคยถูกเรียกไปแล้วยังรอคำตอบจากหน้าต่างเก่า แม้ปลดแล้วก็ยังค้าง ปิดตัวแสดงหน้าต่าง แล้ว macOS จะเปิดใหม่เอง
    [ "$released" = no ] || run sudo -n pkill -9 -x CoreServicesUIAgent || true
}

# ถ้าไม่ระบุ interface "vnstat -l" จะจับ gif0 ซึ่งไม่มีข้อมูลวิ่ง จึงชี้ไปที่ตัวที่ออกเน็ตอยู่ ไม่แก้ถ้าตั้งไว้แล้ว
setup_vnstat() {
    local conf=$PREFIX/etc/vnstat.conf i
    grep -q '^;Interface ""' "$conf" 2>/dev/null || return 0
    i=$(route -n get default 2>/dev/null | awk '/interface:/ {print $2}')
    case $i in en[0-9]*) ;; *) return 0 ;; esac     # ต่อผ่าน VPN อยู่ จะไม่รู้ว่าตัวจริงคือตัวไหน
    info "vnstat: ใช้ $i"
    run as_user "$(stat -f %Su "$PREFIX")" sed -i '' "s/^;Interface \"\"/Interface \"$i\"/" "$conf"
}

# ---------- RustDesk ----------

# บางตัวเลือกที่ RustDesk ไม่รู้จักจะเปิดหน้าต่างแอปค้างไว้ จึงจำกัดเวลา
rd_option() { sudo -n perl -e 'alarm 10; exec @ARGV' "$RD" --option "$@" 2>/dev/null | tr -d '\r\n'; }
rd_service() { [ -f /Library/LaunchDaemons/com.carriez.RustDesk_service.plist ] && [ -f /Library/LaunchAgents/com.carriez.RustDesk_server.plist ]; }
# จำนวนสิทธิ์ที่เปิดแล้ว ต้องได้ 2 หรือ ? ถ้า terminal นี้ไม่มีสิทธิ์อ่าน
rd_permissions() {
    sudo -n sqlite3 "file:/Library/Application Support/com.apple.TCC/TCC.db?mode=ro" \
        "select count(*) from access where client='com.carriez.rustdesk' and auth_value=2 and service in ('kTCCServiceScreenCapture','kTCCServiceAccessibility')" 2>/dev/null || echo '?'
}

setup_rustdesk() {
    local line key value
    [ -x "$RD" ] || { todo "ยังไม่มี RustDesk"; return 0; }
    if ! rd_service; then
        todo "RustDesk: เปิดแอปแล้วกดติดตั้ง service"
    elif [ ! -f "$RD_CONF" ]; then
        info "RustDesk: ไม่มี rustdesk.conf จึงไม่เปลี่ยนค่าเซิร์ฟเวอร์"
    else
        # แยกที่ = ตัวแรกเอง เพราะ IFS='=' จะตัด = ท้าย key ทิ้ง
        while IFS= read -r line; do
            key=${line%%=*} value=${line#*=}
            case " $RD_KEYS " in *" $key "*) ;; *) continue ;; esac
            [ "$(rd_option "$key")" != "$value" ] || continue
            info "RustDesk: ตั้ง $key"
            [ "$DRY" = no ] || continue
            rd_option "$key" "$value" >/dev/null
            [ "$(rd_option "$key")" = "$value" ] || todo "RustDesk: ตั้ง $key ไม่สำเร็จ ให้ตั้งในแอป"
        done < "$RD_CONF"
        info "RustDesk: ตรวจค่าเซิร์ฟเวอร์แล้ว"
    fi
    case $(rd_permissions) in
        2) ;;
        *) todo "RustDesk: เปิด Screen Recording และ Accessibility ใน System Settings → Privacy & Security" ;;
    esac
}

cmd_save_rustdesk() {
    local key value
    need_sudo
    [ -x "$RD" ] || die "เครื่องนี้ไม่มี RustDesk"
    (umask 077; : > "$RD_CONF")
    for key in $RD_KEYS; do
        value=$(rd_option "$key")
        [ -z "$value" ] || echo "$key=$value" >> "$RD_CONF"
    done
    info "เก็บ $(grep -c = "$RD_CONF") ค่าไว้ที่ $RD_CONF ไม่มีรหัสผ่าน และ git ไม่เก็บไฟล์นี้"
}

# ---------- ผู้ใช้ ----------

cmd_user() {
    local user=${1:-} failed=""
    [ -n "$user" ] || die "วิธีใช้: user USER"
    need_sudo
    [[ $user =~ ^[A-Za-z0-9_][A-Za-z0-9._-]*$ ]] && [ "$(user_uid "$user")" -ge 501 ] 2>/dev/null || die "ไม่มีผู้ใช้ $user"
    if [ "$DRY" = yes ]; then echo "+ เปิดให้ $user SSH ได้ สร้าง $SHARE ถ้ายังไม่มี เพิ่มเข้ากลุ่ม $GROUP ตั้ง bash, prompt และฟอนต์ terminal แล้วลง Rust กับ dsh"; return 0; fi
    stage
    user_ssh "$user"    || failed="$failed SSH"
    user_shared "$user" || failed="$failed โฟลเดอร์ร่วม"
    user_font "$user"  || failed="$failed ฟอนต์"
    user_rust "$user"  || failed="$failed Rust"
    user_dsh "$user"   || failed="$failed dsh"
    user_shell "$user" || failed="$failed shell"     # ท้ายสุด เพราะ Orca ที่เปิดอยู่จะใช้ shell ไม่ตรงกันจนกว่าจะเริ่มใหม่
    [ -z "$failed" ] || { echo "$user: ยังไม่สำเร็จ:$failed" >&2; return 1; }
}

# เครื่องสำหรับ dev ทุกบัญชีต้อง SSH ได้ ถ้าไม่มีกลุ่มนี้แปลว่า Remote Login เปิดให้ All users อยู่แล้ว
SSH_GROUP=com.apple.access_ssh
ssh_blocked() { dscl . -read "/Groups/$SSH_GROUP" PrimaryGroupID >/dev/null 2>&1 && ! in_group "$1" "$SSH_GROUP"; }
user_ssh() {
    ssh_blocked "$1" || return 0
    info "$1: เปิดให้ SSH ได้"
    sudo -n dseditgroup -o edit -a "$1" -t user "$SSH_GROUP"
}

# init รันซ้ำได้ ถ้ามีโฟลเดอร์แล้วจะแค่ตั้งสิทธิ์ให้ถูก ไม่แตะไฟล์ข้างใน
user_shared() {
    local user=$1
    info "$user: โฟลเดอร์ร่วม $SHARE"
    sudo -n "$REPO/share-user/mac-user.sh" init 2>&1 | sed 's/^/    /' || return 1
    if in_group "$user" "$GROUP"; then echo "    อยู่ในกลุ่ม $GROUP แล้ว"; return 0; fi
    sudo -n dseditgroup -o edit -a "$user" -t user "$GROUP" || return 1
    echo "    เพิ่มเข้ากลุ่ม $GROUP แล้ว ถ้า $user เปิดใช้งานค้างอยู่ ให้ออกแล้วเข้าใหม่"
}

# ใช้ bash จาก Homebrew เป็น shell หลักให้เหมือน Linux ไฟล์ตั้งค่าที่มีอยู่แล้วจะไม่ถูกแก้
user_shell() {
    local user=$1 old
    info "$user: bash และ prompt"
    if [ ! -x "$BASH_BIN" ]; then echo "    ยังไม่มี $BASH_BIN ข้าม"; return 0; fi
    as_user "$user" /bin/bash -s -- "$STAGE" "$PREFIX" "$BLE_COMMIT" <<'SH' || return 1
set -euo pipefail
stage=$1 prefix=$2 ble=$3; cd ~
export PATH="$prefix/bin:$PATH"
add() {   # ไฟล์, ข้อความที่แปลว่ามีแล้ว, ไฟล์ที่จะต่อท้าย
    if grep -qE "$2" "$1" 2>/dev/null; then echo "    ~/$1 มีอยู่แล้ว ($4)"
    else cat "$3" >> "$1"; echo "    เพิ่มใน ~/$1 ($4)"; fi
}
add .bashrc 'brew shellenv|/opt/homebrew/bin' "$stage/bashrc" "path"
if [ -x "$prefix/bin/oh-my-posh" ]; then
    mkdir -p .config/oh-my-posh
    [ -f .config/oh-my-posh/paradox.omp.json ] || cp "$stage/paradox.omp.json" .config/oh-my-posh/
    add .bashrc 'oh-my-posh init' "$stage/bashrc-terminal" "prompt"
else
    echo "    ยังไม่มี Oh My Posh ข้าม prompt"
fi
if grep -q '>>> mac-multiuser-setup$' .bashrc 2>/dev/null && ! grep -q 'export LANG=' .bashrc; then
    perl -i -pe 'print "export LANG=\"\${LANG:-en_US.UTF-8}\"\n" if /^export NPM_CONFIG_PREFIX=/' .bashrc
    echo "    เพิ่มค่าภาษาใน ~/.bashrc"
fi
# บัญชีที่ตั้งก่อน 2026-12-25 โหลด ble.sh ใน Orca ด้วย ทำให้ agent ที่ Orca เปิดค้าง
if grep -qF 'if [[ -r ~/.local/share/blesh/ble.sh ]]' .bashrc 2>/dev/null; then
    sed -i '' 's#if \[\[ -r ~/.local/share/blesh/ble.sh \]\]#if [[ -z ${ORCA_PANE_KEY-}${ORCA_TERMINAL_HANDLE-} \&\& -r ~/.local/share/blesh/ble.sh ]]#' .bashrc
    echo "    แก้ ~/.bashrc ไม่ให้โหลด ble.sh ใน Orca"
fi
add .bash_profile 'bashrc' "$stage/bash_profile" "เรียก ~/.bashrc"
if [ -r .local/share/blesh/ble.sh ]; then echo "    มี ble.sh อยู่แล้ว"
elif ! command -v gmake gawk >/dev/null; then echo "    ยังไม่มี make หรือ gawk จาก Homebrew ข้าม ble.sh"
else
    src=$(mktemp -d); trap 'rm -rf "$src"' EXIT
    {
        git -C "$src" init -q &&
        git -C "$src" remote add origin https://github.com/akinomyoga/ble.sh.git &&
        git -C "$src" fetch -q --depth 1 origin "$ble" &&
        git -C "$src" checkout -q FETCH_HEAD &&
        git -C "$src" submodule --quiet update --init --recursive --depth 1 &&
        gmake -C "$src" install PREFIX="$HOME/.local"
    } </dev/null >"$src.log" 2>&1 || { tail -5 "$src.log"; rm -f "$src.log"; echo "    ลง ble.sh ไม่สำเร็จ"; exit 1; }
    rm -f "$src.log"; echo "    ลง ble.sh แล้ว"
fi
SH
    old=$(user_login_shell "$user")
    if [ "$old" = "$BASH_BIN" ]; then echo "    shell หลักเป็น bash อยู่แล้ว"; return 0; fi
    # ถ้าไฟล์ตั้งค่าพังแล้วยังเปลี่ยน shell เจ้าของบัญชีจะ SSH เข้าไม่ได้
    as_user "$user" "$BASH_BIN" -lc true </dev/null >/dev/null 2>&1 || { echo "    เปิด bash ไม่ผ่าน จึงยังไม่เปลี่ยน shell"; return 1; }
    grep -qxF "$BASH_BIN" /etc/shells || echo "$BASH_BIN" | sudo -n tee -a /etc/shells >/dev/null || return 1
    sudo -n dscl . -create "/Users/$user" UserShell "$BASH_BIN" || return 1
    echo "    เปลี่ยน shell หลักจาก $old เป็น bash มีผลกับ terminal ที่เปิดใหม่"
    [ -z "$(orca_old_shell "$user")" ] || echo "    Orca remote ของ $user ยังใช้ shell เดิม ต้องเริ่มใหม่ ดู orca/README.md"
}

user_font() {
    local user=$1 mode=--no-prompt
    if [ ! -f "$FONT_FILE" ]; then
        info "$user: ยังไม่มีฟอนต์ใน /Library/Fonts ข้ามการตั้งฟอนต์"; return 0
    fi
    info "$user: ฟอนต์ terminal"
    # กด Allow ได้เฉพาะตอนรันจากหน้าจอของเราเอง ถ้าผ่าน SSH หรือ Orca จะรอหน้าต่างที่ไม่มีใครเห็น
    if [ "$user" = "$ME" ] && [ "$(launchctl managername)" = Aqua ]; then mode=""; fi
    as_user "$user" /bin/bash "$STAGE/mac-font.sh" terminal $mode 2>&1 | sed 's/^/    /'
}

# rustup ใช้ร่วมกันจาก Homebrew แต่ตัวภาษาอยู่ใน home ของแต่ละคน ถ้ามี toolchain อยู่แล้วจะไม่แตะ
user_rust() {
    local user=$1
    info "$user: Rust"
    as_user "$user" /bin/bash -s -- "$PREFIX" <<'SH'
set -euo pipefail
prefix=$1; cd ~
export PATH="$prefix/opt/rustup/bin:$PATH"
if [ ! -x "$prefix/opt/rustup/bin/rustup" ]; then echo "    ยังไม่มี rustup ข้าม Rust"; exit 0; fi
# ดูที่ไฟล์จริง เพราะ rustup default ตอบว่า stable แม้ยังไม่ได้ลง
if ls .rustup/toolchains/*/bin/rustc >/dev/null 2>&1; then echo "    มี $(ls .rustup/toolchains | tr '\n' ' ')อยู่แล้ว"; exit 0; fi
echo "    กำลังลง stable พร้อม clippy และ rustfmt"
{
    rustup set profile minimal
    rustup default stable
    rustup component add clippy rustfmt
} </dev/null 2>&1 | sed -n 's/^error/    error/p'
echo "    ลงแล้ว $(rustc --version </dev/null)"
SH
}

# ลงใน home ของแต่ละคน ไม่แตะรุ่นที่มีอยู่แล้ว ส่วน gateway และ token เจ้าของบัญชีใส่เองตาม dsh/README.md
user_dsh() {
    local user=$1
    info "$user: dsh"
    # </dev/null กันไม่ให้ npm กับ dsh อ่านสคริปต์ที่ส่งเข้ามาทาง stdin
    as_user "$user" /bin/bash -s -- "$PREFIX" "$DSH_VERSION" <<'SH'
set -eu
prefix=$1 version=$2; cd ~
export PATH="$prefix/bin:$PATH"
if [ ! -x "$prefix/bin/npm" ]; then echo "    ยังไม่มี Node.js ข้าม dsh"; exit 0; fi
have=$(.local/bin/dsh --version 2>/dev/null </dev/null || true)
if [ -n "$have" ]; then echo "    มีรุ่น $have อยู่แล้ว"; exit 0; fi
echo "    กำลังลงรุ่น $version ใช้พื้นที่ราว 750 MB และเวลาหลายนาที"
npm install -g --prefix "$HOME/.local" --no-audit --no-fund --loglevel=error "@deepseek-ai/dsh@$version" </dev/null
echo "    ลงแล้ว รุ่น $(.local/bin/dsh --version </dev/null)"
SH
}

# ---------- เข้าจากระยะไกล ----------

# สวิตช์ใน Sharing ต้องตั้งที่หน้าจอ จึงแค่ตรวจ พิมพ์เฉพาะข้อที่ยังไม่ถูก ดู setup/README.md ข้อ 2
remote_problems() {
    local prefs=/Library/Preferences/com.apple.RemoteManagement
    listening()   { nc -z -G 2 127.0.0.1 "$1" >/dev/null 2>&1; }
    switched_on() { [ "$(sudo -n defaults read "$prefs" "$1" 2>/dev/null)" = 1 ]; }
    if listening 3283 || [ -e "/Library/Application Support/Apple/Remote Desktop/RemoteManagement.launchd" ]; then
        echo "Remote Management เปิดอยู่ ผู้ใช้อื่นอาจดูหรือคุมจอของ admin ได้ ให้ปิด"
    fi
    listening 22 || echo "Remote Login ปิดอยู่ จึง SSH เข้าไม่ได้"
    if listening 5900; then
        ! switched_on ScreenSharingReqPermEnabled || echo "Screen Sharing: ปิด Anyone may request permission to control screen"
        ! switched_on VNCLegacyConnectionsEnabled || echo "Screen Sharing: ปิด VNC viewers may control screen with password"
    fi
}

# ---------- ทั้งเครื่อง ----------

# ทุกอย่างที่ต้องมีคนกดที่หน้าจออยู่ในนี้ เพื่อให้ทำจบตั้งแต่ตอนที่ยังมีคนอยู่
screen_todo() {
    local line c
    release_held
    for c in claude agy copilot; do
        [ "$DRY" = yes ] || [ ! -x "$PREFIX/bin/$c" ] || runs_ok "$PREFIX/bin/$c" || todo "$c ยังเปิดไม่ได้ ดูว่ามีหน้าต่างถามที่หน้าจอไหม แล้วกด Open"
    done
    setup_rustdesk
    while IFS= read -r line; do [ -z "$line" ] || todo "Sharing: $line"; done <<< "$(remote_problems)"
}

screen_steps() {
    [ "$(id -u)" -ne 0 ] || die "ไม่ต้องใส่ sudo ข้างหน้า Homebrew ไม่ยอมให้ root ลง"
    dseditgroup -o checkmember -m "$ME" admin >/dev/null || die "$ME ไม่ใช่ admin"
    need_sudo
    info "ไม่ให้เครื่องหลับ และเปิดเองหลังไฟดับ"
    run sudo -n pmset -a sleep 0 autorestart 1
    setup_brew cask
    screen_todo
}

show_manual() {
    local line; line=$(missing_manual)
    [ -z "$line" ] || { echo "ถ้าจะใช้ ให้ลงเอง"; echo "$line" | sed 's/^/  - /'; }
}

cmd_screen() {
    screen_steps
    echo; show_manual
    if [ -n "$TODO" ]; then
        echo "ต้องกดที่หน้าจอตอนนี้ แล้วรัน screen อีกครั้ง"; printf '%s' "$TODO"; return 3
    fi
    info "ไม่เหลืออะไรที่ต้องกดแล้ว รัน machine ต่อได้โดยไม่ต้องมีคนอยู่"
}

cmd_machine() {
    screen_steps
    if [ -n "$TODO" ]; then echo; echo "ยังมีงานที่ต้องกดที่หน้าจอ ทำระหว่างที่รอได้เลย"; printf '%s' "$TODO"; echo; fi
    TODO=""
    setup_brew
    setup_vnstat
    info "ฟอนต์"
    run "$REPO/font/mac-font.sh" install
    cmd_user "$ME" || todo "บัญชี $ME ยังตั้งไม่ครบ ดูข้อความข้างบน แล้วรัน machine ใหม่"
    screen_todo          # ตรวจซ้ำ เพราะระหว่างนั้นอาจมีคนกดไปแล้ว
    echo; show_manual
    if [ -n "$TODO" ]; then echo "ยังต้องทำเอง"; printf '%s' "$TODO"; else info "ครบแล้ว"; fi
}

cmd_check() {
    local problems=0 line user out old
    ok()  { echo "ok    $*"; }
    bad() { echo "FAIL  $*"; problems=$((problems + 1)); }
    need_sudo
    if [ -x "$PREFIX/bin/brew" ]; then ok "Homebrew เป็นของ $(stat -f %Su "$PREFIX")"; else bad "ยังไม่มี Homebrew"; fi
    line=$(missing_lines; missing_manual)
    if [ -z "$line" ]; then ok "แอปและเครื่องมือครบตาม Brewfile"; else bad "ยังไม่ได้ลง"; echo "$line" | sed 's/^/        /'; fi
    line=$(flagged_programs | while IFS= read -r user; do [ -d "$user" ] || runs_ok "$user" || echo "$user"; done)
    if [ -z "$line" ]; then ok "ไม่มีคำสั่งที่ macOS กักไว้"
    else bad "macOS กักไว้ เรียกผ่าน SSH หรือ Orca แล้วจะค้าง รัน screen หรือเปิดที่หน้าจอแล้วกด Open"; echo "$line" | sed 's/^/        /'; fi
    if [ -f "$FONT_FILE" ]; then ok "ฟอนต์อยู่ใน /Library/Fonts"; else bad "ยังไม่มีฟอนต์ใน /Library/Fonts"; fi
    if [ "$(pmset -g custom | awk '$1 == "sleep" {print $2}' | sort -u)" = 0 ]; then ok "เครื่องไม่หลับเอง"; else bad "เครื่องยังหลับเองได้"; fi
    if [[ $(ls -lde "$SHARE" 2>/dev/null) == *"group:$GROUP allow"*"file_inherit,directory_inherit"* ]]; then ok "โฟลเดอร์ร่วม $SHARE พร้อมใช้"
    else bad "โฟลเดอร์ร่วม $SHARE ยังไม่มีหรือสิทธิ์ไม่ครบ แก้ด้วย sudo share-user/mac-user.sh init"; fi
    line=$(remote_problems)
    if [ -z "$line" ]; then ok "Remote Login เปิดอยู่ และไม่มีทางดูจอของคนอื่นโดยไม่ได้รับอนุญาต"
    else bad "การเข้าจากระยะไกลยังตั้งไม่ครบ ดู setup/README.md ข้อ 2"; echo "$line" | sed 's/^/        /'; fi
    if rd_service; then ok "RustDesk service ลงแล้ว"; else bad "RustDesk service ยังไม่ได้ลง"; fi
    case $(rd_permissions) in
        2)   ok "RustDesk มี Screen Recording และ Accessibility" ;;
        \?)  echo "-     อ่านสิทธิ์ของ RustDesk ไม่ได้ ดูที่ System Settings → Privacy & Security" ;;
        *)   bad "RustDesk ยังไม่มี Screen Recording หรือ Accessibility" ;;
    esac
    stage
    for user in $(all_users); do
        out=$(as_user "$user" /bin/bash "$STAGE/mac-font.sh" check 2>&1 | grep '^FAIL' | sed 's/^FAIL  //' || true)
        [ "$(user_login_shell "$user")" = "$BASH_BIN" ] || out="$out"$'\n'"shell หลักยังไม่ใช่ bash จาก Homebrew"
        as_user "$user" grep -q 'oh-my-posh init' "/Users/$user/.bashrc" 2>/dev/null || out="$out"$'\n'"ยังไม่มี Oh My Posh ใน ~/.bashrc"
        as_user "$user" test -x "/Users/$user/.local/bin/dsh" 2>/dev/null || out="$out"$'\n'"ยังไม่มี dsh"
        [ ! -x "$PREFIX/opt/rustup/bin/rustup" ] || as_user "$user" /bin/sh -c 'cd && ls .rustup/toolchains/*/bin/rustc' >/dev/null 2>&1 || out="$out"$'\n'"ยังไม่มี Rust"
        old=$(orca_old_shell "$user"); [ -z "$old" ] || out="$out"$'\n'"Orca remote ยังใช้ $old ต้องเริ่มใหม่ ดู orca/README.md"
        # เหมือน SSH จากเครื่องที่ไม่ส่งค่าภาษามา
        [ ! -x "$BASH_BIN" ] || [ -n "$(as_user "$user" env -i HOME="/Users/$user" USER="$user" PATH=/usr/bin:/bin "$BASH_BIN" -lc 'echo "${LANG-}"' </dev/null 2>/dev/null | tail -1)" ] ||
            out="$out"$'\n'"ยังไม่ได้ตั้งภาษา (LANG) ใน ~/.bashrc SSH เข้ามาจะมีคำเตือน"
        ! ssh_blocked "$user" || out="$out"$'\n'"SSH เข้าไม่ได้ เพราะไม่อยู่ในรายชื่อของ Remote Login"
        in_group "$user" "$GROUP" || out="$out"$'\n'"ยังไม่อยู่ในกลุ่ม $GROUP จึงใช้โฟลเดอร์ร่วมไม่ได้"
        if [ -z "$out" ]; then ok "$user: โฟลเดอร์ร่วม, terminal, Rust และ dsh ครบ"
        else bad "$user: แก้ด้วย mac-setup.sh user $user"; echo "$out" | sed '/^$/d; s/^/        /'; fi
    done
    [ "$problems" -eq 0 ] || { echo; echo "พบ $problems เรื่องที่ควรแก้"; return 1; }
}

usage() { sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; }

if [ "${1:-}" = --background ]; then
    shift; perl -MPOSIX -e 'fork && exit; setsid; exec @ARGV' "$HERE/${0##*/}" "$@" >"$HOME/mac-setup.log" 2>&1 </dev/null
    echo "ทำต่อเบื้องหลังแล้ว ดูผล: tail -f ~/mac-setup.log"; exit 0
fi
if [ "${1:-}" = --dry-run ]; then DRY=yes; shift; fi
cmd=${1:-help}; [ $# -eq 0 ] || shift
case $cmd in
    screen)        cmd_screen ;;
    machine)       cmd_machine ;;
    user)          cmd_user "$@" ;;
    save-rustdesk) cmd_save_rustdesk ;;
    check)         cmd_check ;;
    help|-h|--help) usage ;;
    *) usage >&2; exit 1 ;;
esac
