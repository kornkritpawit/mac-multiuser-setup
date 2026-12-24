# ฟอนต์สำหรับ terminal และเอกสารไทย

ใช้ฟอนต์ชุดเดียวกับ [window-dev-tool-installer](https://github.com/kornkritpawit/window-dev-tool-installer) สลับเครื่อง Windows กับ Mac แล้วหน้าตาเหมือนกัน ไฟล์อยู่ในโฟลเดอร์นี้ครบ ไม่ต้องโหลดเพิ่ม

| ฟอนต์ | ไฟล์ | ใช้กับ |
|---|---|---|
| CaskaydiaMono Nerd Font 3.5.1 | `CascadiaMono.tar.xz` | terminal มีไอคอนที่ [Oh My Posh](../terminal-setup/README.md) ใช้ |
| TH SarabunPSK | `THSARABUN_PSK.zip` | เอกสารภาษาไทย |

ทำบนเครื่องที่เปิดหน้าต่าง terminal ถ้าเข้ามาทาง SSH ให้ทำที่เครื่องต้นทาง

## 1. ลงฟอนต์ (ผู้ดูแล)

รันจากโฟลเดอร์นี้ด้วยบัญชี admin ไม่ต้องใส่ `sudo` ลงใน `/Library/Fonts` ครั้งเดียว ทุกบัญชีใช้ได้

```bash
./mac-font.sh install
```

บัญชีที่ไม่ใช่ admin ใช้ `./mac-font.sh install --user` เพื่อลงใน `~/Library/Fonts` ของตัวเอง

## 2. ตั้งแอป terminal (ผู้ใช้แต่ละคน)

ถ้าเปิด Terminal อยู่ macOS จะถามว่าให้ควบคุม Terminal ได้ไหม ให้กด **Allow** ถ้าปิดอยู่ สคริปต์ตั้งให้ได้เลย ผู้ดูแลจึงตั้งแทนคนอื่นได้ด้วย [`mac-setup.sh user alice`](../setup/README.md#3-เพิ่มผู้ใช้ใหม่)

```text
./mac-font.sh terminal
```

| แอป | ตั้งอย่างไร |
|---|---|
| Terminal | สคริปต์เปลี่ยนฟอนต์ของโปรไฟล์เริ่มต้น ขนาดและสีเหมือนเดิม |
| VS Code | สคริปต์ใส่ `terminal.integrated.fontFamily` และขนาด 13 ถ้า `settings.json` มี comment จะไม่แก้ไฟล์ แต่บอกบรรทัดที่ต้องใส่เอง |
| Ghostty | สคริปต์ใส่ `font-family` ถ้าเปิดแอปอยู่ให้กด `⌘⇧,` |
| iTerm2 | ตั้งเองที่ Settings → Profiles → Text → Font |
| Orca | ตั้งเองที่ Settings → Appearance → Terminal → Font family |

สองแอปหลังให้เลือก `CaskaydiaMono Nerd Font`

## 3. ตรวจผล

ทุกบรรทัดต้องขึ้น `ok`

```bash
./mac-font.sh check
```

## ข้อควรรู้

- **ไม่เห็นชื่อฟอนต์ในแอป**: ปิดแอปแล้วเปิดใหม่
- **ลง TH Sarabun แค่ 4 จาก 10 ไฟล์ใน zip**: ที่เหลือใช้ชื่อฟอนต์ซ้ำกัน และชุด `THSARABUNIT๙` แสดงเลขอารบิกเป็นเลขไทย ถ้าลงรวมกันเลขในเอกสารอาจเปลี่ยนไป
- **อัปเดต**: โหลด `CascadiaMono.tar.xz` จาก [Nerd Fonts](https://github.com/ryanoasis/nerd-fonts/releases/latest) มาทับไฟล์เดิม แก้เลขรุ่นในตารางข้างบน แล้วทำข้อ 1 ใหม่
- **ถอน**: ลบ `CaskaydiaMonoNerdFont*.ttf` และ `THSarabun*.ttf` ใน `/Library/Fonts` แล้วเลือกฟอนต์อื่นในแอป
- **เคยลง Meslo ตามคู่มือเดิม**: ไม่ได้ใช้แล้ว ลบ `MesloLG*NerdFont*.ttf` ใน `~/Library/Fonts` ได้
- ทั้งสองฟอนต์แจกต่อได้ฟรี แต่ห้ามขายแยกเดี่ยว CaskaydiaMono ใช้ SIL OFL 1.1 (มี `LICENSE` ในไฟล์ที่บีบไว้) ส่วน TH Sarabun เป็นของกรมทรัพย์สินทางปัญญาและ SIPA
