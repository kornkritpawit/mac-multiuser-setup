# เครื่องมือสำหรับนักพัฒนาบน Mac

ข้อ 1 ผู้ดูแลทำครั้งเดียวต่อเครื่อง ที่เหลือผู้ใช้แต่ละคนรันในบัญชีของตัวเอง **ไม่ต้องใช้ sudo และไม่ต้องมี Homebrew** ทุกอย่างลงใน home จึงไม่ชนกับเวอร์ชันของคนอื่น เลือกเฉพาะตัวที่ใช้ได้ แต่ต้องทำข้อ 2 ก่อนเสมอ

| เครื่องมือ | ลงที่ | ใช้พื้นที่ราว |
|---|---|---|
| Claude Code, Antigravity CLI | `~/.local/bin` | |
| nvm + Node.js | `~/.nvm` | 370 MB |
| uv + Python | `~/.local/bin`, `~/.local/share/uv` | 100 MB |
| .NET SDK | `~/.dotnet` | 650 MB |
| Rust | `~/.cargo`, `~/.rustup` | 480 MB |
| gh, glab | `~/.local/bin` | |
| JDK + Android SDK | `~/.local/jdk`, `~/Library/Android/sdk` | |
| Go | `~/.local/go` | 270 MB |
| Bun | `~/.bun` | 130 MB |

## 1. Command Line Tools (ผู้ดูแล)

มี `git`, `make`, `clang` และ `python3` ของระบบ คำสั่งนี้เปิดหน้าต่างให้กดติดตั้ง จึงต้องทำที่หน้าจอเครื่อง

```text
xcode-select --install
```

## 2. เตรียม shell

บัญชีใหม่ยังไม่มี `~/.zshrc` และตัวติดตั้งบางตัว เช่น nvm จะไม่สร้างให้

```bash
mkdir -p ~/.local/bin && touch ~/.zshrc
grep -q '^export PATH="$HOME/.local/bin:$PATH"' ~/.zshrc ||
  echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc
export PATH="$HOME/.local/bin:$PATH"
```

## 3. AI coding CLI

```text
curl -fsSL https://claude.ai/install.sh | bash
curl -fsSL https://antigravity.google/cli/install.sh | bash
```

เปิด shell ใหม่ แล้วรัน `claude` หรือ `agy` เพื่อ login ด้วยบัญชีของตัวเอง

## 4. Node.js

```bash
curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.42.0/install.sh | bash
export NVM_DIR="$HOME/.nvm"
. "$NVM_DIR/nvm.sh"
nvm install --lts
npm install -g pnpm fallow
```

- `npm install -g` ลงแยกตามเวอร์ชันของ Node เมื่อเปลี่ยนเวอร์ชันให้ใช้ `nvm install --lts --reinstall-packages-from=current`
- ห้ามใช้ `sudo npm install -g`

## 5. uv และ Python

```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
uv python install
```

ใช้ Python ผ่าน uv ในแต่ละโปรเจกต์ ไม่ต้องแตะ `/usr/bin/python3` ของระบบ

```text
uv init my-app && cd my-app
uv add requests
uv run main.py
```

## 6. .NET SDK

```bash
curl -fsSL https://dot.net/v1/dotnet-install.sh | bash -s -- --channel LTS
grep -q 'DOTNET_ROOT=' ~/.zshrc || cat >> ~/.zshrc <<'RC'

# .NET
export DOTNET_ROOT="$HOME/.dotnet"
export PATH="$DOTNET_ROOT:$DOTNET_ROOT/tools:$PATH"
RC
```

## 7. Rust

```bash
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --profile minimal
~/.cargo/bin/rustup component add clippy rustfmt
```

rustup เพิ่ม `PATH` ไว้ใน `~/.zshenv`

## 8. GitHub CLI และ GitLab CLI

gh บน Mac แจกเป็น `.zip` ไม่ใช่ `.tar.gz` แบบ Linux

```bash
ARCH=$(uname -m | sed 's/x86_64/amd64/')
latest() { curl -fsSL -o /dev/null -w '%{url_effective}' "$1" | sed 's|.*/v||'; }

V=$(latest https://github.com/cli/cli/releases/latest)
T=$(mktemp -d)
curl -fsSL "https://github.com/cli/cli/releases/download/v$V/gh_${V}_macOS_$ARCH.zip" -o "$T/gh.zip"
unzip -q "$T/gh.zip" -d "$T"
install -m 755 "$T/gh_${V}_macOS_$ARCH/bin/gh" ~/.local/bin/gh
rm -rf "$T"

V=$(latest https://gitlab.com/gitlab-org/cli/-/releases/permalink/latest)
curl -fsSL "https://gitlab.com/gitlab-org/cli/-/releases/v$V/downloads/glab_${V}_darwin_$ARCH.tar.gz" |
  tar -xz -C ~/.local bin/glab
```

แต่ละคน login เองด้วย `gh auth login` และ `glab auth login`

## 9. Android

ลง JDK 21 (Temurin) และ Android CLI ใน home

```bash
JARCH=$(uname -m | sed 's/arm64/aarch64/;s/x86_64/x64/')
mkdir -p ~/.local/jdk
curl -fsSL "https://api.adoptium.net/v3/binary/latest/21/ga/mac/$JARCH/jdk/hotspot/normal/eclipse" |
  tar -xz -C ~/.local/jdk --strip-components=1
curl -fsSL "https://dl.google.com/android/cli/latest/darwin_$(uname -m)/install.sh" | bash
grep -q 'ANDROID_HOME=' ~/.zshrc || cat >> ~/.zshrc <<'RC'

# Android
export JAVA_HOME="$HOME/.local/jdk/Contents/Home"
export ANDROID_HOME="$HOME/Library/Android/sdk"
export PATH="$JAVA_HOME/bin:$PATH:$ANDROID_HOME/platform-tools"
RC
export JAVA_HOME="$HOME/.local/jdk/Contents/Home"
android --no-metrics sdk install platform-tools platforms/android-37.0 build-tools/36.0.0
```

- SDK บน Mac อยู่ที่ `~/Library/Android/sdk` ไม่ใช่ `~/Android/Sdk` แบบ Linux
- เลือก platform ให้ตรงกับ `compileSdk` ของโปรเจกต์
- การติดตั้ง SDK ถือว่ายอมรับ [ข้อตกลงของ Android SDK](https://developer.android.com/studio/terms)

สร้างและ build โปรเจกต์ทดลองใน shell ใหม่

```text
android create empty-activity --name=Demo --output=demo
cd demo && ./gradlew assembleDebug
```

## 10. Go และ Bun

```bash
GO=$(curl -fsSL 'https://go.dev/VERSION?m=text' | head -1)
ARCH=$(uname -m | sed 's/x86_64/amd64/')
rm -rf ~/.local/go
curl -fsSL "https://go.dev/dl/$GO.darwin-$ARCH.tar.gz" | tar -xz -C ~/.local
grep -q '.local/go/bin' ~/.zshrc ||
  echo 'export PATH="$HOME/.local/go/bin:$HOME/go/bin:$PATH"' >> ~/.zshrc

curl -fsSL https://bun.com/install | bash
```

## ตรวจผล

เปิด shell ใหม่ แล้วรัน ตัวที่ไม่ได้ลงจะขึ้น `-`

```text
for c in claude agy node npm pnpm fallow uv dotnet rustc cargo gh glab java android adb go bun; do
  case $c in go) v=version ;; *) v=--version ;; esac
  printf '%-8s %s\n' "$c" "$(command -v "$c" >/dev/null && "$c" $v 2>/dev/null | head -1 || echo -)"
done
```

## ข้อควรรู้

- `ssh HOST คำสั่ง`, launchd และ cron ไม่อ่าน `~/.zshrc` ให้ใช้ path เต็ม หรือใส่ `PATH` ใน `~/.zshenv`
- คำสั่ง `curl ... | bash` รันโค้ดจากเว็บนั้นทันทีด้วยสิทธิ์ของเรา ใช้เฉพาะ URL ทางการ และห้ามใส่ `sudo` ข้างหน้า `bash`
- อย่าลงเครื่องมือหรือ login ไว้ในโฟลเดอร์ร่วม เพราะสมาชิกคนอื่นแก้ไฟล์ที่เรารันได้
- Homebrew ใช้ร่วมกันหลายคนไม่สะดวก เพราะไฟล์ใน `/opt/homebrew` เป็นของคนที่ติดตั้ง คู่มือนี้จึงไม่ใช้
