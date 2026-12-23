# เพิ่มผู้ใช้ทั่วไปบน Mac ที่ใช้ร่วมกัน

ทำด้วยบัญชี admin ผู้ใช้ใหม่จะ login ด้วย SSH key ของตัวเอง ทำงานในโฟลเดอร์ร่วมกับทีม และไม่มีสิทธิ์ admin

## สิ่งที่ต่างจาก Linux

| เรื่อง | Linux | Mac |
|---|---|---|
| สร้างบัญชี | `useradd` | `sysadminctl -addUser` **ถ้าไม่ตั้งรหัส จะ login ด้วยรหัสว่างได้** |
| กลุ่มหลักของผู้ใช้ | กลุ่มของตัวเอง | `staff` ร่วมกันทุกคน home ที่เป็น `750` คนอื่นจึงอ่านได้ |
| โฟลเดอร์ร่วม | `/workspace` + `setfacl` | `/Users/Shared/workspace` + `chmod +a` เพราะสร้างโฟลเดอร์ที่ `/` ไม่ได้ |
| สิทธิ์ SSH | `AllowUsers`, `AllowGroups` | กลุ่ม `com.apple.access_ssh` |
| ลบบัญชีแต่เก็บ home | `userdel` | `dscl . -delete` เพราะ `sysadminctl -keepHome` ใช้ไม่ได้บน macOS 27 |

## สิทธิ์ที่เท่ากับ root

อย่าให้สิ่งเหล่านี้กับผู้ใช้ทั่วไป

- กลุ่ม `admin` เพราะใช้ `sudo` ได้ทุกคำสั่ง
- สิทธิ์เขียน `/Library/LaunchDaemons`, `/etc` หรือสคริปต์ที่ root รัน
- รหัสผ่าน หรือ SSH key ของผู้ดูแล

## 1. เตรียมเครื่อง (ครั้งเดียว)

เปิด **System Settings → General → Sharing → Remote Login** และเลือก *Only these users* เพื่อจำกัดคนที่ SSH ได้

```bash
chmod 700 ~                                 # home ของผู้ดูแลก็ต้องปิด
sudo ./mac-user.sh init                     # กลุ่ม workspace และ /Users/Shared/workspace
sudo dseditgroup -o edit -a "$USER" -t user workspace     # ให้ผู้ดูแลใช้โฟลเดอร์ร่วมด้วย
sudo pmset -a sleep 0 autorestart 1         # ไม่หลับ และเปิดเองหลังไฟดับ
```

ถ้าเปิด FileVault ไว้ หลัง reboot จะใช้ SSH key ไม่ได้จนกว่าจะปลดล็อกดิสก์ ตั้งแต่ macOS 26 ปลดล็อกผ่าน SSH ด้วยรหัสผ่านได้ (`man apple_ssh_and_filevault`)

## 2. เพิ่มผู้ใช้

ให้ผู้ใช้สร้าง key บนเครื่องของตัวเองด้วย `ssh-keygen -t ed25519` แล้วส่งเฉพาะไฟล์ `.pub` มา

```bash
./mac-user.sh --dry-run add alice --key alice.pub     # ดูก่อนว่าจะทำอะไร
sudo ./mac-user.sh add alice --key alice.pub --name "Alice"
```

สคริปต์สร้างบัญชีที่ไม่ใช่ admin, ตั้ง home เป็น `700`, ลง key และเพิ่มเข้ากลุ่ม `workspace` รันซ้ำกับบัญชีเดิมได้

บัญชีได้รหัสผ่านสุ่มที่ไม่มีใครรู้ จึงเข้าได้ทาง SSH key อย่างเดียว ถ้าต้อง login ที่หน้าจอ ให้ตั้งรหัสด้วย `sudo passwd alice`

## 3. ตรวจผล

```bash
./mac-user.sh check
```

ทุกบัญชีควรมี HOME เป็น `700` และผู้ใช้ทั่วไปต้องมี ADMIN เป็น `no` แล้วให้ผู้ใช้ลองจากเครื่องตัวเองจริง

```bash
ssh alice@SERVER 'id; sudo -n id; ls /Users/ADMIN; touch /Users/Shared/workspace/.t && rm /Users/Shared/workspace/.t && echo workspace ok'
```

ต้องเห็น `workspace ok` ส่วน `sudo` และ `ls` ต้องถูกปฏิเสธ

## 4. ลบผู้ใช้

```bash
sudo ./mac-user.sh remove alice                  # เก็บ /Users/alice ไว้
sudo ./mac-user.sh remove alice --delete-home    # ลบ home ด้วย กู้คืนไม่ได้
```

ถ้าผู้ใช้มี [service](../service/README.md) ให้ถอน plist ก่อน ไฟล์ในโฟลเดอร์ร่วมไม่ถูกลบ

## ข้อควรรู้

- สมาชิก `workspace` อ่าน แก้ และลบไฟล์ของกันได้ทั้งหมด งานส่วนตัวและความลับให้เก็บใน home
- ไฟล์ที่ `mv` เข้ามาไม่ได้รับ ACL เพื่อนอาจแก้ไม่ได้ ให้ใช้ `cp` แทน
- อย่าให้ root รันไฟล์จากโฟลเดอร์ร่วม
- อย่าคัดลอก `~/.claude` ของผู้ดูแลไปให้ เพราะอาจมี token ให้แต่ละคน login เอง
