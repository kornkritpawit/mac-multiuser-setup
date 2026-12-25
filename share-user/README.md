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

อย่าให้สิ่งเหล่านี้กับผู้ใช้ทั่วไป แม้จะดูเหมือนสิทธิ์จำกัด

- กลุ่ม `admin` เพราะใช้ `sudo` ได้ทุกคำสั่ง Mac ไม่มี admin แบบจำกัดสิทธิ์
- สิทธิ์เขียน `/opt/homebrew` เพราะแทรกโปรแกรมที่ผู้ดูแลจะรันได้ ดู [dev-tool](../dev-tool/README.md)
- สิทธิ์เขียน `/Library/LaunchDaemons`, `/etc` หรือสคริปต์ที่ root รัน
- sudoers ที่อนุญาตคำสั่งซึ่งรันโปรแกรมอื่นต่อได้ เช่น `brew`, `find`, `vim`, `less`, `tar`
- สิทธิ์ใช้บัญชีอื่นที่เป็น admin เช่น `sudo -u ADMIN`, รหัสผ่าน หรือ SSH key ของผู้ดูแล

### บัญชี root และบัญชีผู้ดูแล

- macOS ปิดบัญชี `root` มาให้ ปล่อยปิดไว้ ใช้ `sudo` จากบัญชี admin แทน ถ้าเคยเปิด ให้ปิดด้วย `dsenableroot -d`
- มี admin เท่าที่จำเป็น และให้แต่ละคนใช้บัญชีของตัวเอง อย่าใช้บัญชี admin ร่วมกัน เพราะจะไม่รู้ว่าใครทำอะไร
- ถอนสิทธิ์ admin ด้วย `sudo dseditgroup -o edit -d USER -t user admin` ต้องเหลือ admin ที่ login ได้อย่างน้อยหนึ่งบัญชี
- อย่าถอนสิทธิ์หรือลบบัญชีที่เป็นเจ้าของ `/opt/homebrew` จนกว่าจะย้ายเจ้าของไปให้ admin คนอื่น
- อย่าเปิด AI agent แบบข้ามการขออนุญาตในบัญชี admin

## 1. เตรียมเครื่อง (ครั้งเดียว)

ถ้าตั้งเครื่องด้วย [`mac-setup.sh machine`](../setup/README.md) แล้ว โฟลเดอร์ร่วมและการตั้งไม่ให้เครื่องหลับทำให้แล้ว เหลือเปิด Remote Login กับ `chmod 700 ~`

เปิด **System Settings → General → Sharing → Remote Login** และเลือก *All users* ให้ทุกบัญชี SSH ได้ ถ้าอยากจำกัด เลือก *Only these users* แล้วสคริปต์จะเพิ่มผู้ใช้ใหม่เข้ารายชื่อให้

```bash
chmod 700 ~                                 # home ของผู้ดูแลก็ต้องปิด
sudo ./mac-user.sh init                     # กลุ่ม workspace และ /Users/Shared/workspace
sudo dseditgroup -o edit -a "$USER" -t user workspace     # ให้ผู้ดูแลใช้โฟลเดอร์ร่วมด้วย
sudo pmset -a sleep 0 autorestart 1         # ไม่หลับ และเปิดเองหลังไฟดับ
```

ถ้า `init` แจ้งว่าโฟลเดอร์มีอยู่แล้วและไม่ใช่ของ root ให้ดูว่ามีไฟล์ข้างในไหม ถ้าว่างให้ลบด้วย `rmdir /Users/Shared/workspace` แล้วรันใหม่ หลังเพิ่มตัวเองเข้ากลุ่ม ให้ logout แล้ว login ใหม่

ถ้าเปิด FileVault ไว้ หลัง reboot จะใช้ SSH key ไม่ได้จนกว่าจะปลดล็อกดิสก์ ตั้งแต่ macOS 26 ปลดล็อกผ่าน SSH ด้วยรหัสผ่านได้ (`man apple_ssh_and_filevault`)

## 2. เพิ่มผู้ใช้

ให้ผู้ใช้สร้าง key บนเครื่องของตัวเองด้วย `ssh-keygen -t ed25519` แล้วส่งเฉพาะไฟล์ `.pub` มา **อย่าใช้ `authorized_keys` ของผู้ดูแล** เพราะ key ของผู้ดูแลจะเข้าบัญชีนี้ได้ ส่วนเจ้าของบัญชีกลับเข้าไม่ได้

```bash
./mac-user.sh --dry-run add alice --key alice.pub     # ดูก่อนว่าจะทำอะไร
sudo ./mac-user.sh add alice --key alice.pub --name "Alice"
```

สคริปต์สร้างบัญชีที่ไม่ใช่ admin, ตั้ง home เป็น `700`, ลง key และเพิ่มเข้ากลุ่ม `workspace` บัญชีที่เพิ่งสร้างจะได้ [shell, prompt, ฟอนต์ terminal, Rust และ `dsh`](../setup/README.md#3-เพิ่มผู้ใช้ใหม่) ด้วย การลง `dsh` ใช้เวลาหลายนาที รันซ้ำกับบัญชีเดิมได้

บัญชีได้รหัสผ่านสุ่มที่ไม่มีใครรู้ จึงเข้าได้ทาง SSH key อย่างเดียว ถ้าต้อง login ที่หน้าจอ ให้ตั้งรหัสด้วย `sudo passwd alice`

## 3. ตรวจผล

```bash
./mac-user.sh check
```

`check` ตรวจ home, กลุ่ม admin, บัญชี root และเจ้าของ `/opt/homebrew` ให้ทุกครั้ง จากนั้นให้ผู้ใช้ SSH จากเครื่องตัวเองจริง แล้วรันทีละบรรทัด

| คำสั่งที่รันเป็น alice | ผลที่ต้องได้ |
|---|---|
| `id -Gn` | มี `workspace` และไม่มี `admin` |
| `sudo -n id` | ถูกปฏิเสธ |
| `ls /Users/ADMIN` | `Permission denied` |
| `touch /opt/homebrew/bin/x` | `Permission denied` |
| `touch /Users/Shared/workspace/.t && rm /Users/Shared/workspace/.t` | ผ่าน |

## 4. บังคับปิดแอปหรือ sign out

บอกให้ผู้ใช้บันทึกงานก่อนเสมอ การบังคับปิดทำให้งานที่ยังไม่บันทึกหาย ใช้เมื่อโปรแกรมค้าง หรือต้องตัดการใช้งานด้วยเหตุผลด้านความปลอดภัย เลือกข้อที่เบาที่สุดที่พอ คำสั่งชุดนี้ยังไม่ได้ทดสอบ

| ต้องการ | คำสั่ง |
|---|---|
| ปิดแอปเดียว | `sudo pkill -u alice -x Terminal` |
| sign out จากหน้าจอ | `sudo launchctl bootout gui/$(id -u alice)` |
| ปิดทุกโปรแกรมของผู้ใช้ รวม SSH และงานเบื้องหลัง | `sudo pkill -9 -u alice` |

การ sign out ไม่ได้ห้าม login ใหม่ ถ้าต้องการระงับการเข้าจากระยะไกล ให้ถอนสิทธิ์ก่อน แล้วค่อยตัด session ที่ค้างอยู่

```bash
sudo dseditgroup -o edit -d alice -t user com.apple.access_ssh
sudo dseditgroup -o edit -d alice -t user com.apple.access_screensharing
sudo pkill -9 -u alice
```

ไฟล์ของผู้ใช้ยังอยู่ครบ และยัง login ที่หน้าเครื่องได้ถ้ารู้รหัสผ่าน ให้สิทธิ์คืนด้วยคำสั่งเดิมโดยเปลี่ยน `-d` เป็น `-a`

### รีเซ็ตรหัสผ่าน

ใช้เมื่อผู้ใช้ลืมรหัสผ่านหรือเปลี่ยนรหัสโดยไม่แจ้ง ผู้ดูแลดูรหัสเดิมไม่ได้ แต่ตั้งรหัสใหม่ทับได้

```bash
sudo passwd alice
```

- ไฟล์ใน home ไม่หาย แต่ login keychain ยังล็อกด้วยรหัสเดิม ถ้าไม่มีใครรู้รหัสเดิม ต้องสร้าง keychain ใหม่ และรหัสที่บันทึกไว้ในอันเก่าจะเปิดไม่ได้
- session ที่เปิดอยู่และ SSH key ยังใช้ได้ และผู้ใช้เปลี่ยนรหัสเองได้อีก ถ้าต้องการระงับการเข้า ให้ถอนสิทธิ์และตัด session ตามด้านบนด้วย

## 5. ลบผู้ใช้

```bash
sudo ./mac-user.sh remove alice                  # เก็บ /Users/alice ไว้
sudo ./mac-user.sh remove alice --delete-home    # ลบ home ด้วย กู้คืนไม่ได้
```

ถ้าผู้ใช้มี [service](../service/README.md) ให้ถอน plist ก่อน ไฟล์ในโฟลเดอร์ร่วมไม่ถูกลบ

## ข้อควรรู้

- สมาชิก `workspace` อ่าน แก้ และลบไฟล์ของกันได้ทั้งหมด งานส่วนตัวและความลับให้เก็บใน home
- ไฟล์ที่ `mv` เข้ามาไม่ได้รับ ACL เพื่อนอาจแก้ไม่ได้ ให้ใช้ `cp` แทน
- สคริปต์, git hook หรือ virtualenv ในโฟลเดอร์ร่วมถูกคนอื่นแก้ได้ อย่าให้ root, ผู้ดูแล หรือ LaunchDaemon รันไฟล์จากที่นี่
- ถ้า git แจ้ง `dubious ownership` ให้เจ้าตัวรัน `git config --global --add safe.directory /Users/Shared/workspace/PROJECT` เฉพาะ repo ที่เชื่อถือ
- อย่าคัดลอก `~/.claude` ของผู้ดูแลไปให้ เพราะอาจมี token ให้แต่ละคน login เอง ค่าที่ต้องการบังคับใช้ทั้งเครื่องและไม่ใช่ความลับ ใส่ใน `/Library/Application Support/ClaudeCode/managed-settings.json` ([เอกสาร](https://code.claude.com/docs/en/managed-settings))
