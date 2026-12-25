# Orca บน Mac ที่ใช้ร่วมกัน

ต่อ Orca จากคอมพิวเตอร์ของตัวเองเข้ามาทำงานบน Mac เครื่องนี้ แล้วทำต่อบนมือถือได้ แต่ละคนใช้บัญชี Mac ของตัวเอง

| ต้องการ | ใช้ | ผู้ดูแลต้องทำอะไร | ทดสอบแล้ว |
|---|---|---|---|
| ใช้จากคอมพิวเตอร์ | [SSH target](#1-ใช้จากคอมพิวเตอร์) | แค่เปิดบัญชีให้ SSH ได้ | ใช้งานจริง |
| ทำงานเดิมต่อบนมือถือ | [Relay หรือ VPN](#2-ทำต่อบนมือถือ) | Relay ไม่ต้อง, VPN รัน `orca-mobile.sh` | แบบ VPN ผ่าน แต่ยังไม่ได้ลองมือถือจริง |
| server ที่ขึ้นเองหลัง reboot | [Orca Server](#3-orca-server-แยกต่างหาก) | ลงแอปและ plist | ยัง |

ส่วนใหญ่ใช้แค่ข้อ 1 ก็พอ และไม่ต้องลงแอป Orca บน Mac เครื่องนี้ แอปอยู่บนคอมพิวเตอร์ที่ใช้ต่อเข้ามา

## เทียบกับ Ubuntu

[`orca-server.sh`](https://github.com/kornkritpawit/linux-multi-user-setup/tree/main/orca) ใช้บน Mac ไม่ได้ เพราะเรียก `systemctl`, `loginctl`, `runuser`, `ss`, `ip` และโหลด `orca-server-linux-*`

| | Ubuntu | Mac |
|---|---|---|
| SSH target | ใช้ได้ | ใช้ได้ วิธีเดียวกัน |
| ตัว server | `orca-server-linux-*.tar.gz` | มากับแอป Orca |
| รันค้างไว้ | systemd user service + linger | LaunchDaemon ที่มี `UserName` |
| ข้อมูลของ Orca Server | `~/.config/orca` | `~/Library/Application Support/orca` |
| ข้อมูลของ SSH target | `~/.orca` | `~/.orca` |
| มือถือ | `orca-server pair --mobile` | `orca-mobile pair` |

## 1. ใช้จากคอมพิวเตอร์

ผู้ดูแล[เพิ่มผู้ใช้](../share-user/README.md)ให้ SSH เข้าได้ก่อน จากนั้นบนคอมพิวเตอร์ของตัวเอง

1. เปิด Orca → **Settings → SSH → Add Target**
2. ใส่ `alice@SERVER` ใช้บัญชีของตัวเอง ไม่อย่างนั้นงานจะไปอยู่ใน home ของคนอื่น
3. สร้าง worktree แล้วเลือกเครื่องนี้ที่ **Run on**

ครั้งแรก Orca จะลง server ของตัวเองใน `~/.orca-remote` ราว 190 MB ไม่ต้องลง Node.js หรือใช้ sudo

ตรวจผลในเทอร์มินัลที่เปิดผ่าน Orca ต้องเห็น `runtimeState: ready`

```bash
orca status
```

หลัง Mac reboot ให้ต่อ SSH target จากคอมพิวเตอร์อีกครั้ง

Remote หยุดเองเมื่อไม่มีใครต่อ และไม่มีเทอร์มินัล, แชต หรืองานค้างอยู่ 15 นาที ต่อเข้ามาใหม่ก็เปิดให้เอง งานไม่หาย

### ตรวจ Remote หลังเปลี่ยน shell หรือ PATH

Remote จำ shell และ `PATH` ตอนที่มันเริ่มไว้ เปลี่ยน shell แล้ว terminal ใหม่ใน Orca จึงยังเป็นตัวเดิมจนกว่าจะเริ่ม Remote ใหม่ ส่วน **Default shell** ใน Settings ใช้กับ terminal แบบ Local เท่านั้น

ตรวจ ทุกบรรทัดต้องตรงกับ shell หลักของบัญชี ถ้าไม่ขึ้นอะไรแปลว่า Remote ไม่ได้เปิดอยู่

```bash
for p in $(pgrep -a -u "$(id -u)" -f '\.orca-remote/.*(orcad|daemon-entry)\.js'); do
  ps eww -o command= -p "$p" | tr ' ' '\n' | grep '^SHELL='
done
dscl . -read "/Users/$(id -un)" UserShell
```

ถ้าไม่ตรง ให้เริ่มใหม่ **terminal และแชตทุกอันของบัญชีนี้ใน Orca จะหลุด** ดูงานที่ค้างด้วย `orca terminal list` และ `orca agent list` ก่อน คำสั่งนี้รอ 60 วินาทีแล้วค่อยปิด และทำงานแยกจาก Orca จึงสั่งจากในแชตได้

```bash
perl -MPOSIX -e 'fork && exit; setsid; sleep 60; exec "/usr/bin/pkill", "-u", $<, "-f", q{\.orca-remote/.*(orcad|daemon-entry)\.js}' </dev/null >/dev/null 2>&1
```

จากนั้นต่อ SSH target ใหม่ เปิด terminal แล้วรัน `echo $BASH_VERSION` ต้องขึ้นต้นด้วย 5 แชตเดิมเปิดต่อได้

### agent ที่ Orca เปิดค้าง ไม่ขึ้นอะไร

SSH เข้ามาจาก terminal ที่ไม่ใช่ Orca แล้วลองเรียกตรงๆ รอแค่ 10 วินาที

```bash
perl -e 'alarm 10; exec @ARGV' /opt/homebrew/bin/claude --version
```

| ผล | สาเหตุ | แก้ |
|---|---|---|
| เงียบแล้วขึ้น `Alarm clock` | macOS กักโปรแกรมที่เพิ่งลงไว้ รอให้กด **Open** ที่หน้าจอ | รัน `./setup/mac-setup.sh screen` หรือกด Open ที่หน้าจอ |
| ขึ้นเลขรุ่น แต่ใน Orca ยังค้างที่ prompt | `~/.bashrc` โหลด ble.sh ใน Orca ทำให้ Orca ไม่รู้ว่า shell พร้อม | รัน `./setup/mac-setup.sh user` ของบัญชีนั้นด้วยรุ่นล่าสุด |

ลองหลังแก้ ต้องเห็น `READY-42`

```text
orca terminal create --title test --command 'echo READY-$((40+2))' --focus
```

**แก้การกักทีละตัว** ตรวจลายเซ็นก่อนเสมอ ถ้าบรรทัดแรกไม่ผ่านให้หยุด แล้วเปิดที่หน้าจอแทน บรรทัดสุดท้ายยกเลิกหน้าต่างเก่าที่ค้าง ถ้าไม่ทำ โปรแกรมจะยังค้างแม้ปลดแล้ว

```bash
f=$(readlink -f /opt/homebrew/bin/claude)
codesign --verify --strict --check-notarization -R="notarized" "$f" &&
  sudo xattr -dr com.apple.quarantine "$f" &&
  sudo pkill -9 -x CoreServicesUIAgent
```

### เปิดแอปบน Mac เครื่องนี้ให้เห็นงานเดียวกับ Remote

งานที่เปิดแบบ **Local** ในแอปอยู่ที่ `~/Library/Application Support/orca` และหยุดเมื่อ log out จาก Mac ส่วนงานของ Remote อยู่ที่ `~/.orca` ไม่พบวิธี sync สองที่นี้ และอย่าคัดลอกหรือ symlink ให้ใช้โฟลเดอร์เดียวกัน

ให้แอปต่อ SSH เข้าเครื่องตัวเองแทน แอปจะเป็นแค่หน้าจอของ Remote ปิดแอปหรือ log out แล้วงานยังอยู่ใน Remote

> ตรวจจากซอร์สของ Orca 1.4.320 และดูว่า Remote ไม่ได้รันใน session ของหน้าจอ ยังไม่ได้ลองกับแอปและ log out จริง

1. ให้บัญชีนี้ SSH เข้าตัวเองได้ `from=` จำกัดให้ key นี้ใช้ได้จากในเครื่องเท่านั้น ถ้ายังไม่มี key ให้รัน `ssh-keygen -t ed25519` ก่อน

   ```bash
   echo "from=\"127.0.0.1,::1\" $(cat ~/.ssh/id_ed25519.pub)" >> ~/.ssh/authorized_keys
   ssh 127.0.0.1 'launchctl managername'     # ต้องขึ้น Background
   ```

2. ลงแอป ใช้รุ่นเดียวกับคอมพิวเตอร์อีกเครื่อง

   ```bash
   brew install --cask stablyai/orca/orca
   ```

3. ในแอป เปิด **Settings → SSH → Add Target** ใส่ชื่อบัญชีของตัวเองกับ `127.0.0.1` เช่น `alice@127.0.0.1`
4. เวลาสร้างงาน เลือกเครื่องนี้ที่ **Run on** ทุกครั้ง **อย่าเลือก Local**

## 2. ทำต่อบนมือถือ

เปิดงานจากคอมพิวเตอร์ตามข้อ 1 ก่อน แล้วเลือกแบบใดแบบหนึ่ง คำสั่ง `orca` ในข้อนี้ให้รันในเทอร์มินัลที่เปิดผ่าน Orca

### แบบ Relay

ไม่ต้องมี VPN หรือให้ผู้ดูแลช่วย แต่ต้องมีบัญชี Orca และข้อมูลวิ่งผ่านบริการของ Orca

> เขียนตาม[เอกสารของ Orca](https://github.com/stablyai/orca/blob/v1.4.320/docs/site/content/docs/remote-servers.mdx) ยังไม่ได้ทดสอบ

```bash
orca auth login
orca pair --mobile --relay
```

สแกน QR ใน Orca Mobile → **Pair**

### แบบ VPN

Orca ที่เปิดผ่าน SSH ฟังแค่ `127.0.0.1` [`orca-mobile.sh`](orca-mobile.sh) จึงเปิด [proxy](files/orca-mobile-proxy.py) ให้แต่ละบัญชีบน IP ของ [WireGuard](../wireguard/README.md)

```text
มือถือ → WireGuard → VPN_IP:7601 → proxy → 127.0.0.1:P → ~/.orca
```

- **7601** คือพอร์ตของมือถือ คงที่ แต่ละบัญชีได้ `7600 + UID − 500` เช่น UID 501 ได้ 7601 มือถือจำเลขนี้
- **P** คือพอร์ตที่ Orca เลือกเองทุกครั้งที่ Remote เริ่ม ใครเริ่มก่อนได้ 6800 คนต่อไปได้ 6801 ถ้า Remote ของหลายบัญชีเริ่มใหม่พร้อมกัน เช่นหลัง reboot หรือ Orca อัปเดต เลขอาจสลับกัน proxy จึงอ่านเลขล่าสุดทุกครั้งที่มีการต่อเข้ามา อย่าใส่ P ตายตัวในสคริปต์หรือในมือถือ

**ผู้ดูแล** รันจากโฟลเดอร์นี้ ดูก่อนได้ว่าจะทำอะไรด้วย `--dry-run`

```bash
./orca-mobile.sh --dry-run setup alice
sudo ./orca-mobile.sh setup alice              # ครั้งแรกจะลงคำสั่ง orca-mobile ให้ทั้งเครื่อง
sudo orca-mobile setup bob --ip 10.0.0.10      # ระบุ IP เองเมื่อมี VPN หลายตัว
sudo orca-mobile setup carol --port 7650       # ระบุพอร์ตเองเมื่อพอร์ตเริ่มต้นไม่ว่าง หรือ UID เกิน 599
sudo orca-mobile list
```

**ผู้ใช้** เปิดงานจากคอมพิวเตอร์ตามข้อ 1 ก่อน แล้วรันในบัญชีตัวเอง ไม่ต้องใช้ sudo

```bash
orca-mobile pair
```

ต่อ WireGuard บนมือถือ แล้วสแกน QR ใน Orca Mobile → **Pair**

| คำสั่งของผู้ใช้ | ทำอะไร |
|---|---|
| `orca-mobile status` | ดูว่า Remote และทางเข้าของมือถือเปิดอยู่ไหม |
| `orca-mobile devices` | ดูอุปกรณ์ที่จับคู่แล้ว รวมคอมพิวเตอร์ด้วย |
| `orca-mobile revoke DEVICE_ID` | ถอนสิทธิ์ |
| `orca-mobile restart` | เริ่ม proxy ใหม่ ใช้เวลาราว 10 วินาที |
| `orca-mobile logs` | ดู log |

อัปเดตหรือถอน

```bash
sudo ./orca-mobile.sh update                   # หลัง git pull เริ่ม proxy ใหม่ทุกบัญชี พอร์ตเดิม
sudo orca-mobile remove alice                  # งานและการจับคู่ยังอยู่
```

- proxy เปิดเองหลัง reboot แต่ Remote ไม่เปิดเอง ต้องต่อ SSH target จากคอมพิวเตอร์ก่อน มือถือจึงจะต่อได้
- เปิดเทอร์มินัลใน Remote ค้างไว้สักอัน ไม่อย่างนั้น Remote จะหยุดเองเมื่อว่างครบ 15 นาที และมือถือปลุกมันไม่ได้
- `setup` ซ้ำโดยไม่ใส่ `--port` จะใช้พอร์ตเดิม ถ้าเปลี่ยน IP หรือพอร์ต ต้องจับคู่มือถือใหม่
- เครื่องที่ลงไว้ก่อน 2026-12-25 ยังย้ายพอร์ตตาม Remote ให้รัน `update` หนึ่งครั้ง จะใช้พอร์ตที่เปิดอยู่ตอนนั้นเป็นพอร์ตคงที่ต่อไป ถ้ามือถือจับคู่ไว้ด้วยเลขอื่น ให้ `setup` ซ้ำโดยใส่ `--port` เป็นเลขนั้น

### เมื่อ Orca อัปเดต

Remote เริ่มใหม่เมื่อเปลี่ยนรุ่น ซึ่งน่าจะเกิดตอนที่คอมพิวเตอร์ใช้แอปรุ่นใหม่กว่าต่อเข้ามา ทุกเครื่องที่ใช้บัญชี Mac เดียวกันจึงหลุดชั่วคราวพร้อมกัน

- ต่อเฉพาะบัญชีของตัวเอง อย่าตั้ง SSH target ของบัญชีคนอื่นไว้ เพราะคอมพิวเตอร์เครื่องเดียวอาจทำให้ Remote ของหลายบัญชีเริ่มใหม่พร้อมกัน
- ถ้ามือถือไม่กลับมาเอง ให้ปิดแล้วเปิดแอปก่อน แล้วดู `orca-mobile status` พอร์ตของมือถือต้องเท่าเดิม จึงไม่ต้องจับคู่ใหม่
- ดูว่าเปลี่ยนรุ่นเมื่อไรด้วย `cat ~/.orca-remote/orcad-active.json` เวลาเป็น UTC

## 3. Orca Server แยกต่างหาก

ใช้เมื่ออยากให้ขึ้นเองหลัง reboot โดยไม่ต้องต่อ SSH ก่อน **งานในนี้แยกจากข้อ 1 มองไม่เห็นกัน**

> เขียนตามเอกสารและซอร์สของ Orca 1.4.320 ยังไม่ได้ทดสอบ ลองกับบัญชีทดสอบก่อน

**ผู้ดูแล** ลงแอปครั้งเดียว โหลดราว 330 MB ต้องใส่ชื่อเต็ม เพราะ `orca` เฉย ๆ ใน Homebrew เป็นโปรแกรมอื่น

```bash
brew install --cask stablyai/orca/orca
```

**ผู้ใช้** สร้างสคริปต์ เปลี่ยน IP และเลือกพอร์ตที่ไม่ซ้ำกับคนอื่น เว้น 7601–7699 ไว้ให้มือถือในข้อ 2

```bash
mkdir -p ~/services ~/Library/Logs
cat > ~/services/orca-serve.sh <<'SH'
export PATH="$HOME/.local/bin:/opt/homebrew/bin:$PATH"
export ORCA_SERVE_RUNTIME=orcad
exec /opt/homebrew/bin/orca serve --no-pairing --refuse-public \
  --port 7801 --bind 10.0.0.10 --pairing-address 10.0.0.10
SH
```

**ผู้ดูแล** ลง plist ตาม[คู่มือ service](../service/README.md#ติดตั้ง) โดยใช้ `APP=orca-serve`

**ผู้ใช้** จับคู่จาก SSH ปกติ ไม่ใช่เทอร์มินัลใน Orca เพราะที่นั่น `orca` คือตัวของข้อ 1

```bash
/opt/homebrew/bin/orca pair --mobile --address 10.0.0.10     # มือถือ
/opt/homebrew/bin/orca pair --address 10.0.0.10              # คอมพิวเตอร์ วาง link ที่ Add server
```

- ต้องมี `ORCA_SERVE_RUNTIME=orcad` ไม่อย่างนั้น Orca จะเปิดไม่ขึ้นเมื่อไม่มีใคร login ที่หน้าจอ
- `orca serve service install` สร้าง LaunchAgent ซึ่งใช้ได้เฉพาะคนที่ login ที่หน้าจอ คู่มือนี้จึงใช้ LaunchDaemon
- อย่าถอนแอปด้วย `brew uninstall --zap` เพราะลบ `~/.orca` ของข้อ 1 ในบัญชีที่รันไปด้วย

## ดูและถอนอุปกรณ์

```bash
orca pair devices
orca pair revoke DEVICE_ID
```

ข้อ 3 ใช้ `/opt/homebrew/bin/orca` จาก SSH ปกติ

## เจอปัญหา

| อาการ | วิธีแก้ |
|---|---|
| Orca แนะนำให้รัน `brew uninstall --cask claude-code && brew install --cask claude-code@latest` | Claude ของกลางเก่ากว่าที่โมเดลใหม่ต้องใช้ ผู้ใช้ทั่วไปรันเองไม่ได้และใช้รุ่นเดิมต่อได้ ให้ผู้ดูแล[สลับหรืออัปเดตให้](../setup/README.md#ผู้ใช้ทั่วไปขอลงโปรแกรม)ครั้งเดียว |
| มือถือเข้าไม่ได้หลัง Orca อัปเดตหรือ reboot | รัน `orca-mobile status` ถ้าบอกว่า Remote ยังไม่เปิด ให้ต่อ SSH target จากคอมพิวเตอร์ ถ้าบอกว่าเป็นรุ่นเก่า ให้ผู้ดูแลรัน `sudo ./orca-mobile.sh update` |
| `orca-mobile logs` ขึ้น `No SSH runtime for this connection` | proxy ปกติ แต่ Remote ยังไม่เปิด หรือหยุดเองเพราะว่างเกิน 15 นาที ให้ต่อ SSH target จากคอมพิวเตอร์ |
| `orca-mobile logs` ขึ้น `Waiting for` และ `can't assign requested address` | VPN ยังไม่เปิด หรือ IP เปลี่ยน proxy จะลองใหม่ทุก 10 วินาที ถ้า IP เปลี่ยนให้ `setup` ซ้ำ |
| `orca-mobile logs` ขึ้น `Waiting for` และ `address already in use` | มีโปรแกรมอื่นใช้พอร์ตนั้นบน VPN IP ดูด้วย `sudo lsof -nP -iTCP:7601 -sTCP:LISTEN` |
| มือถือไม่เห็นงาน | ดูว่าเลือกโฮสต์ถูก และ QR ออกจากบัญชีเดียวกับที่เปิดงาน |
| เทอร์มินัลใน Orca ต่อเครื่องอื่นในวง LAN ไม่ได้ (`no route to host`) | [macOS 15 ขึ้นไปบล็อก](https://github.com/stablyai/orca/blob/v1.4.320/docs/site/content/docs/ssh.mdx#macos-hosts-local-network-access)หลัง SSH session แรกจบ ปิดเทอร์มินัลทั้งหมด แล้วกด **Restart Orca’s server…** ใน Settings → SSH |

## ข้อควรรู้

- อุปกรณ์ที่จับคู่แล้วใช้ terminal และไฟล์ของบัญชีนั้นได้ทั้งหมด อย่าจับคู่กับบัญชี admin ถ้าไม่จำเป็น และถอนทันทีเมื่อเครื่องหาย
- QR และ link ใช้แทนรหัสผ่านได้ อย่าส่งต่อหรือวางใน log
- แบบ VPN และข้อ 3 เปิดพอร์ตให้ทุกเครื่องในวง VPN ที่เข้าถึง Mac ได้ จำกัดได้ที่ WireGuard server พอร์ตของมือถือไม่เปลี่ยน จึงเขียนกฎ firewall ตามพอร์ตได้ อย่า bind ที่ `0.0.0.0`
