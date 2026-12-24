# VS Code: คำสั่ง `code` และ extension

ผู้ดูแลลงตัวแอปครั้งเดียว ส่วน extension อยู่ใน `~/.vscode/extensions` ของแต่ละบัญชี ไม่ต้องใช้ sudo

## 1. ลง VS Code (ผู้ดูแล)

ข้ามได้ถ้ามี `/Applications/Visual Studio Code.app` อยู่แล้ว

```text
brew install --cask visual-studio-code
```

## 2. ใส่ `code` ใน PATH (ผู้ใช้แต่ละคน)

ถ้ามี `code` อยู่แล้ว คำสั่งนี้จะไม่แก้อะไร

```bash
command -v code || echo 'export PATH="$PATH:/Applications/Visual Studio Code.app/Contents/Resources/app/bin"' >> ~/.bashrc
source ~/.bashrc
```

## 3. ลง extension (ผู้ใช้แต่ละคน)

แก้ [`extensions.txt`](extensions.txt) ให้เหลือเฉพาะตัวที่ใช้ แล้วรันจากโฟลเดอร์นี้ รันซ้ำได้ ตัวที่มีแล้วจะถูกข้าม

```bash
grep -Eo '^[^# ]+' extensions.txt | xargs -n1 code --install-extension
```

บางตัวลงตัวอื่นที่ต้องใช้มาด้วย จำนวนที่ได้จึงมากกว่าในรายการ

## 4. ตรวจผล

บรรทัดที่สองแสดงตัวที่ยังไม่ได้ลง ถ้าครบจะไม่ขึ้นอะไร

```bash
code --version
grep -Eo '^[^# ]+' extensions.txt | grep -vixFf <(code --list-extensions) || true
```

## ข้อควรรู้

- extension รันด้วยสิทธิ์ของบัญชีเรา ลงเฉพาะตัวที่เชื่อถือ
- ต่อเข้ามาด้วย Remote - SSH จะใช้ extension คนละชุด อยู่ใน `~/.vscode-server` ให้ลงจากหน้า Extensions ของหน้าต่างที่ต่ออยู่
- ฟอนต์ใน terminal ของ VS Code ตั้งด้วย [`mac-font.sh terminal`](../font/README.md)
- ไอคอนไฟล์ไม่เปลี่ยนเอง เลือกที่ Command Palette → `Preferences: File Icon Theme`
- ถอนด้วย `code --uninstall-extension ID`
