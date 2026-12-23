# Terminal setup: Oh My Posh + zsh-autosuggestions

ตั้ง prompt และตัวเดาคำสั่งของ zsh ให้เหมือนกันทุกบัญชี แต่ละคนลงใน home ของตัวเอง ไม่ต้องใช้ sudo รันคำสั่งจากโฟลเดอร์นี้

| ส่วน | หน้าที่ | เวอร์ชันที่ทดสอบ |
|---|---|---|
| [Oh My Posh](https://ohmyposh.dev) | วาด prompt | v31.8.0 |
| [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions) | เดาคำสั่งจาก history | v0.7.1 |
| `paradox.omp.json` | ธีมเดียวกับ [ชุด Linux](https://github.com/kornkritpawit/linux-multi-user-setup/tree/main/terminal-setup) | อยู่ในโฟลเดอร์นี้ |

ชุด Linux ใช้ ble.sh ซึ่งเป็นของ bash ส่วน Mac ใช้ zsh เป็นค่าเริ่มต้น จึงเปลี่ยนมาใช้ zsh-autosuggestions

## 1. ติดตั้ง

```bash
mkdir -p ~/.local/bin ~/.config/oh-my-posh && touch ~/.zshrc
curl -fsSL https://ohmyposh.dev/install.sh | bash -s -- -d ~/.local/bin -v v31.8.0
cp paradox.omp.json ~/.config/oh-my-posh/
git clone --depth 1 --branch v0.7.1 https://github.com/zsh-users/zsh-autosuggestions ~/.local/share/zsh-autosuggestions
```

## 2. แก้ `~/.zshrc`

ใส่ล่างสุดของไฟล์ บรรทัด `PATH` ต้องอยู่ก่อน `oh-my-posh init`

```zsh
export PATH="$HOME/.local/bin:$PATH"
HISTSIZE=10000
SAVEHIST=20000

if [[ -o interactive ]]; then
    eval "$(oh-my-posh init zsh --config "$HOME/.config/oh-my-posh/paradox.omp.json")"
    source "$HOME/.local/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
fi
```

จากนั้นรัน `exec zsh` กด `→` เพื่อรับข้อความที่เดาให้

## 3. ฟอนต์

ลงบนเครื่องที่เปิดหน้าต่าง terminal ถ้าเข้ามาทาง SSH ให้ลงที่เครื่องต้นทาง

```bash
oh-my-posh font install meslo
```

แล้วเลือก `MesloLGM Nerd Font` ใน settings ของ terminal

## 4. ตรวจผล

```bash
oh-my-posh version
oh-my-posh print primary --config ~/.config/oh-my-posh/paradox.omp.json --shell zsh --plain
```

- **ไอคอนเป็นสี่เหลี่ยม**: terminal ยังไม่ได้เลือก Nerd Font
- **แก้ธีมแล้วไม่เปลี่ยน**: เปิด shell ใหม่ หรือใช้ `oh-my-posh enable reload`
- ไฟล์ธีมมี comment แบบ `//` จึงใช้กับ `jq` ไม่ได้ แต่ Oh My Posh อ่านได้
