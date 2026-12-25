# ตั้ง Mac เครื่องใหม่ และเพิ่มผู้ใช้

สคริปต์เดียวลง Homebrew กับแอปชุดกลาง แล้วตั้ง RustDesk, terminal, ฟอนต์ และโฟลเดอร์ร่วมให้ รันซ้ำได้ ของที่มีแล้วจะข้ามให้

| คำสั่ง | ใช้เมื่อ |
|---|---|
| `./mac-setup.sh screen` | ช่วงแรกของเครื่องใหม่ หรือหลังลงและอัปเดตแอป ลงแอปแล้วบอกว่าต้องกดอะไรที่หน้าจอ |
| `./mac-setup.sh machine` | ช่วงที่สอง ลงส่วนที่เหลือซึ่งใช้เวลานาน ใส่ `--background` ให้ทำต่อแม้ SSH หลุด |
| `./mac-setup.sh user alice` | ให้ alice ใช้โฟลเดอร์ร่วม ตั้ง terminal และฟอนต์ แล้วลง Rust กับ `dsh` |
| `./mac-setup.sh check` | ดูว่าขาดอะไร ทั้งเครื่องและทุกบัญชี ไม่แก้อะไร |

ใช้บัญชี admin ที่ [sudo ไม่ถามรหัสผ่าน](../AGENTS.md#1-ตรวจ-sudo-ก่อนเริ่ม) รันจากโฟลเดอร์นี้โดยไม่ใส่ `sudo` ข้างหน้า ถ้าอยากดูก่อนว่าจะทำอะไร ใช้ `./mac-setup.sh --dry-run machine`

## 1. ตั้งเครื่องใหม่

ที่หน้าจอของเครื่องใหม่ สร้างบัญชีแรกซึ่งจะเป็น admin แล้วเปิด **System Settings → General → Sharing → Remote Login** จากนั้นทำต่อผ่าน SSH ใช้ชื่อเครื่อง เช่น `alice@SERVER.local` แทน IP เพราะ IP เปลี่ยนได้ หรือ [Orca](../orca/README.md#1-ใช้จากคอมพิวเตอร์) ได้

### ให้ AI ทำให้

```text
curl -fsSL https://claude.ai/install.sh | bash
curl -L https://github.com/kornkritpawit/mac-multiuser-setup/archive/refs/heads/main.tar.gz | tar xz
cd mac-multiuser-setup-main
~/.local/bin/claude
```

login แล้วสั่งว่า `อ่าน AGENTS.md แล้วตั้งเครื่องนี้ตามหัวข้อ "ตั้งเครื่องใหม่"` ใช้ AI ตัวอื่นที่อ่าน `AGENTS.md` ได้เช่นกัน

| ช่วง | คุณต้องทำอะไร |
|---|---|
| **1. อยู่หน้าจอ** | ใส่รหัสผ่านหนึ่งครั้งตอนเปิด sudo, ตอบว่าไม่เอาแอปไหน แล้วกดตามรายการที่ AI ส่งให้จนหมด |
| **2. ไปพักได้** | รอให้ AI บอกก่อน ช่วงนี้ลงเครื่องมือที่ใช้เวลานานและไม่ถามอะไรอีก |
| **3. กลับมา** | อ่านสรุป แล้วอนุญาตให้เริ่ม Orca ใหม่หนึ่งครั้ง |

### ทำเอง

เครื่องใหม่ยังไม่มี `git` ให้โหลดเป็นไฟล์แทน ถ้าเผลอพิมพ์ `git` แล้วมีหน้าต่างให้ลง Command Line Tools จะกด **Install** แล้วรอจนเสร็จ หรือกด **Cancel** ให้ Homebrew ลงให้ก็ได้ อย่าทำพร้อมกัน

```text
curl -L https://github.com/kornkritpawit/mac-multiuser-setup/archive/refs/heads/main.tar.gz | tar xz
cd mac-multiuser-setup-main/setup
```

ถ้าจะใช้เซิร์ฟเวอร์ RustDesk เดียวกับเครื่องเดิม ให้รัน `./mac-setup.sh save-rustdesk` ที่เครื่องเดิม แล้วคัดลอก `setup/rustdesk.conf` มาวางที่เดียวกันในเครื่องใหม่ ไฟล์นี้ไม่มีรหัสผ่าน และ git ไม่เก็บ

อยู่หน้าเครื่องและปลดล็อกจอไว้ รันซ้ำจนขึ้นว่า "ไม่เหลืออะไรที่ต้องกดแล้ว"

```text
./mac-setup.sh screen
```

จากนั้นรันส่วนที่ใช้เวลานาน ไม่ต้องอยู่เฝ้า ดูความคืบหน้าด้วย `tail -f ~/mac-setup.log`

```text
./mac-setup.sh --background machine
```

| สคริปต์ทำให้ | ต้องทำเองที่หน้าจอ |
|---|---|
| ลง Homebrew และทุกอย่างใน [`Brewfile`](Brewfile) แล้วปลดการกักของ macOS ให้ตัวที่ Apple ตรวจแล้ว | ลง Xcode และ WireGuard จาก App Store และ RUS PDF Editor จากผู้พัฒนา |
| ลงฟอนต์ให้ทุกบัญชี | login ในแต่ละแอป |
| สร้างโฟลเดอร์ร่วม `/Users/Shared/workspace` และเพิ่มบัญชีเราเข้ากลุ่ม `workspace` | ออกแล้วเข้าใหม่ ถ้าเพิ่งถูกเพิ่มเข้ากลุ่ม |
| ตั้งเครื่องไม่ให้หลับ และเปิดเองหลังไฟดับ | ไม่มี |
| ตรวจว่าใครเข้าจากระยะไกลได้บ้าง | ตั้ง Remote Login และ Screen Sharing ตาม[ข้อ 2](#2-ตั้งการเข้าจากระยะไกล) |
| ตั้งเซิร์ฟเวอร์ RustDesk จาก `rustdesk.conf` | ติดตั้ง service, เปิดสิทธิ์ 2 อย่าง และตั้งรหัสผ่าน ตาม[คู่มือ RustDesk](../rustdesk/README.md#1-ตั้งครั้งแรก) |
| ลง Rust และ `dsh` ในบัญชีเรา | ใส่ gateway และ token ตาม[คู่มือ dsh](../dsh/README.md#2-ตั้ง-gateway) |
| ตั้ง shell, prompt และฟอนต์ terminal ของบัญชีเรา | กด **Allow** ถ้า macOS ถามว่าให้คุม Terminal ได้ไหม |

ถ้าตอนจบยังมีรายการที่ต้องทำเอง ทำครบแล้วรัน `machine` อีกครั้ง ค่าเซิร์ฟเวอร์ RustDesk จะตั้งได้หลังติดตั้ง service แล้วเท่านั้น

## 2. ตั้งการเข้าจากระยะไกล

**ทำก่อนเพิ่มผู้ใช้คนแรก** ถ้าเปิด Remote Management ให้ทุกคน ผู้ใช้ทั่วไปจะดูและคุมจอของ admin ได้ด้วยรหัสของตัวเอง

ทำที่หน้าเครื่องใน **System Settings → General → Sharing** กด ⓘ ท้ายแต่ละสวิตช์

| สวิตช์ | ตั้งเป็น | ใครเข้าได้ |
|---|---|---|
| **Remote Management** | **ปิด** | ไม่มี |
| **Remote Login** (SSH) | เปิด, *All users* | ทุกบัญชี เพราะเป็นเครื่องสำหรับ dev ถ้าเลือก *Only these users* สคริปต์เพิ่มผู้ใช้ใหม่เข้ารายชื่อให้เอง |
| **Screen Sharing** | เปิด, *All users* หรือ *Only these users* | ต้องรู้รหัสผ่านของบัญชีตัวเอง และได้หน้าจอของตัวเอง เลือก *Only these users* ถ้าไม่อยากให้ทุกคนเปิดหน้าจอค้างไว้กิน RAM |
| ↳ Anyone may request permission to control screen | **ปิด** | |
| ↳ VNC viewers may control screen with password | **ปิด** | |

- เป้าหมายคือให้ทุกคน SSH และใช้หน้าจอของตัวเองได้ แต่ดูจอของ admin ไม่ได้
- ถ้าไม่มีใครใช้หน้าจอจากระยะไกล ให้ปิด Screen Sharing ไปเลย
- **RustDesk ไม่สนการตั้งค่านี้** เพราะพาไปที่จอที่ใช้อยู่ ไม่ว่าของใคร ให้รหัสผ่านเฉพาะคนที่ดูจอ admin ได้
- วิธีต่อเข้าจอของตัวเองและวิธีลองว่ากันได้จริง อยู่ใน[คู่มือ Screen Sharing](../screen-sharing/README.md)

`./mac-setup.sh check` ตรวจทั้งตารางนี้ให้

## 3. เพิ่มผู้ใช้ใหม่

[`mac-user.sh add`](../share-user/README.md#2-เพิ่มผู้ใช้) ให้บัญชีที่เพิ่งสร้างใช้โฟลเดอร์ร่วม ตั้ง terminal และลง Rust กับ `dsh` อยู่แล้ว ไม่ต้องสั่งเพิ่ม

ถ้าสร้างบัญชีจาก System Settings หรืออยากตั้งให้บัญชีเดิม ให้สั่งเอง ปิด Terminal ของคนนั้นก่อน เพราะ Terminal ที่เปิดอยู่จะเขียนค่าเดิมทับ

```text
./mac-setup.sh user alice
```

| ส่วน | สิ่งที่ตั้งให้ |
|---|---|
| โฟลเดอร์ร่วม | เพิ่มเข้ากลุ่ม `workspace` ให้ใช้ `/Users/Shared/workspace` ได้ ถ้ายังไม่มีโฟลเดอร์จะสร้างให้ อ่าน[ข้อควรรู้](../share-user/README.md#ข้อควรรู้)ก่อนวางไฟล์ |
| shell | เปลี่ยน shell หลักเป็น bash จาก Homebrew แล้วตั้ง `~/.bash_profile` และ `~/.bashrc` จาก [`dev-tool`](../dev-tool/README.md#2-ตั้ง-shell-ผู้ใช้แต่ละคน) ให้เจอเครื่องมือของ Homebrew |
| prompt | ธีม Oh My Posh, ble.sh และ alias จาก [`terminal-setup`](../terminal-setup/README.md) |
| ฟอนต์ | `CaskaydiaMono Nerd Font` ใน Terminal และ VS Code รวมถึง Ghostty ถ้ามีคนลงไว้ |
| Rust | `stable` พร้อม `clippy` และ `rustfmt` ใน home ของคนนั้น ราว 450 MB ถ้ามี toolchain อยู่แล้วจะไม่แตะ |
| `dsh` | ลงใน home ของคนนั้น ราว 750 MB ต่อบัญชี ถ้ามีอยู่แล้วจะไม่เปลี่ยนรุ่น เจ้าของบัญชี[ใส่ gateway และ token เอง](../dsh/README.md#2-ตั้ง-gateway) |
| RustDesk | ไม่ต้องตั้ง ดึงค่ากลางเองตอนล็อกอินหน้าจอ |

`~/.bash_profile` และ `~/.bashrc` ที่ตั้งไว้แล้วจะไม่ถูกแก้ แต่**ฟอนต์และ shell หลักจะเปลี่ยน** ค่าใน `~/.zshrc` เดิมจะไม่ถูกใช้และไม่ย้ายมาให้ จึงควรถามเจ้าของบัญชีเดิมก่อน คำสั่งนี้เปิดให้ SSH ได้ แต่ไม่ได้ลง SSH key ให้

### ผู้ใช้ทั่วไปขอลงโปรแกรม

บัญชีที่ไม่ใช่ admin รัน `brew install` แล้วจะขึ้น `Permission denied` เพราะ Homebrew เป็นของกลาง ให้ผู้ดูแลลงจากบัญชี admin ในนามเจ้าของ Homebrew ลงครั้งเดียวใช้ได้ทุกบัญชี

```bash
cd / && sudo -H -u "$(stat -f %Su /opt/homebrew)" /opt/homebrew/bin/brew install htop
```

เปลี่ยน `install htop` เป็นคำสั่งอื่นได้ เช่น `upgrade --cask claude-code@latest` ถ้าลงหรืออัปเดตแอป หรือ Claude ให้รัน `./mac-setup.sh screen` ต่อ ไม่อย่างนั้นโปรแกรมอาจค้างเพราะ macOS กักไว้

## 4. ตรวจผล

```text
./mac-setup.sh check
```

ทุกบรรทัดต้องขึ้น `ok` บรรทัดที่ขึ้น `FAIL` จะบอกวิธีแก้หรือสิ่งที่ขาด

## ข้อควรรู้

- **ลงแอปเพิ่มในเครื่อง**: ถ้าเป็นของที่ทุกเครื่องควรมี ให้เพิ่มใน `Brewfile` ด้วย แอปที่ใช้คนเดียวไม่ต้องใส่
- **ดูความเร็วเน็ตสด**: `vnstat -l` กด Ctrl+C เพื่อหยุดและดูสรุป สคริปต์ตั้งให้ดู interface ที่ออกเน็ตอยู่ตอนตั้งเครื่อง ถ้าย้ายจาก Wi-Fi ไปสาย LAN ให้ระบุเอง เช่น `vnstat -l -i en0` หรือแก้ `/opt/homebrew/etc/vnstat.conf`
- **ดู CPU และ RAM**: `htop` กด `q` เพื่อออก บัญชีที่ไม่ใช่ admin อาจเห็นตัวเลขของคนอื่นไม่ครบ ผู้ดูแลใช้ `sudo htop`
- **Homebrew มีเจ้าของได้บัญชีเดียว**: ถ้าเจ้าของไม่ใช่บัญชีเรา สคริปต์จะรัน `brew` ในนามเจ้าของให้ อย่ารัน `brew install` ข้ามบัญชีเอง
- **แอปที่มีอยู่แล้ว**: ข้ามให้ ไม่ว่าลงมาทางไหน และไม่อัปเดตให้
