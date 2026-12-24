# เครื่องมือสำหรับนักพัฒนาบน Mac

ผู้ดูแลคนเดียวลงเครื่องมือด้วย [Homebrew](https://brew.sh) ทุกบัญชีใช้ร่วมกันได้แต่แก้ไม่ได้ ส่วนของที่แต่ละคนควรมีเวอร์ชันของตัวเองจะอยู่ใน home

| | ผู้ดูแลลงผ่าน brew (ใช้ร่วมกัน) | แต่ละคนลงเองใน home |
|---|---|---|
| JavaScript | `node`, `pnpm`, `bun`, `fallow` | `npm install -g` → `~/.local` |
| Python | `uv` | Python → `~/.local/share/uv` |
| Rust | `rustup` | toolchain → `~/.rustup` |
| .NET, Go | .NET 11 และ 10, `go` | tools → `~/.dotnet/tools`, `~/go` |
| Android | JDK 21, `android` | SDK → `~/Library/Android/sdk` |
| Git hosting | `gh`, `glab` | login |

> **ใครเขียน `/opt/homebrew` ได้ จะแทรกโปรแกรมให้ผู้ดูแลรันได้ จึงเท่ากับ root**
> อย่าเปลี่ยนเจ้าของ อย่า `chmod` ให้คนอื่นเขียน และอย่าเพิ่มใครเข้ากลุ่ม `admin` เพียงเพื่อให้ลง brew ได้

## 1. ลง Homebrew และเครื่องมือ (ผู้ดูแล)

ใช้บัญชี admin **บัญชีเดียว** ลงและอัปเดตตลอดไป รันจากโฟลเดอร์นี้โดยไม่ใส่ `sudo` ตัวติดตั้งจะถามรหัสผ่านเอง และลง Command Line Tools ให้ถ้ายังไม่มี

```text
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

แก้ [`Brewfile`](Brewfile) ให้เหลือเฉพาะตัวที่ใช้ แล้วลงทั้งหมดในครั้งเดียว

```bash
eval "$(/opt/homebrew/bin/brew shellenv bash)"
brew bundle --file Brewfile
```

อัปเดตให้ทุกคนพร้อมกันด้วย `brew update && brew upgrade`

## 2. ตั้ง shell (ผู้ใช้แต่ละคน)

ใช้ bash เหมือน Linux รันจากโฟลเดอร์นี้ [`bashrc`](bashrc) ตั้ง `PATH`, ให้ `npm install -g` ลงใน home และเพิ่มจำนวนไฟล์ที่เปิดพร้อมกันได้ ส่วน [`bash_profile`](bash_profile) ทำให้ terminal และ SSH อ่าน `~/.bashrc`

```bash
grep -q 'mac-multiuser-setup' ~/.bashrc 2>/dev/null || cat bashrc >> ~/.bashrc
grep -q 'bashrc' ~/.bash_profile 2>/dev/null || cat bash_profile >> ~/.bash_profile
source ~/.bashrc
```

## 3. ส่วนที่ลงใน home (ผู้ใช้แต่ละคน)

เลือกเฉพาะที่ใช้ ไม่ต้องใช้ sudo

Python

```bash
uv python install
```

Rust บัญชีที่ผู้ดูแลตั้งด้วย [`mac-setup.sh user`](../setup/README.md#3-เพิ่มผู้ใช้ใหม่) มีให้แล้ว ข้ามได้

```bash
rustup set profile minimal
rustup default stable
rustup component add clippy rustfmt
```

Android เลือก platform ให้ตรงกับ `compileSdk` ของโปรเจกต์ การติดตั้งถือว่ายอมรับ [ข้อตกลงของ Android SDK](https://developer.android.com/studio/terms)

```bash
android --no-metrics sdk install platform-tools platforms/android-37.0 build-tools/36.0.0
```

login ด้วยบัญชีของตัวเอง

```text
gh auth login
glab auth login
```

## 4. ตรวจผล

เปิด shell ใหม่ แล้วรัน ตัวที่ไม่ได้ลงจะขึ้น `-`

```text
for c in gh glab node npm pnpm bun fallow uv rustc cargo go dotnet java android adb; do
  case $c in go) v=version ;; *) v=--version ;; esac
  printf '%-8s %s\n' "$c" "$(command -v "$c" >/dev/null && "$c" $v 2>/dev/null | head -1 || echo -)"
done
```

## ข้อควรรู้

- **.NET มีสองรุ่นคู่กัน** คือรุ่นล่าสุด (ตอนนี้ 11) และ 10 อยู่ที่ `/usr/local/share/dotnet` พิมพ์ `dotnet` จะได้รุ่นล่าสุด ส่วนโปรเจกต์ที่ล็อก 10 ใน `global.json` จะได้ 10 เอง ตัวติดตั้งต้องใช้ sudo
- **ใช้ cask `dotnet-sdk` ไม่ใช้ `brew install dotnet`** เพราะตัวหลังแยกแต่ละรุ่นไว้คนละโฟลเดอร์ จึงใช้สองรุ่นพร้อมกันไม่ได้ ถ้าลงตัวนั้นไว้แล้ว ให้รัน `brew unlink dotnet` ก่อน
- **ขึ้น `You must install .NET`** ให้ดู `echo $DOTNET_ROOT` ปกติต้องว่าง ถ้ามีค่า ให้ลบบรรทัด `DOTNET_ROOT` ออกจาก `~/.bash_profile` หรือ `~/.bashrc` แล้วเปิด shell ใหม่
- **ก่อนอัปเดต `dotnet-sdk` ข้ามรุ่นใหญ่** เช่น 11 เป็น 12 รุ่นเดิมจะถูกถอน ถ้ายังมีโปรเจกต์ใช้อยู่ ให้เพิ่ม `cask "dotnet-sdk@11"` ใน `Brewfile`
- ผู้ใช้ทั่วไปรัน `brew install` ไม่ได้ ให้ขอผู้ดูแลเพิ่มใน `Brewfile`
- เคยลงแบบแยกทีละตัวไว้ใน `~/.local/bin` ตัวนั้นจะถูกใช้ก่อนของ brew ดูด้วย `which -a gh` แล้วลบตัวเก่าออก
- `ssh HOST คำสั่ง` อ่าน `~/.bashrc` จึงเจอเครื่องมือครบ ถ้า shell หลักเป็น bash จาก Homebrew ส่วน launchd และ cron ไม่อ่าน ให้ใช้ path เต็ม เช่น `/opt/homebrew/bin/node`
- อย่าให้ `~/.bashrc` พิมพ์ข้อความนอกส่วน interactive เพราะจะทำให้ `scp` และ `git` ผ่าน SSH พัง
- หลังลง Xcode `git` และ `python3` ของระบบจะใช้ไม่ได้ทุกบัญชี จนกว่าผู้ดูแลจะรัน `sudo xcodebuild -license accept`
- อย่าลงเครื่องมือหรือ login ไว้ในโฟลเดอร์ร่วม เพราะสมาชิกคนอื่นแก้ไฟล์ที่เรารันได้
