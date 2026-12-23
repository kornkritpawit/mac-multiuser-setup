# คู่มือตั้ง Mac ให้หลายคนใช้ร่วมกัน

คู่มือและสคริปต์สำหรับ Mac ที่มีผู้ใช้หลายคนเข้าทาง SSH แต่ละคนใช้บัญชีของตัวเองและทำงานร่วมกันได้ โดยไม่ต้องแจกสิทธิ์ admin

เป็นฉบับ macOS ของ [linux-multi-user-setup](https://github.com/kornkritpawit/linux-multi-user-setup)

## เริ่มจากตรงไหน

| ลำดับ | คู่มือ | ได้อะไร |
|---|---|---|
| 1 | [เพิ่มผู้ใช้](share-user/README.md) | บัญชี, SSH key และโฟลเดอร์ร่วม ด้วย `mac-user.sh` |
| 2 | [เครื่องมือนักพัฒนา](dev-tool/README.md) | Node.js, Python, .NET, Rust, Android, Go, gh และ glab ผู้ดูแลลงผ่าน Homebrew ครั้งเดียว |
| เลือกใช้ | [รันโปรแกรมค้างไว้](service/README.md) | launchd แทน systemd |
| เลือกใช้ | [หน้าตา terminal](terminal-setup/README.md) | Oh My Posh และเดาคำสั่งจาก history ใน zsh |
| เลือกใช้ | [ฟอนต์](font/README.md) | ฟอนต์ชุดเดียวกับเครื่อง Windows สำหรับ terminal และเอกสารไทย |
| เลือกใช้ | [VS Code](vscode/README.md) | คำสั่ง `code` และชุด extension |
| เลือกใช้ | [WireGuard](wireguard/README.md) | เปิด VPN ครั้งเดียว ทุกบัญชีใช้ได้ และเปิดเองตอนบูต |
| เลือกใช้ | [Build แอป iOS](ios-build/README.md) | ผู้ดูแลลง Xcode และ iOS Simulator ครั้งเดียว ใช้ร่วมกันทั้งเครื่อง |
| เลือกใช้ | [เข้าหน้าจอจากระยะไกล](screen-sharing/README.md) | Screen Sharing ที่แต่ละคนเข้าจอของตัวเอง |
| เลือกใช้ | [Orca](orca/README.md) | ต่อ Orca จากคอมพิวเตอร์มาทำงานบน Mac นี้ และทำต่อบนมือถือ |

ก่อนให้สิทธิ์ใคร อ่าน [สิทธิ์ที่เท่ากับ root](share-user/README.md#สิทธิ์ที่เท่ากับ-root)

## ทดสอบอะไรไปแล้ว

Mac mini (Apple silicon) macOS 27.3.1 และ macOS 27.3 VM เมื่อ 2026-12-23 ยังไม่ได้ทดสอบบน Intel หรือ macOS รุ่นอื่น

| ส่วน | วิธีทดสอบ |
|---|---|
| เพิ่ม/ลบผู้ใช้, สิทธิ์ root, SSH, โฟลเดอร์ร่วม, launchd | [`tests/admin-e2e.sh`](tests/admin-e2e.sh) สร้างผู้ใช้จริงใน VM |
| Homebrew, เครื่องมือนักพัฒนา, terminal | [`tests/brew-e2e.sh`](tests/brew-e2e.sh) ผู้ดูแลลงตามคู่มือใน VM แล้วผู้ใช้ทั่วไปเข้าทาง SSH มาใช้ |
| ฟอนต์ | รัน [`mac-font.sh`](font/README.md) บนเครื่องจริงด้วยบัญชี admin: ลงฟอนต์ได้ทั้งในหน้าจอปกติและใน session ที่ไม่มีหน้าจอแบบเดียวกับ SSH, ตั้ง Terminal, VS Code และ Ghostty แล้วไอคอนใน Terminal ขึ้นครบ ยังไม่ได้ลองบัญชีที่ไม่ใช่ admin, iTerm2, Orca และส่วนฟอนต์ที่เพิ่มใน `brew-e2e.sh` |
| WireGuard | เปิดบนเครื่องจริงและต่อปลายทางจริง, cron เปิด VPN ให้เอง, บัญชีอื่นใช้ได้แต่อ่าน conf ไม่ได้ ยังไม่ได้ลอง reboot จริง |
| Build แอป iOS | รันด้วยมือบนเครื่องจริงด้วยบัญชี admin: build, test และเปิดแอปใน simulator, build สำหรับ iPhone แบบไม่เซ็น ยังไม่ได้ลองบัญชีที่ไม่ใช่ admin, ผ่าน SSH และการเซ็นแอป |
| เข้าหน้าจอจากระยะไกล | ผู้ใช้ทั่วไปต่อผ่าน VPN เข้าจอของตัวเองบนเครื่องจริงได้ ยังไม่ได้ยืนยันว่าการขอแชร์จอต้องรออนุญาตทุกครั้ง และยังไม่ได้ลองกับบัญชี admin คนที่สอง |
| Orca | SSH target ใช้งานจริงบนเครื่องจริงด้วยบัญชี admin, `orca-mobile.sh` ทุกคำสั่งรันบน IP ของ VPN จริง แต่ลงใน session ของผู้ใช้แทน LaunchDaemon และใช้ client แบบ CLI ในเครื่องเดียวกัน ยังไม่ได้ลองรันด้วย sudo, หลายบัญชีพร้อมกัน, มือถือจริง, Relay และ Orca Server |

ทั้งสองไฟล์ไม่ยอมรันบนเครื่องจริง ใช้ macOS VM เช่นจาก [Tart](https://github.com/openai/tart)

## ส่วนของฉบับ Linux ที่ยังไม่มีในนี้

| ส่วน | เหตุผล |
|---|---|
| `orca-server.sh` | ใช้ systemd และ binary ของ Linux บน Mac ใช้ [`orca-mobile.sh`](orca/README.md#แบบ-vpn) สำหรับมือถือ ส่วน Orca Server ยังต้อง[ทำด้วยมือ](orca/README.md#3-orca-server-แยกต่างหาก) |
| Docker และเครื่องมือ AI | ตั้งใจไม่รวมใน `main` ฉบับที่มีครบอยู่ที่ branch [`archive`](https://github.com/kornkritpawit/mac-multiuser-setup/tree/archive) |
| nginx, certbot | ยังไม่ได้ทำ |
| Herdr session กลาง | ตัว Herdr รันบน Mac ได้ แต่ส่วนที่แชร์ผ่าน systemd ยังไม่ได้ย้ายมา |

## ก่อนใช้งาน

- เปิด session ของผู้ดูแลค้างไว้อีกหน้าต่างระหว่างแก้ผู้ใช้หรือ Remote Login
- `alice`, `bob`, `SERVER` เป็นค่าตัวอย่าง
- อย่า commit รหัสผ่าน, token หรือ private key ลง repo นี้
