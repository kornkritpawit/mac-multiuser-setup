# เข้าหน้าจอ Mac จากระยะไกล แยกจอรายคน

ให้ผู้ใช้หลายคนต่อหน้าจอ Mac เครื่องเดียวกันด้วย Screen Sharing ของ macOS แต่ละคน login เข้าจอของตัวเอง ไม่ใช้จอของคนที่ใช้เครื่องอยู่

ตัวอย่างใช้ `alice` เป็นผู้ใช้ทั่วไป และ `SERVER` เป็นชื่อ `.local` หรือ IP ของ Mac [เพิ่มผู้ใช้](../share-user/README.md)ให้เสร็จก่อน

## ใช้ Screen Sharing ไม่ใช่ Remote Management

สองสวิตช์นี้อยู่ใน **System Settings → General → Sharing** ชื่อคล้ายกัน แต่เปิดพร้อมกันไม่ได้

| สวิตช์ | ต้องเป็น | เหตุผล |
|---|---|---|
| Screen Sharing | **เปิด** | จำกัดคนเข้าได้ และให้แต่ละคนเข้าจอตัวเอง |
| Remote Management | **ปิด** | ถ้าให้สิทธิ์ผู้ใช้ทุกคน `alice` จะเลือก *Share the display* แล้วคุมจอของคนที่ใช้เครื่องอยู่ได้ทันทีด้วยรหัสของตัวเอง |

ใน Remote Management การเอาสิทธิ์ควบคุมออกอย่างเดียวไม่พอ `alice` ยังดูจอได้ ต้องปิดทั้งสวิตช์

## 1. ตั้งค่า (ผู้ดูแล)

ทำที่หน้าเครื่อง เพราะการสลับสวิตช์จะตัดคนที่ต่อจออยู่

1. ปิด **Remote Management**
2. เปิด **Screen Sharing** แล้วกด ⓘ
3. **Allow access for** เลือก **All users** ถ้าให้ทุกบัญชีใช้หน้าจอของตัวเองได้ หรือ **Only these users** แล้วใส่ `Administrators` และ `alice` ถ้าอยากจำกัด ทั้งสองแบบต้องรู้รหัสผ่านของบัญชีนั้น
4. ปิด **Anyone may request permission to control screen**
5. ปิด **VNC viewers may control screen with password** ถ้ามี

Screen Sharing ใช้รหัสผ่านของบัญชี ใช้ SSH key แทนไม่ได้ บัญชีที่สร้างด้วย `mac-user.sh` มีรหัสสุ่มที่ไม่มีใครรู้ จึงต้องตั้งก่อน

```bash
sudo passwd alice
```

ถ้า Remote Login รับรหัสผ่าน `alice` จะเข้า SSH ด้วยรหัสนี้ได้ด้วย ให้ตั้งรหัสที่ยาวและไม่ซ้ำกับชื่อ

ถ้าเลือก *Only these users* เพิ่มคนอื่นทีหลังได้จากหน้าเดิม หรือใช้คำสั่ง

```bash
sudo dseditgroup -o edit -a alice -t user com.apple.access_screensharing
```

## 2. ต่อเข้ามา (ผู้ใช้)

จาก Mac เครื่องอื่นในวง LAN หรือ [VPN](../wireguard/README.md) เดียวกัน เปิด Finder กด **Cmd+K** แล้วใส่

```text
vnc://SERVER
```

ใส่ชื่อบัญชีและรหัสผ่านของตัวเอง ถ้ามีคนใช้เครื่องอยู่ ให้เลือก **Log in as yourself**

## 3. ตรวจผล

[`mac-setup.sh check`](../setup/README.md#4-ตรวจผล) ตรวจสวิตช์และรายชื่อให้ หรือตรวจเอง

```bash
nc -z 127.0.0.1 5900 && echo "Screen Sharing เปิด"
nc -z 127.0.0.1 3283 && echo "Remote Management ยังเปิดอยู่ ต้องปิด"
dseditgroup -o checkmember -m alice com.apple.access_screensharing
```

จากนั้นให้ `alice` ต่อเข้ามาจริงตอนที่มีคนอื่นใช้เครื่องอยู่ แล้วลองทั้งสองแบบ

| ที่ alice เลือก | ผลที่ต้องได้ |
|---|---|
| Log in as yourself | เข้าจอของ `alice` และควบคุมได้ |
| แชร์จอของคนที่ใช้อยู่ | เข้าไม่ได้ถ้าเจ้าของจอไม่อนุญาต |

## ข้อควรรู้

- ตัวเลือกแชร์จออาจยังขึ้นให้เห็น เราไม่พบวิธีซ่อน ถ้ามีคำขอขึ้นที่จอ ให้ปฏิเสธ
- วิธีนี้กันได้เฉพาะผู้ใช้ทั่วไป admin เปลี่ยนการตั้งค่ากลับเองได้
- RustDesk ไม่ได้ใช้รายชื่อนี้ ใครมีรหัสของ [RustDesk](../rustdesk/README.md) จะเห็นจอที่ใช้อยู่ ไม่ว่าของใคร
- อย่าเปิดพอร์ต 5900 ออก internet ให้เข้าผ่าน VPN

## ถ้าต่อไม่ได้

| อาการ | ตรวจ |
|---|---|
| ต่อไม่ได้ทุกคน | ปิด Remote Management แล้ว แต่ยังไม่ได้เปิด Screen Sharing |
| รหัสไม่ผ่าน | บัญชียังเป็นรหัสสุ่ม หรือไม่ได้อยู่ในรายชื่อ **Only these users** |
| เห็นจอคนอื่นแต่ขยับเมาส์ไม่ได้ | ยังใช้ Remote Management อยู่ |

เอกสาร Apple: [Screen Sharing](https://support.apple.com/guide/mac-help/mh11848), [Remote Management](https://support.apple.com/guide/mac-help/mh11851/)
