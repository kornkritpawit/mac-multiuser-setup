# Terminal setup: Oh My Posh + zsh-autosuggestions

ตั้ง prompt และตัวเดาคำสั่งของ zsh ให้เหมือนกันทุกบัญชี ผู้ดูแลลงโปรแกรมครั้งเดียว ส่วนธีม `~/.zshrc` และฟอนต์ตั้งแยกในแต่ละบัญชี

| ส่วน | หน้าที่ | เวอร์ชันที่ทดสอบ |
|---|---|---|
| [Oh My Posh](https://ohmyposh.dev) | วาด prompt | 33.4.4 |
| [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions) | เดาคำสั่งจาก history | 0.7.1 |
| `paradox.omp.json` | ธีมเดียวกับ [ชุด Linux](https://github.com/kornkritpawit/linux-multi-user-setup/tree/main/terminal-setup) | อยู่ในโฟลเดอร์นี้ |

ชุด Linux ใช้ ble.sh ซึ่งเป็นของ bash ส่วน Mac ใช้ zsh เป็นค่าเริ่มต้น จึงเปลี่ยนมาใช้ zsh-autosuggestions

## 1. ติดตั้ง (ผู้ดูแล)

ต้องมี [Homebrew](https://brew.sh) ก่อน ใช้บัญชี admin ที่เป็นเจ้าของ Homebrew ลงและอัปเดตบัญชีเดียว ไม่ต้องใส่ `sudo`

```bash
brew install oh-my-posh zsh-autosuggestions
```

## 2. ตั้งค่า (ผู้ใช้แต่ละคน)

บัญชีที่ยังไม่มี repo นี้ ให้ clone ก่อน

```text
git clone https://github.com/kornkritpawit/mac-multiuser-setup.git ~/mac-multiuser-setup
cd ~/mac-multiuser-setup/terminal-setup
```

แล้วรันจากโฟลเดอร์นี้

```bash
mkdir -p ~/.config/oh-my-posh
cp paradox.omp.json ~/.config/oh-my-posh/
```

ใส่ล่างสุดของ `~/.zshrc` ถ้ายังไม่มีไฟล์นี้ให้สร้างใหม่

```zsh
HISTSIZE=10000
SAVEHIST=20000
eval "$(/opt/homebrew/bin/oh-my-posh init zsh --config "$HOME/.config/oh-my-posh/paradox.omp.json")"
source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh
```

เปิดหน้าต่าง terminal ใหม่ หรือรัน `exec zsh` แล้วกด `→` เพื่อรับข้อความที่เดาให้

## 3. ฟอนต์

ลงบนเครื่องที่เปิดหน้าต่าง terminal ถ้าเข้ามาทาง SSH ให้ลงที่เครื่องต้นทาง คำสั่งนี้ลงใน `~/Library/Fonts` ของตัวเอง

```bash
oh-my-posh font install meslo
```

แล้วเลือกฟอนต์ในแอปที่ใช้ ลงฟอนต์อย่างเดียวยังไม่พอ

| แอป | ตั้งที่ |
|---|---|
| Terminal.app | Settings → Profiles → เลือก profile ที่ใช้ → Text → Font → Change… → `MesloLGM Nerd Font` |
| VS Code | ใส่ `"terminal.integrated.fontFamily": "MesloLGM Nerd Font"` ใน `settings.json` |

ถ้าไม่เห็นชื่อฟอนต์ ให้ปิดแอปแล้วเปิดใหม่

## 4. ตรวจผล

```bash
oh-my-posh version
oh-my-posh print primary --config ~/.config/oh-my-posh/paradox.omp.json --shell zsh --plain
```

- **ไอคอนเป็นสี่เหลี่ยม**: terminal ยังไม่ได้เลือก Nerd Font ดูข้อ 3
- **แก้ธีมแล้วไม่เปลี่ยน**: เปิด shell ใหม่ หรือใช้ `oh-my-posh enable reload`
- ไฟล์ธีมมี comment แบบ `//` จึงใช้กับ `jq` ไม่ได้ แต่ Oh My Posh อ่านได้
