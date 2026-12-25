# Terminal setup: bash + Oh My Posh + ble.sh

ใช้ bash ให้เหมือน Ubuntu, AlmaLinux และ Rocky ตั้ง prompt และตัวเดาคำสั่งให้เหมือนกันทุกบัญชี ผู้ดูแลลงโปรแกรมและฟอนต์ครั้งเดียว ส่วนธีม, `~/.bashrc` และฟอนต์ในแอปตั้งแยกในแต่ละบัญชี

| ส่วน | หน้าที่ | เวอร์ชันที่ทดสอบ |
|---|---|---|
| bash จาก Homebrew | shell หลัก | 5.3.20 |
| [Oh My Posh](https://ohmyposh.dev) | วาด prompt | 33.4.4 |
| [ble.sh](https://github.com/akinomyoga/ble.sh) | เดาคำสั่งจาก history | 0.4.0-devel4 (`15294275`) |
| bash-completion | กด Tab เติมคำสั่ง | 2.19.0 |
| `paradox.omp.json` | ธีมเดียวกับ [ชุด Linux](https://github.com/kornkritpawit/linux-multi-user-setup/tree/main/terminal-setup) | อยู่ในโฟลเดอร์นี้ |

**ทำไมไม่ใช้ของที่มากับเครื่อง** macOS ตั้ง zsh เป็นค่าเริ่มต้นตั้งแต่รุ่น 10.15 ส่วน `/bin/bash` ค้างอยู่ที่รุ่น 3.2 จากปี 2007 ซึ่งเก่าเกินกว่าจะใช้ชุดนี้ได้ จึงใช้ bash จาก Homebrew

## 1. ติดตั้ง (ผู้ดูแล)

ต้องมี [Homebrew](https://brew.sh) ก่อน ใช้บัญชี admin ที่เป็นเจ้าของ Homebrew ลงและอัปเดตบัญชีเดียว ไม่ต้องใส่ `sudo`

```bash
brew install bash bash-completion@2 oh-my-posh vivid coreutils gnu-sed make gawk
```

อนุญาตให้ใช้เป็น shell หลักได้ ทำครั้งเดียวต่อเครื่อง

```text
grep -qxF /opt/homebrew/bin/bash /etc/shells || echo /opt/homebrew/bin/bash | sudo tee -a /etc/shells
```

## 2. ตั้งค่า (ผู้ใช้แต่ละคน)

ผู้ดูแลทำข้อ 2 และ 3 แทนได้ด้วย [`mac-setup.sh user alice`](../setup/README.md#3-เพิ่มผู้ใช้ใหม่) ถ้าทำเอง ให้[ตั้ง shell](../dev-tool/README.md#2-ตั้ง-shell-ผู้ใช้แต่ละคน)ก่อน

บัญชีที่ยังไม่มี repo นี้ ให้ clone ก่อน

```text
git clone https://github.com/kornkritpawit/mac-multiuser-setup.git ~/mac-multiuser-setup
cd ~/mac-multiuser-setup/terminal-setup
```

แล้วรันจากโฟลเดอร์นี้ คัดลอกธีม, ลง ble.sh และต่อท้าย [`bashrc`](bashrc) ใน `~/.bashrc`

```bash
mkdir -p ~/.config/oh-my-posh
cp paradox.omp.json ~/.config/oh-my-posh/
git clone -q --recursive --depth 1 --shallow-submodules https://github.com/akinomyoga/ble.sh.git ~/ble.sh
gmake -C ~/ble.sh install PREFIX="$HOME/.local"
grep -q 'oh-my-posh init' ~/.bashrc 2>/dev/null || cat bashrc >> ~/.bashrc
```

เปลี่ยน shell หลักของตัวเอง คำสั่งนี้ถามรหัสผ่านของบัญชี แล้วเปิดหน้าต่าง terminal ใหม่

```text
chsh -s /opt/homebrew/bin/bash
```

กด `→` เพื่อรับข้อความที่เดาให้

## 3. ฟอนต์

ไอคอนใน prompt ต้องใช้ Nerd Font ชุดนี้ใช้ `CaskaydiaMono Nerd Font` ตัวเดียวกับ[เครื่อง Windows](https://github.com/kornkritpawit/window-dev-tool-installer)

ทำบนเครื่องที่เปิดหน้าต่าง terminal ถ้าเข้ามาทาง SSH ให้ทำที่เครื่องต้นทาง ผู้ดูแลลงฟอนต์ครั้งเดียว แล้วแต่ละคนตั้งแอปของตัวเอง

```text
../font/mac-font.sh install
../font/mac-font.sh terminal
```

iTerm2, Orca และวิธีแก้ปัญหา ดู[คู่มือฟอนต์](../font/README.md)

## 4. ตรวจผล

```bash
echo "$BASH_VERSION"      # ต้องขึ้นต้นด้วย 5
echo "$BLE_VERSION"       # ต้องไม่ว่าง
oh-my-posh version
oh-my-posh print primary --config ~/.config/oh-my-posh/paradox.omp.json --shell bash --plain
```

## คำสั่งลัด

| พิมพ์ | ได้ |
|---|---|
| `ll`, `la`, `l` | `ls -alF`, `ls -A`, `ls -CF` แบบ Ubuntu |
| `gs`, `ga`, `gc`, `gp`, `gl` | `git status`, `add`, `commit`, `push`, `log --oneline` |
| `ls`, `sed` | รุ่น GNU แบบ Linux |

`ls` และ `sed` เปลี่ยนเฉพาะตอนพิมพ์เอง **ในสคริปต์ยังเป็นของ Mac** ซึ่งตัวเลือกต่างกัน เช่น `sed -i` ถ้าสคริปต์ต้องใช้แบบ Linux ให้เรียก `gsed` ตรงๆ

## ข้อควรรู้

- **ขึ้น `$LANG is empty` หรือ `setlocale: cannot change locale` ตอน SSH เข้ามา**: `~/.bashrc` เป็นชุดเก่า ให้รัน `mac-setup.sh user` ของบัญชีนั้นด้วยรุ่นล่าสุด แล้ว SSH เข้ามาใหม่
- **ไอคอนเป็นสี่เหลี่ยม**: terminal ยังไม่ได้เลือก Nerd Font ดูข้อ 3
- **แก้ธีมแล้วไม่เปลี่ยน**: เปิด shell ใหม่ หรือใช้ `oh-my-posh enable reload`
- **ใน Orca ไม่มีตัวเดาคำสั่ง**: ตั้งใจปิด ble.sh ไว้ เพราะทำให้ Orca ไม่รู้ว่า shell พร้อม แล้ว Claude, Antigravity และ agent อื่นที่ Orca เปิดจะค้าง
- **พิมพ์แล้วหน่วง**: ลบ `~/.local/share/blesh` แล้วเปิด shell ใหม่ จะเหลือ bash ปกติ
- **กลับไปใช้ zsh**: `chsh -s /bin/zsh` ใช้ได้เสมอ และใช้กู้ได้ถ้า bash ของ Homebrew เสีย ผู้ดูแลทำแทนได้ด้วย `sudo dscl . -create /Users/alice UserShell /bin/zsh`
- อย่าถอน `bash` ออกจาก Homebrew ถ้ายังมีบัญชีใช้อยู่ บัญชีนั้นจะ login ไม่ได้
- ไฟล์ธีมมี comment แบบ `//` จึงใช้กับ `jq` ไม่ได้ แต่ Oh My Posh อ่านได้
