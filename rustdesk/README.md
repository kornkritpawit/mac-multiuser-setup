# ตั้งค่า RustDesk ให้ใช้ได้ทุกบัญชี

ตั้งครั้งเดียวด้วยบัญชี admin แล้วใช้ได้ทุกบัญชีในเครื่อง ไม่ต้องไล่ตั้งทีละคน

`alice` เป็นชื่อตัวอย่าง ตรวจกับ RustDesk 1.5.5 บน macOS 27.3

## ค่าไหนเก็บที่ไหน

| ค่า | ขอบเขต | ตั้งด้วย sudo ได้ไหม |
|---|---|---|
| Screen Recording และ Accessibility | ทั้งเครื่อง | ไม่ได้ admin ต้องกดเปิดเองหนึ่งครั้ง |
| RustDesk service และการเปิดเองตอนล็อกอิน | ทั้งเครื่อง | ได้ |
| ID, รหัสผ่านถาวร, เซิร์ฟเวอร์ และตัวเลือกอื่น | ทุกบัญชีใช้ชุดเดียวกับ root | ได้ |
| การพักเครื่อง | ทั้งเครื่อง | ได้ |

RustDesk ของแต่ละบัญชีดึงค่าจาก root ตอนเริ่มทำงาน จึงให้แก้ที่ root ที่เดียว อย่าแก้ไฟล์ `.toml` ใน home ของแต่ละคน

## 1. ตั้งครั้งแรก

[`mac-setup.sh machine`](../setup/README.md) ลงแอป ตั้งเซิร์ฟเวอร์ และตั้งเครื่องไม่ให้หลับให้แล้ว ส่วนข้อ 2, 3 และรหัสผ่านในข้อ 4 ต้องทำเองที่หน้าจอด้วยบัญชี admin

1. วาง RustDesk ใน `/Applications` ไม่ใช่ใน home ของใครคนหนึ่ง
2. เปิด RustDesk แล้วกดติดตั้ง service ตามที่แอปแจ้ง
3. เปิด RustDesk ใน **System Settings → Privacy & Security** ทั้งสองหน้า
   - **Screen Recording** ถ้าไม่เปิด จะไม่เห็นภาพหน้าจอ
   - **Accessibility** ถ้าไม่เปิด จะคุมเมาส์และคีย์บอร์ดไม่ได้
4. ตั้งเซิร์ฟเวอร์และรหัสผ่านถาวรในแอป

ไม่ให้เครื่องหลับ และให้เปิดเองหลังไฟดับ

```bash
sudo pmset -a sleep 0 autorestart 1
```

## 2. ตรวจว่าครบทุกบัญชี

ชุดนี้อ่านอย่างเดียว

สิทธิ์ ต้องเห็นทั้ง `ScreenCapture|2` และ `Accessibility|2` ถ้าเปิดฐานข้อมูลไม่ได้ ให้ดูจาก System Settings แทน

```bash
sudo sqlite3 "file:/Library/Application Support/com.apple.TCC/TCC.db?mode=ro" \
  "select replace(service,'kTCCService',''), auth_value from access where client='com.carriez.rustdesk'"
```

service และตัวที่เปิดเองตอนล็อกอิน ต้องเห็นทั้งสองไฟล์

```bash
ls /Library/LaunchDaemons/com.carriez.RustDesk_service.plist \
   /Library/LaunchAgents/com.carriez.RustDesk_server.plist
```

ค่าของทุกบัญชี สองช่องแรกต้องเหมือนแถว `/var/root` ชุดนี้แสดงแค่ hash ไม่แสดงรหัสหรือ key

```bash
for h in /var/root $(dscl . -list /Users UniqueID | awk '$2 >= 500 {print "/Users/" $1}'); do
  d="$h/Library/Preferences/com.carriez.RustDesk"
  if sudo test -f "$d/RustDesk2.toml"; then
    a=$(sudo cat "$d/RustDesk.toml" | sort | shasum | cut -c1-8)
    b=$(sudo cat "$d/RustDesk2.toml" | grep -vE '^(local-ip-addr|nat_type|serial)' | sort | shasum | cut -c1-8)
    echo "$a  $b  $h"
  else
    echo "ยังไม่เคยเปิด RustDesk  $h"
  fi
done
```

บัญชีที่ยังไม่เคยล็อกอินหน้าจอจะยังไม่มีค่า ไม่ต้องสร้างให้ RustDesk จะดึงจาก root เองตอนล็อกอินครั้งแรก

### ต้องตรวจซ้ำเมื่อไหร่

ตรวจตามข้อ 2 ทุกครั้งที่เพิ่มผู้ใช้ อัปเดต RustDesk หรือ macOS ย้ายเซิร์ฟเวอร์ RustDesk หรือมีคนแจ้งว่าต่อไม่ได้

| ที่เจอ | วิธีแก้ |
|---|---|
| สิทธิ์หายหรือไม่ใช่ `2` | admin เปิด RustDesk ใหม่ใน Privacy & Security ถ้าเปิดอยู่แล้วแต่ยังใช้ไม่ได้ ให้ลบออกจากรายการแล้วเพิ่มใหม่ |
| ไฟล์ service หาย | เปิด RustDesk ด้วยบัญชี admin แล้วกดติดตั้ง service ใหม่ |
| ค่าของ alice ไม่ตรงกับ root | ให้ alice sign out แล้วล็อกอินใหม่ RustDesk จะดึงค่าจาก root อีกครั้ง |
| ผู้ใช้ใหม่ยังไม่มีค่า | ปกติ ให้ล็อกอินหน้าจอหนึ่งครั้งแล้วตรวจซ้ำ บัญชีจาก `mac-user.sh` ต้อง[ตั้งรหัสผ่าน](../share-user/README.md#รีเซ็ตรหัสผ่าน)ก่อน |

ตารางนี้ยังไม่ได้ลองกับปัญหาจริง

## 3. แก้ค่าแทนทุกบัญชี

```bash
RD=/Applications/RustDesk.app/Contents/MacOS/RustDesk
sudo "$RD" --option verification-method                        # อ่าน
sudo "$RD" --option verification-method use-both-passwords     # ตั้ง
```

- จดค่าเดิมก่อนแก้ แล้วตรวจตามข้อ 2 หลังแก้ บัญชีที่ไม่ได้ล็อกอินอยู่จะได้ค่าใหม่ตอนล็อกอินครั้งหน้า
- รหัสผ่านถาวรให้เจ้าของเครื่องตั้งในแอปเอง อย่าส่งในแชตหรือใส่ในคำสั่ง
- อย่ารัน `--help` เพราะจะเปิดหน้าต่างแอปแทนการพิมพ์วิธีใช้

## 4. ใช้ทีละคน

ใครมีรหัสผ่านจะเห็นและคุมจอที่ใช้อยู่ได้ ไม่ว่าของใคร รวมถึง admin จึงให้รหัสเฉพาะคนที่ไว้ใจ ผู้ใช้ทั่วไปให้ใช้ SSH หรือ [Screen Sharing](../screen-sharing/README.md) แทน

ทุกบัญชีใช้ ID เดียวกัน ถ้าล็อกอินหน้าจอค้างไว้หลายคน RustDesk อาจพาไปเข้าจอที่ล็อกอยู่ของอีกคน **อาการคือต่อได้แต่ขยับเมาส์ไม่ได้** แม้เปิดสิทธิ์ Accessibility แล้ว

```bash
who | grep console                                        # ต้องมีคนเดียว
ps -axo user,command | grep '[R]ustDesk --server'         # ต้องมีตัวเดียว
```

ถ้ามีมากกว่าหนึ่ง เลือกข้อที่เบาที่สุดที่พอ

| ต้องการ | คำสั่ง |
|---|---|
| ปิดแค่ RustDesk ของ alice งานอื่นยังอยู่ | `sudo launchctl bootout gui/$(id -u alice)/com.carriez.RustDesk_server` |
| เปิด RustDesk ของ alice กลับมา | `sudo launchctl bootstrap gui/$(id -u alice) /Library/LaunchAgents/com.carriez.RustDesk_server.plist` |
| sign out alice งานที่ไม่ได้บันทึกจะหาย | `sudo launchctl bootout gui/$(id -u alice)` |

ปิดแล้วต้องเปิดกลับเองก่อนต่อเข้าจอของ alice เพราะการล็อกอินกลับเข้า session เดิมไม่ได้เปิดให้ จะเปิดเองเฉพาะหลัง sign out แล้วล็อกอินใหม่ หรือหลัง reboot

ใช้เสร็จให้ sign out ไม่ใช่สลับผู้ใช้ ถ้าไม่มีใครล็อกอิน RustDesk ยังต่อเข้าหน้า login ได้ แล้วใส่รหัสผ่านของบัญชีที่ต้องการ

ถ้าต้องใช้พร้อมกันหลายคน ให้ใช้ [Screen Sharing](../screen-sharing/README.md) ซึ่งแยกจอรายคน
