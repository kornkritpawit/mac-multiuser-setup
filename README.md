# คู่มือตั้ง Mac ให้หลายคนใช้ร่วมกัน

คู่มือ สคริปต์ และ Claude Code agent สำหรับ Mac ที่มีผู้ใช้หลายคนเข้าทาง SSH แต่ละคนใช้บัญชีของตัวเองและทำงานร่วมกันได้ โดยไม่ต้องแจกสิทธิ์ admin

เป็นฉบับ macOS ของ [linux-multi-user-setup](https://github.com/kornkritpawit/linux-multi-user-setup)

## เริ่มจากตรงไหน

| ลำดับ | คู่มือ | ได้อะไร |
|---|---|---|
| 1 | [เพิ่มผู้ใช้](share-non-admin-user/README.md) | บัญชี, SSH key และโฟลเดอร์ร่วม ด้วย `mac-user.sh` |
| 2 | [เครื่องมือนักพัฒนา](dev-tool/README.md) | AI CLI, Node.js, Python, .NET, Rust, Android, Go, gh และ glab ใน home ของแต่ละคน |
| เลือกใช้ | [Docker](docker/README.md) | Colima แยกรายคน |
| เลือกใช้ | [รันโปรแกรมค้างไว้](service/README.md) | launchd แทน systemd |
| เลือกใช้ | [หน้าตา terminal](terminal-setup/README.md) | Oh My Posh และเดาคำสั่งจาก history ใน zsh |
| เลือกใช้ | [WireGuard](wireguard/README.md) | เปิด VPN ครั้งเดียว ทุกบัญชีใช้ได้ และเปิดเองตอนบูต |
| เลือกใช้ | [Build แอป iOS](ios-build/README.md) | ผู้ดูแลลง Xcode และ iOS Simulator ครั้งเดียว ใช้ร่วมกันทั้งเครื่อง |

## ใช้ผ่าน agent

[`mac-setup`](.claude/agents/mac-setup.md) เป็น agent ของ Claude Code ที่ตรวจเครื่องและพาทำตามคู่มือ เปิดจากโฟลเดอร์ของ repo นี้

```bash
claude --agent mac-setup
```

แล้วสั่งเป็นภาษาปกติ เช่น "ตรวจเครื่องนี้ให้หน่อย" หรือ "เพิ่มผู้ใช้ alice" ขั้นที่ต้องใช้ sudo agent จะให้คำสั่งมา เราเป็นคนรันเอง

## ทดสอบอะไรไปแล้ว

Mac mini (Apple silicon) macOS 27.3.1 และ macOS 27.3 VM เมื่อ 2026-12-23 ยังไม่ได้ทดสอบบน Intel หรือ macOS รุ่นอื่น

| ส่วน | วิธีทดสอบ |
|---|---|
| เพิ่ม/ลบผู้ใช้, SSH, โฟลเดอร์ร่วม, launchd | [`tests/admin-e2e.sh`](tests/admin-e2e.sh) สร้างผู้ใช้จริงใน VM |
| เครื่องมือนักพัฒนา | [`tests/dev-tool.sh`](tests/dev-tool.sh) ดึงคำสั่งจากคู่มือไปรันใน home ชั่วคราว |
| Docker, terminal, build แอป Android | รันตามคู่มือด้วยมือใน home ชั่วคราว |
| WireGuard | เปิดบนเครื่องจริงและต่อปลายทางจริง, cron เปิด VPN ให้เอง, บัญชีอื่นใช้ได้แต่อ่าน conf ไม่ได้ ยังไม่ได้ลอง reboot จริง |
| Build แอป iOS | รันด้วยมือบนเครื่องจริงด้วยบัญชี admin: build, test และเปิดแอปใน simulator, build สำหรับ iPhone แบบไม่เซ็น ยังไม่ได้ลองบัญชีที่ไม่ใช่ admin, ผ่าน SSH และการเซ็นแอป |

`admin-e2e.sh` ไม่ยอมรันบนเครื่องจริง ใช้ macOS VM เช่นจาก [Tart](https://github.com/openai/tart)

## ส่วนของฉบับ Linux ที่ยังไม่มีในนี้

| ส่วน | เหตุผล |
|---|---|
| Orca Server (`orca-server.sh`) | ไม่มี binary ของ macOS มีแต่ `orca-server-linux-*` |
| Orca mobile proxy | อ่าน `/proc` ซึ่ง macOS ไม่มี |
| nginx, certbot | ยังไม่ได้ทำ ต้องเลือกวิธีติดตั้ง nginx ที่ใช้ร่วมกันหลายคนก่อน |
| Herdr session กลาง | ตัว Herdr รันบน Mac ได้ แต่ส่วนที่แชร์ผ่าน systemd ยังไม่ได้ย้ายมา |
| DeepSeek Harness | ยังไม่ได้ทดสอบ |

## ก่อนใช้งาน

- เปิด session ของผู้ดูแลค้างไว้อีกหน้าต่างระหว่างแก้ผู้ใช้หรือ Remote Login
- `alice`, `bob`, `SERVER` เป็นค่าตัวอย่าง
- อย่า commit รหัสผ่าน, token หรือ private key ลง repo นี้
