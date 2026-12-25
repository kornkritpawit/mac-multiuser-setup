# คู่มือตั้ง Mac ให้หลายคนใช้ร่วมกัน

คู่มือและสคริปต์สำหรับ Mac ที่มีผู้ใช้หลายคนเข้าทาง SSH แต่ละคนใช้บัญชีของตัวเองและทำงานร่วมกันได้ โดยไม่ต้องแจกสิทธิ์ admin

เป็นฉบับ macOS ของ [linux-multi-user-setup](https://github.com/kornkritpawit/linux-multi-user-setup)

## เริ่มจากตรงไหน

| ลำดับ | คู่มือ | ได้อะไร |
|---|---|---|
| 0 | [ตั้งเครื่องใหม่](setup/README.md) | Homebrew, แอปทั้งชุด, ฟอนต์, RustDesk, terminal และโฟลเดอร์ร่วม ด้วย `mac-setup.sh` |
| 1 | [เพิ่มผู้ใช้](share-user/README.md) | บัญชี, SSH key และโฟลเดอร์ร่วม ด้วย `mac-user.sh` |
| 2 | [เครื่องมือนักพัฒนา](dev-tool/README.md) | Node.js, Python, .NET, Rust, Android, Go, gh และ glab ผู้ดูแลลงผ่าน Homebrew ครั้งเดียว |
| เลือกใช้ | [รันโปรแกรมค้างไว้](service/README.md) | launchd แทน systemd |
| เลือกใช้ | [หน้าตา terminal](terminal-setup/README.md) | ใช้ bash เหมือน Linux พร้อม Oh My Posh และตัวเดาคำสั่งจาก history |
| เลือกใช้ | [ฟอนต์](font/README.md) | ฟอนต์ชุดเดียวกับเครื่อง Windows สำหรับ terminal และเอกสารไทย |
| เลือกใช้ | [VS Code](vscode/README.md) | คำสั่ง `code` และชุด extension |
| เลือกใช้ | [WireGuard](wireguard/README.md) | เปิด VPN ครั้งเดียว ทุกบัญชีใช้ได้ และเปิดเองตอนบูต |
| เลือกใช้ | [Build แอป iOS](ios-build/README.md) | ผู้ดูแลลง Xcode และ iOS Simulator ครั้งเดียว ใช้ร่วมกันทั้งเครื่อง |
| เลือกใช้ | [เข้าหน้าจอจากระยะไกล](screen-sharing/README.md) | Screen Sharing ที่แต่ละคนเข้าจอของตัวเอง |
| เลือกใช้ | [RustDesk](rustdesk/README.md) | ตั้งครั้งเดียวใช้ได้ทุกบัญชี ต่อเข้าหน้าจอที่ใช้อยู่ได้จากทุกระบบ |
| เลือกใช้ | [Orca](orca/README.md) | ต่อ Orca จากคอมพิวเตอร์มาทำงานบน Mac นี้ และทำต่อบนมือถือ |
| เลือกใช้ | [DeepSeek Harness](dsh/README.md) | คำสั่ง `dsh` สำหรับแชตใน Orca และ terminal ต่อผ่าน LLM gateway ได้ |
| เมื่อสั่งเท่านั้น | [Docker](docker/README.md) | เลือกได้ 4 แบบ ตั้งแต่สั่งไปที่เครื่อง Linux จนถึงใช้ร่วมกันหลายคน สคริปต์ไม่ลงให้ |

ก่อนให้สิทธิ์ใคร อ่าน [สิทธิ์ที่เท่ากับ root](share-user/README.md#สิทธิ์ที่เท่ากับ-root)

## ทดสอบอะไรไปแล้ว

Mac mini (Apple silicon) macOS 27.3.1 และ macOS 27.3 VM เมื่อ 2026-12-23 ถึง 2026-12-25 ยังไม่ได้ทดสอบบน Intel หรือ macOS รุ่นอื่น

| ส่วน | วิธีทดสอบ |
|---|---|
| เพิ่ม/ลบผู้ใช้, สิทธิ์ root, SSH, โฟลเดอร์ร่วม, launchd | [`tests/admin-e2e.sh`](tests/admin-e2e.sh) สร้างผู้ใช้จริงใน VM |
| Homebrew, เครื่องมือนักพัฒนา, terminal | [`tests/brew-e2e.sh`](tests/brew-e2e.sh) ผู้ดูแลลงตามคู่มือใน VM แล้วผู้ใช้ทั่วไปเข้าทาง SSH มาใช้ ส่วน .NET 10 คู่กับ 11 ลองบนเครื่องจริงแทน: build และเปิดแอปได้ทั้งสองรุ่น ทั้งใน shell ปกติและแบบไม่มีค่าตั้งใดๆ ชุด bash (ble.sh, prompt, completion) ลองกับ 2 บัญชีบนเครื่องจริงทั้งใน terminal และผ่าน SSH ทั้งสองเรื่องยังไม่ได้รันใน VM |
| ฟอนต์ | รัน [`mac-font.sh`](font/README.md) บนเครื่องจริงด้วยบัญชี admin: ลงฟอนต์ได้ทั้งในหน้าจอปกติและใน session ที่ไม่มีหน้าจอแบบเดียวกับ SSH, ตั้ง Terminal, VS Code และ Ghostty แล้วไอคอนใน Terminal ขึ้นครบ, บัญชีที่ไม่ได้ล็อกอินหน้าจอหาฟอนต์เจอและเขียนโปรไฟล์ Terminal จำลองได้ ยังไม่ได้ลองบัญชีที่ไม่ใช่ admin, iTerm2, Orca และส่วนฟอนต์ที่เพิ่มใน `brew-e2e.sh` |
| ตั้งเครื่องใหม่ | รัน `mac-setup.sh` บนเครื่องจริงที่ลงครบแล้ว: ไม่ลงซ้ำและไม่เปลี่ยนค่าเดิม, ตั้งฟอนต์ Terminal ในไฟล์ตั้งค่าจำลองได้ทั้งแบบว่างและแบบมีโปรไฟล์เดิม, ตั้ง shell ใน home เปล่าได้, สร้างโฟลเดอร์ร่วมด้วยกลุ่มชั่วคราวได้ทั้งครั้งแรกและรันซ้ำ ไม่ยอมใช้โฟลเดอร์ที่คนอื่นสร้างดักไว้, ตรวจสวิตช์ใน Sharing ถูกด้วยค่าจำลอง ใช้ตั้ง Mac mini เครื่องใหม่จริงโดยให้ AI ทำผ่าน Orca แล้ว Homebrew, แอป, ฟอนต์, bash, Rust และ `dsh` ลงครบ และเจอโปรแกรมที่ macOS กักไว้ทำให้ agent ค้าง ซึ่งแก้ในสคริปต์แล้ว ยังไม่ได้เริ่มจากเครื่องเปล่าด้วยรุ่นที่แก้แล้ว, บัญชีที่เพิ่งสร้างจริง และการตั้งค่าเซิร์ฟเวอร์ RustDesk ให้เครื่องใหม่ |
| WireGuard | เปิดบนเครื่องจริงและต่อปลายทางจริง, cron เปิด VPN ให้เอง, บัญชีอื่นใช้ได้แต่อ่าน conf ไม่ได้ ยังไม่ได้ลอง reboot จริง |
| Build แอป iOS | รันด้วยมือบนเครื่องจริงด้วยบัญชี admin: build, test และเปิดแอปใน simulator, build สำหรับ iPhone แบบไม่เซ็น ยังไม่ได้ลองบัญชีที่ไม่ใช่ admin, ผ่าน SSH และการเซ็นแอป |
| เข้าหน้าจอจากระยะไกล | ผู้ใช้ทั่วไปต่อผ่าน VPN เข้าจอของตัวเองบนเครื่องจริงได้ ยังไม่ได้ยืนยันว่าการขอแชร์จอต้องรออนุญาตทุกครั้ง และยังไม่ได้ลองกับบัญชี admin คนที่สอง |
| RustDesk | บนเครื่องจริง: สิทธิ์เป็นของทั้งเครื่อง, 3 บัญชีมีค่าตรงกับ root, ต่อเข้าหน้า login ได้, เปลี่ยนค่าด้วย `--option` แล้วลงทั้ง root และบัญชีที่ล็อกอินอยู่, ปิดและเปิด RustDesk ของบัญชีอื่น ยังไม่ได้ลองบัญชีที่เพิ่งสร้าง |
| Orca | SSH target ใช้งานจริงบนเครื่องจริงด้วยบัญชี admin, `orca-mobile.sh` ลงด้วย sudo เป็น LaunchDaemon บน IP ของ VPN จริงหนึ่งบัญชี, อัปเดตจากรุ่นเก่าที่พอร์ตไม่คงที่, ออกรหัสมือถือแล้วต่อด้วย client แบบ CLI ในเครื่องเดียวกัน ส่วนพอร์ตของสองบัญชีสลับกันและ VPN หลุดแล้วกลับมา ลองกับ Orca และ IP จำลอง ยังไม่ได้ลองหลายบัญชีจริงพร้อมกัน, reboot, มือถือจริง, Relay และ Orca Server |
| DeepSeek Harness | ลง `dsh` 0.3.0-rc.4 บนเครื่องจริง, Orca เห็นโมเดล, ตัวอย่าง config ส่ง token และ effort ถูกต้องไปที่ gateway จำลอง ยังไม่ได้ลองกับ gateway จริงและแชตใน Orca |
| Docker | Colima 0.10.3 รายคนบนเครื่องจริง: `run`, `build`, `compose`, mount, เปิดพอร์ต และปิดแล้วคืน RAM ส่วน Colima กลางตรวจแค่รูปแบบไฟล์ plist |

ทั้งสองไฟล์ไม่ยอมรันบนเครื่องจริง ใช้ macOS VM เช่นจาก [Tart](https://github.com/openai/tart)

## ส่วนของฉบับ Linux ที่ยังไม่มีในนี้

| ส่วน | เหตุผล |
|---|---|
| `orca-server.sh` | ใช้ systemd และ binary ของ Linux บน Mac ใช้ [`orca-mobile.sh`](orca/README.md#แบบ-vpn) สำหรับมือถือ ส่วน Orca Server ยังต้อง[ทำด้วยมือ](orca/README.md#3-orca-server-แยกต่างหาก) |
| คู่มือเครื่องมือ AI | ตั้งใจไม่รวมใน `main` ยกเว้น [`dsh`](dsh/README.md) และรายชื่อแอป AI ใน [`setup/Brewfile`](setup/Brewfile) ฉบับที่มีครบอยู่ที่ branch [`archive`](https://github.com/kornkritpawit/mac-multiuser-setup/tree/archive) |
| nginx, certbot | ยังไม่ได้ทำ |
| Herdr session กลาง | ตัว Herdr รันบน Mac ได้ แต่ส่วนที่แชร์ผ่าน systemd ยังไม่ได้ย้ายมา |

## ก่อนใช้งาน

- เปิด session ของผู้ดูแลค้างไว้อีกหน้าต่างระหว่างแก้ผู้ใช้หรือ Remote Login
- `alice`, `bob`, `SERVER` เป็นค่าตัวอย่าง
- อย่า commit รหัสผ่าน, token หรือ private key ลง repo นี้
