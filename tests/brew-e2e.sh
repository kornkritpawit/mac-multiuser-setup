#!/bin/bash
# ทดสอบ dev-tool, terminal-setup และ font ตามคำสั่งในคู่มือ
# ผู้ดูแลลงผ่าน Homebrew แล้ว brewtest ซึ่งไม่ใช่ admin เข้าทาง SSH มาใช้ ยอมรันเฉพาะใน macOS VM
#   ./tests/brew-e2e.sh        รันเป็น admin ที่ sudo ไม่ถามรหัส ไม่ใส่ sudo ข้างหน้า
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
case "$(sysctl -n hw.model)" in VirtualMac*) ;; *) echo "รันได้เฉพาะใน macOS VM" >&2; exit 2 ;; esac
[ "$(id -u)" -ne 0 ] && sudo -n true || { echo "รันเป็น admin ที่ใช้ sudo ได้โดยไม่ถามรหัส" >&2; exit 2; }

ME=brewtest
T=$(mktemp -d)
pass=0; fail=0
report() { if [ "$1" = 0 ]; then pass=$((pass+1)); echo "ok    $2"; else fail=$((fail+1)); echo "FAIL  $2"; tail -5 "$T/out" | sed 's/^/        /'; fi; }
ok()  { "${@:2}" >"$T/out" 2>&1; report $? "$1"; }
no()  { ! "${@:2}" >"$T/out" 2>&1; report $? "ต้องไม่ได้: $1"; }
# รันใน login shell แบบ interactive เหมือนผู้ใช้เปิด terminal จริง
via() { ssh -n -i "$T/key" -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR "$ME@127.0.0.1" "/opt/homebrew/bin/bash -lic $(printf %q "$1")"; }
# คำสั่ง ```bash ทั้งหมดใต้หัวข้อ "## N." ของคู่มือ
block() { awk -v n="$2." '/^## /{on=($2==n)} /^```/{if(c){c=0;next} if(on&&$0=="```bash"){c=1;next}} c' "$1/README.md"; }
U=share-user/mac-user.sh
R=/private/tmp/brewtest-repo          # สำเนาที่ brewtest อ่านได้
cleanup() { sudo $U remove $ME --delete-home; sudo rm -rf "/Users/$ME" "$R"; } >/dev/null 2>&1
trap 'cleanup; rm -rf "$T"' EXIT; cleanup

echo "# ผู้ดูแล"
if [ ! -x /opt/homebrew/bin/brew ]; then
    # คำสั่งเดียวกับในคู่มือ แต่ไม่ถามยืนยัน
    ok "ลง Homebrew" env NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
export HOMEBREW_NO_ENV_HINTS=1
eval "$(/opt/homebrew/bin/brew shellenv bash)"
for d in dev-tool terminal-setup; do
    ok "$d ข้อ 1" /bin/bash -ec "cd $d; $(block $d 1)"
done
ok "font ข้อ 1"    /bin/bash -ec "cd font; $(block font 1)"
[ -d /Users/Shared/workspace ] || sudo $U init >/dev/null
ssh-keygen -q -t ed25519 -N '' -f "$T/key"
ok "สร้าง $ME ที่ไม่ใช่ admin" sudo $U add $ME --key "$T/key.pub"
mkdir -p $R && cp -R dev-tool terminal-setup font $R/ && chmod -R a+rX $R

echo "# ผู้ใช้ทั่วไป"
ok "เจอ brew ใน PATH ตั้งแต่ login ครั้งแรก" via 'command -v node'
ok "dev-tool ข้อ 2"       via "set -e; cd $R/dev-tool; $(block dev-tool 2)"
ok "dev-tool ข้อ 2 ซ้ำ"    via "set -e; cd $R/dev-tool; $(block dev-tool 2) [ \$(grep -c '>>> mac-multiuser' ~/.bashrc) = 1 ]"
ok "dev-tool ข้อ 3"       via "set -e; $(block dev-tool 3)"
ok "terminal ข้อ 2"       via "set -e; cd $R/terminal-setup; $(block terminal-setup 2)"
ok "เห็นฟอนต์ที่ผู้ดูแลลง"   via "$R/font/mac-font.sh check | grep '^ok .*CaskaydiaMonoNF-Regular'"
ok "terminal ข้อ 4"       via "set -e; $(block terminal-setup 4)"
ok "shell หลักเป็น bash"     via '[[ $SHELL == /opt/homebrew/bin/bash && $BASH_VERSION == 5.* ]]'
ok "ble.sh และ prompt ทำงาน" via '[[ -r ~/.local/share/blesh/ble.sh && -n $PROMPT_COMMAND ]]'     # ble.sh ไม่โหลดเมื่อไม่มี terminal

for c in gh glab node npm pnpm bun fallow uv rustc cargo go dotnet java android adb oh-my-posh; do
    v=--version; case $c in go) v=version ;; esac
    ok "$c" via "p=\$(type -P ${c%% *}) && [[ \$p == /opt/homebrew/* || \$p == \$HOME/* ]] && echo \$p && $c $v"
done
ok "npm install -g ลง home"  via 'npm install -g semver && [[ $(type -P semver) == $HOME/.local/* ]]'
ok "Python จาก uv"           via 'uv run --no-project python -c "import sys; assert sys.prefix.startswith(\"/Users/brewtest/\"), sys.prefix"'
ok "คอมไพล์ Rust"             via 'cd $(mktemp -d) && cargo new -q a && cd a && cargo run -q'
ok "รัน Go"                  via 'cd $(mktemp -d) && printf "package main\nfunc main(){println(1)}\n" > a.go && go run a.go'
ok "รัน .NET"                via 'cd $(mktemp -d) && dotnet new console -o a >/dev/null && cd a && dotnet run'
ok "รัน .NET 10"             via 'cd $(mktemp -d) && dotnet new console -f net10.0 -o a >/dev/null && cd a && dotnet run'
ok "เปิดแอป .NET ตรงๆ"        via 'cd $(mktemp -d) && dotnet new console -o a >/dev/null && cd a && dotnet build -o out >/dev/null && env -i HOME="$HOME" out/a'
ok "กด Tab เติมคำสั่งได้"      via 'type _comp_load >/dev/null'

echo "# สิทธิ์"
no "เขียน /opt/homebrew/bin"   via 'touch /opt/homebrew/bin/x'
no "แก้โปรแกรมที่ brew ลง"      via 'echo >> $(realpath /opt/homebrew/bin/gh)'
no "brew install"             via 'brew install tree'
no "ใช้ sudo"                 via 'sudo -n id'
chk() { [[ $($U check 2>&1) == *"$1"* ]]; }
ok "check: Homebrew ปกติ"     chk "ok    Homebrew เป็นของ $(id -un)"
chmod o+w /opt/homebrew/bin
ok "check: จับ bin ที่ทุกคนเขียนได้" chk "FAIL  ผู้ใช้ที่ไม่ใช่ admin เขียน /opt/homebrew ได้"
chmod o-w /opt/homebrew/bin
sudo chown $ME /opt/homebrew
ok "check: จับเจ้าของที่ไม่ใช่ admin" chk "FAIL  /opt/homebrew เป็นของ $ME"
sudo chown "$(id -un)" /opt/homebrew

echo; echo "ผ่าน $pass ไม่ผ่าน $fail"; [ $fail -eq 0 ]
