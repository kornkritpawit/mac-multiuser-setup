#!/bin/bash
# ทดสอบส่วนที่ต้องใช้ sudo ทั้งหมด: สร้างและลบผู้ใช้จริง จึงยอมรันเฉพาะใน macOS VM
#   sudo ./tests/admin-e2e.sh
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
case "$(sysctl -n hw.model)" in VirtualMac*) ;; *) echo "รันได้เฉพาะใน macOS VM" >&2; exit 2 ;; esac
[ "$(id -u)" -eq 0 ] || { echo "ต้องรันด้วย sudo" >&2; exit 2; }

U=share-non-admin-user/mac-user.sh
WS=/Users/Shared/workspace
T=$(mktemp -d); chmod 755 "$T"
cleanup() {     # ให้รันซ้ำใน VM เดิมได้
    local u
    launchctl bootout system/local.alice.web 2>/dev/null; rm -f /Library/LaunchDaemons/local.alice.web.plist
    for u in alice bob carol dave; do $U remove "$u" --delete-home; rm -rf "/Users/${u:?}"; done
    rm -rf "$WS"; dseditgroup -o delete workspace
} >/dev/null 2>&1
trap 'cleanup; rm -rf "$T"' EXIT
cleanup
pass=0; fail=0
ok()  { if "${@:2}" >"$T/out" 2>&1; then pass=$((pass+1)); echo "ok    $1"; else fail=$((fail+1)); echo "FAIL  $1"; sed 's/^/        /' "$T/out" | tail -5; fi; }
no()  { if "${@:2}" >"$T/out" 2>&1; then fail=$((fail+1)); echo "FAIL  ต้องไม่ได้: $1"; sed 's/^/        /' "$T/out" | tail -5; else pass=$((pass+1)); echo "ok    ต้องไม่ได้: $1"; fi; }
via() { ssh -n -i "$T/$1" -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR "$1@127.0.0.1" "${@:2}"; }
until_ok() { local _; for _ in $(seq 20); do "$@" >/dev/null 2>&1 && return 0; sleep 0.5; done; "$@"; }

for u in alice bob carol; do ssh-keygen -q -t ed25519 -N '' -C "$u@test" -f "$T/$u"; done

echo "# init"
no "add ก่อน init"                     $U add alice --key "$T/alice.pub"
ln -s /etc $WS
no "init เมื่อมี symlink ดักไว้"          $U init
rm -f $WS
ok "init"                              $U init
ok "init ซ้ำ"                           $U init
# shellcheck disable=SC2010
ok "ACL ไม่ซ้ำ"                         test "$(ls -lde $WS | grep -c 'group:workspace')" = 1

echo "# add"
ok "add alice"                         $U add alice --key "$T/alice.pub" --name "Alice Test"
ok "add alice ซ้ำ"                      $U add alice --key "$T/alice.pub"
ok "key ไม่ซ้ำ"                         test "$(grep -c . /Users/alice/.ssh/authorized_keys)" = 1
ok "add bob"                           $U add bob --key "$T/bob.pub"
ok "add carol"                         $U add carol --key "$T/carol.pub"
dseditgroup -o edit -d carol -t user workspace        # carol เป็นคนนอกกลุ่ม
no "add ด้วย private key"                 $U add dave --key "$T/alice"
no "add ด้วยไฟล์ที่ไม่ใช่ key"            $U add dave --key /etc/hosts
no "add ชื่อตัวพิมพ์ใหญ่"               $U add Dave --key "$T/alice.pub"
no "add ชื่อที่เป็น path"               $U add ../dave --key "$T/alice.pub"
no "add root"                       $U add root --key "$T/alice.pub"
no "add บัญชี admin"                  $U add admin --key "$T/alice.pub"

echo "# แยกสิทธิ์"
ok "home เป็น 700"                     test "$(stat -f %Lp /Users/alice)" = 700
no "alice อยู่ในกลุ่ม admin"             dseditgroup -o checkmember -m alice admin
no "login ด้วยรหัสผ่านว่าง"                       dscl . -authonly alice ""
ok "alice เข้าด้วย SSH key"              via alice true
no "bob ใช้ key ของ alice"              ssh -n -i "$T/alice" -o IdentitiesOnly=yes -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null bob@127.0.0.1 true
no "alice ใช้ sudo"                     via alice sudo -n id
no "alice เปิด home ของ bob"            via alice ls /Users/bob

echo "# โฟลเดอร์ร่วม"
ok "alice สร้างไฟล์ (umask 077)"         via alice "umask 077; mkdir -p $WS/p/sub && echo a > $WS/p/sub/f"
ok "bob แก้ไฟล์ของ alice"               via bob "echo b >> $WS/p/sub/f"
ok "bob สร้างไฟล์ข้างกัน"                 via bob "echo c > $WS/p/sub/g"
ok "alice ลบไฟล์ของ bob"               via alice "rm $WS/p/sub/g"
no "carol (นอกกลุ่ม) อ่าน"               via carol cat $WS/p/sub/f
ok "cp -p รับ ACL"                      via alice "umask 077; echo x > c; cp -p c $WS/p/c" 
ok "  bob แก้ไฟล์ที่ cp -p มา"            via bob "echo b >> $WS/p/c"
via alice "umask 077; echo x > m; mv m $WS/p/m"
no "  bob แก้ไฟล์ที่ mv มา (ข้อจำกัดที่รู้แล้ว)"     via bob "echo b >> $WS/p/m"

echo "# service"
via alice 'mkdir -p services Library/Logs; printf "%s\n" "id -un" "exec /usr/bin/nc -lk 127.0.0.1 18090" > services/web.sh'
PL=/Library/LaunchDaemons/local.alice.web.plist
sed -e 's/@USER@/alice/g' -e 's/@APP@/web/g' service/files/local.app.plist > "$T/p"
ok "plist ถูกต้อง"                      plutil -lint "$T/p"
install -o root -g wheel -m 644 "$T/p" $PL
ok "bootstrap"                         launchctl bootstrap system $PL
ok "เปิดพอร์ต"                          until_ok nc -z 127.0.0.1 18090
pid() { lsof -nP -iTCP:18090 -sTCP:LISTEN -t | head -1; }
P1=$(pid); ok "รันเป็น alice"            test "$(ps -o user= -p "$P1" | tr -d ' ')" = alice
kill "$P1"; restarted() { P2=$(pid); [ -n "$P2" ] && [ "$P2" != "$P1" ]; }
ok "ขึ้นใหม่เองหลังถูก kill"               until_ok restarted
launchctl bootout system/local.alice.web; sleep 1
# log เป็น path ที่ผู้ใช้คุมได้ root ต้องไม่ตาม symlink ไปเขียนไฟล์ของระบบ
via alice 'rm -f Library/Logs/web.log; ln -s /etc/pwned Library/Logs/web.log'
launchctl bootstrap system $PL; sleep 3
no "ใช้ log symlink เขียนไฟล์ใน /etc"       test -e /etc/pwned
launchctl bootout system/local.alice.web; rm -f $PL /etc/pwned

echo "# check / remove"
chmod 750 /Users/carol
no "check ผ่านทั้งที่ home เป็น 750"        $U check
chmod 700 /Users/carol /Users/admin
ok "check ผ่านเมื่อ home เป็น 700 ทุกคน"   $U check
chk() { [[ $($U check 2>&1) == *"$1"* ]]; }
ok "check: root ปิดอยู่"                chk "ok    บัญชี root ปิดอยู่"
# จำลองสถานะหลัง dsenableroot ซึ่งรันซ้ำอัตโนมัติไม่ได้
dscl . -create /Users/root Password '********'
ok "check: จับ root ที่เปิดอยู่"          chk "FAIL  บัญชี root เปิดอยู่"
dscl . -create /Users/root Password '*'
no "ลบบัญชีที่ไม่มีอยู่"                  $U remove nobody-here
no "ลบบัญชี admin"                      $U remove admin
ok "remove bob (เก็บ home)"             $U remove bob
no "  บัญชี bob ยังอยู่"                  id bob
ok "  home ของ bob ยังอยู่"               test -e /Users/bob
no "  bob ยังเข้า SSH ได้"                via bob true
ok "remove alice --delete-home"        $U remove alice --delete-home
no "  home ของ alice ยังอยู่"             test -e /Users/alice

echo; echo "ผ่าน $pass ไม่ผ่าน $fail"; [ $fail -eq 0 ]
