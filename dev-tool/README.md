# เครื่องมือสำหรับนักพัฒนาบน Mac

ผู้ดูแลคนเดียวลงเครื่องมือด้วย [Homebrew](https://brew.sh) ทุกบัญชีใช้ร่วมกันได้แต่แก้ไม่ได้ ส่วนของที่แต่ละคนควรมีเวอร์ชันของตัวเองจะอยู่ใน home

| | ผู้ดูแลลงผ่าน brew (ใช้ร่วมกัน) | แต่ละคนลงเองใน home |
|---|---|---|
| JavaScript | `node`, `pnpm`, `bun`, `fallow` | `npm install -g` → `~/.local` |
| Python | `uv` | Python → `~/.local/share/uv` |
| Rust | `rustup` | toolchain → `~/.rustup` |
| .NET, Go | `dotnet`, `go` | tools → `~/.dotnet/tools`, `~/go` |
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
eval "$(/opt/homebrew/bin/brew shellenv zsh)"
brew bundle --file Brewfile
```

อัปเดตให้ทุกคนพร้อมกันด้วย `brew update && brew upgrade`

## 2. ตั้ง shell (ผู้ใช้แต่ละคน)

รันจากโฟลเดอร์นี้ [`zprofile`](zprofile) ตั้ง `PATH` และทำให้ `npm install -g` ลงใน home

```bash
grep -q 'mac-multiuser-setup' ~/.zprofile 2>/dev/null || cat zprofile >> ~/.zprofile
source ~/.zprofile
```

## 3. ส่วนที่ลงใน home (ผู้ใช้แต่ละคน)

เลือกเฉพาะที่ใช้ ไม่ต้องใช้ sudo

Python

```bash
uv python install
```

Rust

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

- `dotnet` เป็นรุ่นล่าสุดของ Homebrew ตอนนี้คือ .NET 11 ถ้าเปิดโปรแกรมที่ build แล้วขึ้น `You must install .NET` แปลว่า `~/.zprofile` เป็นชุดเก่า ให้เปลี่ยนบล็อก `mac-multiuser-setup` เป็นชุดใน [`zprofile`](zprofile)
- ผู้ใช้ทั่วไปรัน `brew install` ไม่ได้ ให้ขอผู้ดูแลเพิ่มใน `Brewfile`
- เคยลงแบบแยกทีละตัวไว้ใน `~/.local/bin` ตัวนั้นจะถูกใช้ก่อนของ brew ดูด้วย `which -a gh` แล้วลบตัวเก่าออก
- `ssh HOST คำสั่ง`, launchd และ cron ไม่อ่าน `~/.zprofile` ให้ใช้ path เต็ม เช่น `/opt/homebrew/bin/node`
- หลังลง Xcode `git` และ `python3` ของระบบจะใช้ไม่ได้ทุกบัญชี จนกว่าผู้ดูแลจะรัน `sudo xcodebuild -license accept`
- อย่าลงเครื่องมือหรือ login ไว้ในโฟลเดอร์ร่วม เพราะสมาชิกคนอื่นแก้ไฟล์ที่เรารันได้
