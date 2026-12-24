#!/bin/bash
# ลงฟอนต์ชุดเดียวกับ window-dev-tool-installer และตั้งให้แอป terminal ใช้ (ใช้ได้กับ bash 3.2 ที่ติดมากับ macOS)
#
#   mac-font.sh install [--user]   ลงให้ทุกบัญชีใน /Library/Fonts (บัญชี admin) หรือ --user ลงเฉพาะบัญชีเรา
#   mac-font.sh terminal [--no-prompt]
#                                  ตั้งฟอนต์ใน Terminal, VS Code และ Ghostty ของบัญชีเรา
#                                  --no-prompt ไม่ขอสิทธิ์คุม Terminal ถ้าเปิด Terminal อยู่จะไม่ตั้งให้
#   mac-font.sh check              ดูว่าลงครบไหม และแต่ละแอปใช้ฟอนต์อะไร
#
# รันซ้ำได้ ไม่ต้องใส่ sudo
set -euo pipefail
export LC_ALL=C PATH=/usr/bin:/bin:/usr/sbin:/sbin

FAMILY="CaskaydiaMono Nerd Font"     # ชื่อที่ VS Code และ Ghostty รู้จัก
PS_NAME=CaskaydiaMonoNF-Regular      # ฟอนต์เดียวกัน แต่เป็นชื่อที่ Terminal รู้จัก
VSCODE_SIZE=13
# ลงแค่ 4 ไฟล์นี้จาก 10 ไฟล์ใน zip ที่เหลือใช้ชื่อฟอนต์ซ้ำกัน และชุด THSARABUNIT๙ แสดงเลขอารบิกเป็นเลขไทย
SARABUN=("THSarabun.ttf" "THSarabun Bold.ttf" "THSarabun Italic.ttf" "THSarabun BoldItalic.ttf")

HERE=$(cd "$(dirname "$0")" && pwd -P)
VSCODE_APP="/Applications/Visual Studio Code.app"
VSCODE_JSON="$HOME/Library/Application Support/Code/User/settings.json"
GHOSTTY=/Applications/Ghostty.app/Contents/MacOS/ghostty
GHOSTTY_DIR="$HOME/Library/Application Support/com.mitchellh.ghostty"
TMP=""
trap '[ -z "$TMP" ] || rm -rf "$TMP"' EXIT

die()  { echo "error: $*" >&2; exit 1; }
info() { echo "==> $*"; }
# JavaScript ที่ติดมากับ macOS จึงไม่ต้องลง Node.js หรือ Python ก่อน
js()   { osascript -l JavaScript - "$@"; }

# macOS หาฟอนต์ให้เฉพาะโปรแกรมใน session หน้าจอ ถ้าเข้าทาง SSH หรือรันผ่าน sudo จะหาไม่เจอแม้ลงแล้ว
# จึงส่งที่อยู่ของไฟล์ไปให้ JavaScript โหลดเองเมื่อหาไม่เจอ
font_file() {
    local file dir
    case $1 in "$PS_NAME") file=CaskaydiaMonoNerdFont-Regular.ttf ;; THSarabunPSK) file=${SARABUN[0]} ;; *) return 0 ;; esac
    for dir in "$HOME/Library/Fonts" /Library/Fonts; do
        if [ -f "$dir/$file" ]; then echo "$dir/$file"; return 0; fi
    done
}

# ไฟล์ของฟอนต์ที่ macOS หยิบมาใช้ ไม่พิมพ์อะไรถ้ายังไม่ได้ลง ใส่ --no-load ถ้าอยากรู้ว่า macOS หาเจอเองหรือยัง
font_path() {
    js "$1" "$([ "${2:-}" = --no-load ] || font_file "$1")" <<'JS'
ObjC.import('AppKit')
ObjC.import('CoreText')
function run([name, file]) {
    let font = $.NSFont.fontWithNameSize(name, 12)
    if (font.isNil() && file) {
        $.CTFontManagerRegisterFontsForURL($.NSURL.fileURLWithPath(file), 1, null)   // 1 = เฉพาะโปรเซสนี้
        font = $.NSFont.fontWithNameSize(name, 12)
    }
    return font.isNil() ? '' : ObjC.unwrap(font.fontDescriptor.objectForKey('NSCTFontFileURLAttribute').path)
}
JS
}

# ฟอนต์ของโปรไฟล์เริ่มต้น (หรือโปรไฟล์ในคีย์ที่ระบุ) อ่านจากไฟล์ตั้งค่า จึงไม่ต้องขอสิทธิ์ควบคุม Terminal
terminal_font() {
    js "${1:-Default Window Settings}" 2>/dev/null <<'JS' || true
ObjC.import('Foundation')
function run([key]) {
    const prefs = $.NSUserDefaults.alloc.initWithSuiteName('com.apple.Terminal')
    const profile = prefs.dictionaryForKey('Window Settings').objectForKey(prefs.stringForKey(key))
    const font = $.NSPropertyListSerialization.propertyListWithDataOptionsFormatError(profile.objectForKey('Font'), 0, null, null)
    return ObjC.deepUnwrap(font.objectForKey('$objects')).find(o => typeof o === 'string' && o !== '$null')
}
JS
}

vscode_font() {
    [ ! -f "$VSCODE_JSON" ] || sed -n 's/^[[:space:]]*"terminal\.integrated\.fontFamily"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$VSCODE_JSON"
}

# ไฟล์ที่ Ghostty อ่านเป็นลำดับสุดท้าย ค่าในไฟล์นี้จึงชนะไฟล์อื่น
ghostty_config() {
    local f last="" xdg="${XDG_CONFIG_HOME:-$HOME/.config}/ghostty"
    for f in "$xdg/config" "$xdg/config.ghostty" "$GHOSTTY_DIR/config" "$GHOSTTY_DIR/config.ghostty"; do
        if [ -f "$f" ]; then last=$f; fi
    done
    echo "$last"
}

ghostty_font() { "$GHOSTTY" +show-config | awk -F ' = ' '$1 == "font-family" && !seen++ {print $2}'; }

# เขียนลงไฟล์ตั้งค่าตรงๆ ไม่ต้องขอสิทธิ์และไม่ต้องล็อกอินหน้าจอ ใช้ได้เฉพาะตอนที่ไม่ได้เปิด Terminal
# เพราะ Terminal ที่เปิดอยู่จะเขียนค่าเดิมทับ บัญชีใหม่ยังไม่มีโปรไฟล์ จึงเริ่มจากชุดที่ติดมากับแอป
write_terminal() {
    js "$PS_NAME" "/System/Applications/Utilities/Terminal.app/Contents/Resources/Initial Settings" "$(font_file "$PS_NAME")" <<'JS'
ObjC.import('AppKit')
ObjC.import('CoreText')
function run([fontName, builtin, file]) {
    if (file && $.NSFont.fontWithNameSize(fontName, 12).isNil()) $.CTFontManagerRegisterFontsForURL($.NSURL.fileURLWithPath(file), 1, null)
    const load = file => $.NSDictionary.dictionaryWithContentsOfFile(`${builtin}/${file}`)
    const prefs = $.NSUserDefaults.alloc.initWithSuiteName('com.apple.Terminal')
    const profiles = $.NSMutableDictionary.alloc.init
    const saved = prefs.dictionaryForKey('Window Settings')
    if (!saved.isNil()) profiles.addEntriesFromDictionary(saved)
    for (const key of ['Default Window Settings', 'Startup Window Settings']) {
        let name = prefs.stringForKey(key)
        if (name.isNil()) name = load('settings.plist').objectForKey('Default Settings')
        const profile = $.NSMutableDictionary.alloc.init
        const old = profiles.objectForKey(name)
        const source = old.isNil() ? load(`${ObjC.unwrap(name)}.terminal`) : old
        if (source.isNil()) throw new Error(`ไม่พบโปรไฟล์ ${ObjC.unwrap(name)}`)
        profile.addEntriesFromDictionary(source)
        let size = 12
        const data = profile.objectForKey('Font')
        if (!data.isNil()) {
            const font = $.NSKeyedUnarchiver.unarchivedObjectOfClassFromDataError($.NSFont.class, data, null)
            if (!font.isNil()) size = font.pointSize
        }
        const font = $.NSFont.fontWithNameSize(fontName, size)
        if (font.isNil()) throw new Error(`โหลดฟอนต์ ${fontName} ไม่ได้`)
        profile.setObjectForKey($.NSKeyedArchiver.archivedDataWithRootObjectRequiringSecureCodingError(font, true, null), 'Font')
        profile.setObjectForKey('Window Settings', 'type')
        profiles.setObjectForKey(profile, name)
        prefs.setObjectForKey(name, key)
    }
    prefs.setObjectForKey(profiles, 'Window Settings')
    prefs.synchronize
}
JS
}

set_terminal() {
    if [ "$(terminal_font)" = "$PS_NAME" ] && [ "$(terminal_font 'Startup Window Settings')" = "$PS_NAME" ]; then
        info "Terminal: ใช้ฟอนต์นี้อยู่แล้ว"; return
    fi
    if ! pgrep -qx -u "$(id -u)" Terminal; then
        info "Terminal: เขียนลงโปรไฟล์เริ่มต้น"
        write_terminal >/dev/null; return
    fi
    if [ "${1:-}" = --no-prompt ]; then
        echo "Terminal เปิดอยู่ จึงยังไม่ได้ตั้ง ปิด Terminal แล้วรันใหม่" >&2; return
    fi
    info "Terminal: ถ้า macOS ถามว่าให้ควบคุม Terminal ได้ไหม ให้กด Allow"
    # ปกติ AppleScript รอแค่ 2 นาที ซึ่งอาจหมดก่อนมีคนกด Allow
    osascript - "$PS_NAME" >/dev/null <<'AS' && return
on run {fontName}
    with timeout of 600 seconds
        tell application "Terminal"
            set font name of default settings to fontName
            set font name of startup settings to fontName
        end tell
    end timeout
end run
AS
    echo "ตั้ง Terminal ไม่ได้ เปิดสิทธิ์ที่ System Settings → Privacy & Security → Automation แล้วรันใหม่" >&2
}

set_vscode() {
    info "VS Code: $VSCODE_JSON"
    mkdir -p "${VSCODE_JSON%/*}"
    [ -s "$VSCODE_JSON" ] || echo '{}' > "$VSCODE_JSON"
    # settings.json ที่มี comment จะอ่านเป็น JSON ไม่ได้ ปล่อยให้แก้เองดีกว่าเขียนทับจน comment หาย
    if vscode_merged > "$TMP/settings.json" 2>/dev/null; then
        cat "$TMP/settings.json" > "$VSCODE_JSON"
    else
        echo "settings.json มี comment หรือไม่ใช่ JSON ที่ถูกต้อง จึงไม่แก้ให้ ใส่สองบรรทัดนี้เอง" >&2
        printf '  "terminal.integrated.fontFamily": "%s",\n  "terminal.integrated.fontSize": %s,\n' "$FAMILY" "$VSCODE_SIZE" >&2
    fi
}

vscode_merged() {
    js "$VSCODE_JSON" "$FAMILY" "$VSCODE_SIZE" <<'JS'
ObjC.import('Foundation')
function run([file, family, size]) {
    const text = ObjC.unwrap($.NSString.stringWithContentsOfFileEncodingError(file, $.NSUTF8StringEncoding, null))
    const settings = JSON.parse(text)
    settings['terminal.integrated.fontFamily'] = family
    settings['terminal.integrated.fontSize'] = Number(size)
    return JSON.stringify(settings, null, (text.match(/^[ \t]+/m) || ['  '])[0])
}
JS
}

set_ghostty() {
    local old config
    old=$(ghostty_font)              # ถ้ายังไม่มี config Ghostty จะสร้างไฟล์ตั้งต้นให้ตอนนี้
    config=$(ghostty_config)
    info "Ghostty: $config"
    [ "$old" != "$FAMILY" ] || return 0
    {
        echo
        # font-family ซ้ำได้ บรรทัดหลังเป็นแค่ฟอนต์สำรอง จึงต้องล้างของเดิมก่อน
        [ -z "$old" ] || echo 'font-family = ""'
        echo "font-family = $FAMILY"
    } >> "$config"
}

cmd_install() {
    local dest=/Library/Fonts f new=0 same=0
    case ${1:-} in
        "")     [ -w "$dest" ] || die "บัญชีนี้เขียน $dest ไม่ได้ ให้ผู้ดูแลลง หรือใช้ install --user" ;;
        --user) dest="$HOME/Library/Fonts"; mkdir -p "$dest" ;;
        *)      die "ไม่รู้จักตัวเลือก: $1" ;;
    esac
    TMP=$(mktemp -d)
    tar -xf "$HERE/CascadiaMono.tar.xz" -C "$TMP" '*.ttf'
    tar -xf "$HERE/THSARABUN_PSK.zip" -C "$TMP" "${SARABUN[@]}"
    for f in "$TMP"/*.ttf; do
        if cmp -s "$f" "$dest/${f##*/}"; then same=$((same + 1)); continue; fi
        install -m 644 "$f" "$dest/"
        new=$((new + 1))
    done
    info "$dest: ลงใหม่ $new ไฟล์ มีอยู่แล้ว $same ไฟล์"
    # macOS เห็นฟอนต์ใหม่ช้าได้ถึงราว 10 วินาที รอตรงนี้เพื่อให้รัน terminal ต่อได้เลย
    # ถ้าไม่ได้อยู่ใน session หน้าจอ รอไปก็ไม่เห็น แค่ตรวจว่าไฟล์ใช้ได้พอ
    if [ "$(launchctl managername)" = Aqua ]; then
        for _ in $(seq 30); do
            [ -z "$(font_path "$PS_NAME" --no-load)" ] || return 0
            sleep 1
        done
        die "ลงไฟล์แล้วแต่ macOS ยังไม่เห็นฟอนต์ ให้ log out แล้วเข้าใหม่"
    fi
    [ -n "$(font_path "$PS_NAME")" ] || die "ลงไฟล์แล้วแต่โหลดฟอนต์ไม่ได้"
}

cmd_terminal() {
    case ${1:-} in ""|--no-prompt) ;; *) die "ไม่รู้จักตัวเลือก: $1" ;; esac
    [ -n "$(font_path "$PS_NAME")" ] || die "ยังไม่มีฟอนต์ $FAMILY ให้รัน install ก่อน"
    TMP=$(mktemp -d)
    [ ! -d "$VSCODE_APP" ] || set_vscode
    [ ! -x "$GHOSTTY" ] || set_ghostty
    set_terminal "${1:-}"     # ไว้ท้ายสุด เพราะครั้งแรกอาจต้องรอให้กดอนุญาต
    echo
    cmd_check
}

cmd_check() {
    local problems=0 name path
    for name in "$PS_NAME" THSarabunPSK; do
        path=$(font_path "$name")
        if [ -n "$path" ]; then echo "ok    $name อยู่ที่ $path"
        else echo "FAIL  ยังไม่มีฟอนต์ $name ให้รัน install"; problems=$((problems + 1)); fi
    done
    app() {   # ชื่อแอป, ฟอนต์ที่ตั้งไว้, ฟอนต์ที่ต้องการ
        if [ "$2" = "$3" ]; then echo "ok    $1 ใช้ $2"
        else echo "FAIL  $1 ใช้ ${2:-ฟอนต์เริ่มต้นของแอป}"; problems=$((problems + 1)); fi
    }
    app Terminal "$(terminal_font)" "$PS_NAME"
    [ ! -d "$VSCODE_APP" ] || app "VS Code" "$(vscode_font)" "$FAMILY"
    # +show-config สร้างไฟล์ config ถ้ายังไม่มี จึงถามเฉพาะตอนที่มีแล้ว
    [ ! -x "$GHOSTTY" ] || app Ghostty "$([ -z "$(ghostty_config)" ] || ghostty_font)" "$FAMILY"
    [ "$problems" -eq 0 ] || { echo; echo "พบ $problems เรื่องที่ควรแก้"; return 1; }
}

usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; }

cmd=${1:-help}; [ $# -eq 0 ] || shift
case $cmd in
    install)  cmd_install "$@" ;;
    terminal) cmd_terminal "$@" ;;
    check)    cmd_check ;;
    help|-h|--help) usage ;;
    *) usage >&2; exit 1 ;;
esac
