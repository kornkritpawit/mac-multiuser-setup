# รันโปรแกรมค้างไว้ด้วย launchd

Mac ไม่มี systemd และ `loginctl enable-linger` ใช้ launchd แทน

| ต้องการ | ใช้ | ใครติดตั้ง |
|---|---|---|
| รันตลอดแม้ไม่มีใคร login และขึ้นเองหลัง reboot | **LaunchDaemon ที่มี `UserName`** (คู่มือนี้) | ผู้ดูแล |
| รันเฉพาะตอนผู้ใช้ login ที่หน้าจอ | LaunchAgent ใน `~/Library/LaunchAgents` | ผู้ใช้เอง |

ผู้ใช้ที่เข้าทาง SSH อย่างเดียวจะไม่มี session `gui/UID` LaunchAgent ปกติจึงไม่ทำงาน

> **LaunchDaemon ที่ไม่มี `UserName` รันเป็น root** ผู้ดูแลต้องเป็นคนวาง plist เอง อย่าให้ผู้ใช้เขียน `/Library/LaunchDaemons` ได้

## ติดตั้ง

ผู้ใช้เขียนสคริปต์ที่ `~/services/APP.sh` ให้รันแบบไม่จบ (foreground) และ bind ที่ `127.0.0.1`

```bash
mkdir -p ~/services ~/Library/Logs
cat > ~/services/web.sh <<'SH'
export PATH="$HOME/.local/bin:/opt/homebrew/bin:$PATH"
cd ~/my-app && exec ./start --host 127.0.0.1 --port 8080
SH
```

ผู้ดูแลลง [plist](files/local.app.plist) จากโฟลเดอร์นี้

```bash
U=alice APP=web
sed -e "s/@USER@/$U/g" -e "s/@APP@/$APP/g" files/local.app.plist > /tmp/local.$U.$APP.plist
plutil -lint /tmp/local.$U.$APP.plist
sudo install -o root -g wheel -m 644 /tmp/local.$U.$APP.plist /Library/LaunchDaemons/
sudo launchctl bootstrap system /Library/LaunchDaemons/local.$U.$APP.plist
```

หลังจากนี้ผู้ใช้แก้สคริปต์และ deploy เองได้ ถ้าต้องการเริ่มใหม่ ให้หยุด process ของตัวเอง launchd จะเปิดให้ใหม่ภายในราว 10 วินาที

## ดูแล

```bash
sudo launchctl print system/local.alice.web | grep -E 'state|pid|last exit'
sudo launchctl kickstart -k system/local.alice.web        # restart
tail -f /Users/alice/Library/Logs/web.log                 # รันเป็น alice
sudo lsof -nP -iTCP:8080 -sTCP:LISTEN                     # ใครใช้พอร์ต
```

ถอนด้วย

```bash
sudo launchctl bootout system/local.alice.web
sudo rm /Library/LaunchDaemons/local.alice.web.plist
```

`Bootstrap failed: 5: Input/output error` มักแปลว่า service นี้โหลดอยู่แล้ว ให้ `bootout` ก่อน หรือ plist ไม่ได้เป็นของ `root:wheel`
