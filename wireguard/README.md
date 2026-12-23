# WireGuard ที่ทุกบัญชีใช้ร่วมกัน

ผู้ดูแลเปิดครั้งเดียว ทุกบัญชีบน Mac ใช้ VPN ได้เลย แต่อ่าน conf ไม่ได้ ตัวอย่างใช้ชื่อ `office` จาก `office.conf`

## เทียบกับ Ubuntu

| | Ubuntu | Mac |
|---|---|---|
| ติดตั้ง | `sudo apt install wireguard` | `brew install wireguard-tools` |
| ที่เก็บ conf | `/etc/wireguard/` | `/etc/wireguard/` |
| เปิด | `sudo wg-quick up office` | `sudo wg-quick up office` |
| เปิดเองตอนบูต | `sudo systemctl enable wg-quick@office` | cron 1 บรรทัด ดูด้านล่าง |

## 1. ติดตั้งและเปิด VPN

```bash
brew install wireguard-tools
sudo mkdir -p /etc/wireguard
sudo install -m 600 office.conf /etc/wireguard/
sudo wg-quick up office
sudo wg show
```

ถ้าเห็น `latest handshake` แปลว่าต่อติดแล้ว ชื่อที่แสดงจะเป็น `utun` ตามด้วยตัวเลข ไม่ใช่ `office` เป็นปกติของ Mac

## 2. ให้เปิดเองตอนบูต

```bash
(sudo crontab -l 2>/dev/null; echo '@reboot PATH=/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin /opt/homebrew/bin/wg-quick up office') | sudo crontab -
```

สั่งครั้งเดียวพอ คำสั่งนี้เพิ่มบรรทัดต่อท้าย ไม่ทับ cron เดิม หลัง reboot ให้เช็กด้วย `sudo wg show`

## คำสั่งที่ใช้บ่อย

```bash
sudo wg show              # ดูสถานะ
sudo wg-quick down office # ปิด
sudo wg-quick up office   # เปิด
sudo crontab -e           # ลบบรรทัด @reboot ถ้าไม่อยากให้เปิดเอง
```

## ข้อควรรู้

- เน็ตหลุดแล้วกลับมา VPN ต่อเอง แต่ถ้าโปรแกรม `wireguard-go` หยุดทำงาน ต้องสั่ง `sudo wg-quick up office` ใหม่
- `wg-quick` หา conf ใน `/opt/homebrew/etc/wireguard` ด้วย แต่ถ้าชื่อซ้ำกันจะใช้ไฟล์ใน `/etc/wireguard` ก่อน จึงควรเก็บไว้ที่เดียว
- อย่าใช้ conf ชุดเดียวกันพร้อมกันสองเครื่อง หรือเปิดซ้อนกับแอป WireGuard ที่ใช้วงเน็ตเดียวกัน
- เครื่องอื่นในวง VPN อาจเข้าถึงบริการบน Mac นี้ได้ รวมถึง SSH
- ใครแก้ conf หรือรัน `sudo wg-quick` ได้ คนนั้นเท่ากับ root เพราะ `PostUp` ใน conf รันคำสั่งเป็น root
- private key ใน conf ใช้แทนรหัสผ่านได้ อย่าส่งในแชตหรือ commit ลง git
