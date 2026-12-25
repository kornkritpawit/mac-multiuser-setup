# Docker บน Mac ที่ใช้ร่วมกัน

> **ยังไม่ลงจนกว่าเจ้าของเครื่องจะสั่ง** `mac-setup.sh` ไม่ลงให้ และ AI ห้ามลงเอง ไฟล์นี้มีไว้ใช้ตอนที่ตัดสินใจแล้ว

Docker ต้องใช้ Linux บน Mac จึงต้องมี VM เสมอ และ VM จอง CPU กับ RAM ของเครื่องที่ทุกคนใช้ร่วมกัน

## เลือกรูปแบบ

| รูปแบบ | VM ใน Mac | ใครคุม container ได้ | เหมาะกับ |
|---|---|---|---|
| [**สั่งไปที่เครื่อง Linux**](#1-สั่งไปที่เครื่อง-linux) (แนะนำ) | ไม่มี | ตามที่ตั้งไว้บน Linux | มีเครื่อง Linux อยู่แล้ว |
| [Colima รายคน](#2-colima-รายคน) | คนละตัว | เจ้าของคนเดียว | งานแยกกัน หรือมีความลับใน container |
| [Colima กลาง](#3-colima-กลาง) | ตัวเดียว | ทุกคนในกลุ่ม `dockershare` | ทีมที่ `compose up/down` stack เดียวกันใน `workspace` |
| [Docker Desktop](#4-docker-desktop) | คนละตัว | คนที่ล็อกอินหน้าจอ | คนที่ต้องการหน้าต่างโปรแกรม |

ทดสอบแล้วแค่ไหน: ข้อ 2 ลองบน Mac mini จริงแล้วทั้ง `run`, `build`, `compose`, mount และเปิดพอร์ต ส่วนข้อ 1, 3 และ 4 เขียนจากเอกสาร ยังไม่ได้ลองบนเครื่องจริง

## 1. สั่งไปที่เครื่อง Linux

ตั้งฝั่ง Linux ตาม[คู่มือใช้ Docker ร่วมกัน](https://github.com/kornkritpawit/linux-multi-user-setup/blob/main/share-non-root-user/docker/docker-share-workspace.md) และให้ SSH ด้วย key ได้ก่อน

### SSH ไป pull แล้ว build ที่นั่น (ทางหลัก)

ไม่ต้องลงอะไรบน Mac เขียนโค้ดบน Mac แล้ว push จากนั้นให้ Linux ดึงไป build

```bash
git push
ssh alice@SERVER 'cd ~/myapp && git pull --ff-only && docker compose up -d --build'
```

- **build เฉพาะที่ push แล้ว** ไฟล์ที่ยังไม่ commit จะไม่ไปด้วย
- ครั้งแรกให้ SSH เข้าไป `git clone` บน Linux ก่อน ถ้า repo เป็น private ให้ใช้ [deploy key](https://docs.github.com/en/authentication/connecting-to-github-with-ssh/managing-deploy-keys) แบบอ่านอย่างเดียว อย่าคัดลอก private key จาก Mac ไป
- `.env` ไม่อยู่ใน git ให้สร้างบน Linux เอง
- ถ้า `git pull` ไม่ผ่าน คำสั่งจะหยุด ไม่ build ของเก่า

### พิมพ์ `docker` บน Mac (ถ้าอยาก build โดยยังไม่ push)

ผู้ดูแลลงเฉพาะตัวคำสั่ง ไม่มี VM

```bash
brew install docker docker-buildx docker-compose
```

ผู้ใช้แต่ละคน[ตั้งให้เจอ plugin](#ให้-docker-เจอ-buildx-และ-compose) แล้วตั้ง context ครั้งเดียว

```bash
docker context create linux --docker "host=ssh://alice@SERVER"
docker context use linux
docker build -t myapp .          # ส่งไฟล์ในโฟลเดอร์นี้ไป build ที่ Linux
```

- image อยู่บน Linux และ `-v` หมายถึงโฟลเดอร์ใน Linux ไม่ใช่ใน Mac
- เปิดเว็บใน container จาก Mac ด้วย `ssh -L 8080:127.0.0.1:8080 alice@SERVER`
- ใส่ `.git`, `node_modules` และ `.env` ใน `.dockerignore`

## 2. Colima รายคน

[Colima](https://github.com/abiosoft/colima) รันได้โดยไม่ต้องล็อกอินหน้าจอ ผู้ดูแลลงครั้งเดียว

```bash
brew install colima docker docker-buildx docker-compose
```

ผู้ใช้แต่ละคน[ตั้งให้เจอ plugin](#ให้-docker-เจอ-buildx-และ-compose) แล้วเปิด VM ของตัวเอง

```bash
colima start --cpu 2 --memory 2 --disk 20 --vm-type vz --ssh-config=false     # ครั้งต่อไปพิมพ์แค่ colima start
docker run --rm busybox echo ok
colima stop                      # คืน RAM เมื่อเลิกใช้
```

- ตกลงขนาดกันก่อน เพราะ VM ของแต่ละคนกินทรัพยากรแยกกัน
- container เห็นเฉพาะ home ของเรา ถ้าจะใช้โฟลเดอร์ร่วมด้วย เพิ่ม `--mount "$HOME:w" --mount /Users/Shared/workspace:w`
- **อย่าแชร์ socket ของตัวเอง** ใครใช้ได้จะอ่านและแก้ไฟล์ใน home ของเราได้ ถ้าเจ้าของเป็น admin เท่ากับให้ root
- ลบทั้งหมดด้วย `colima delete --data`

## 3. Colima กลาง

เหมือน [Rootless กลาง](https://github.com/kornkritpawit/linux-multi-user-setup/blob/main/share-non-root-user/docker/docker-share-workspace.md) ของฉบับ Linux ใช้บัญชีธรรมดา `dockerdev` รัน VM ตัวเดียว VM เห็นแค่ `/Users/Shared/workspace` จึงอ่าน home ของใครไม่ได้

```text
alice, bob (กลุ่ม dockershare)
   → /usr/local/var/dockershare/docker.sock → Colima ของ dockerdev → /Users/Shared/workspace
```

| Linux | Mac |
|---|---|
| rootless `dockerd` | Colima |
| systemd + linger | LaunchDaemon ที่มี `UserName` |
| `setfacl` ให้ `dockerdev` | `dockerdev` อยู่ในกลุ่ม `workspace` |
| `/run/dockerdev/docker.sock` | `/usr/local/var/dockershare/docker.sock` |

### ติดตั้ง (ผู้ดูแล)

ต้องมี[โฟลเดอร์ร่วม](../share-user/README.md#1-เตรียมเครื่อง-ครั้งเดียว)ก่อน

```bash
brew install colima docker docker-buildx docker-compose socat
```

สร้างบัญชีและกลุ่ม **ห้ามให้ `dockerdev` เป็น admin หรือ SSH ได้** และอย่าเก็บความลับใน home ของบัญชีนี้

```bash
sudo sysadminctl -addUser dockerdev -fullName "Docker daemon" -shell /bin/bash -password "$(openssl rand -base64 33)"
sudo createhomedir -c -u dockerdev
sudo chmod 700 /Users/dockerdev
sudo dscl . -create /Users/dockerdev IsHidden 1
sudo dseditgroup -o create -r "Docker users" dockershare
sudo dseditgroup -o edit -a dockerdev -t user dockershare
sudo dseditgroup -o edit -a dockerdev -t user workspace
sudo install -d -o dockerdev -g dockershare -m 750 /usr/local/var/dockershare
```

เปิด VM และ socket ให้ขึ้นเองตอนบูต รันจากโฟลเดอร์นี้ แก้ CPU, RAM และดิสก์ใน [`dockershare.colima.plist`](files/dockershare.colima.plist) ก่อนได้ ค่าที่ให้มาคือ 4 คอร์, 8 GB และ 60 GB

```bash
for p in dockershare.colima dockershare.socket; do
  sudo install -m 644 -o root -g wheel files/$p.plist /Library/LaunchDaemons/
  sudo launchctl bootstrap system /Library/LaunchDaemons/$p.plist
done
sudo tail /Users/dockerdev/colima.log                 # ครั้งแรกโหลด image ของ VM ใช้เวลาหลายนาที
sudo ls -l /usr/local/var/dockershare/docker.sock     # srw-rw---- dockerdev dockershare
```

### เพิ่มผู้ใช้

```bash
sudo dseditgroup -o edit -a alice -t user dockershare
```

ผู้ใช้ login ใหม่ [ตั้งให้เจอ plugin](#ให้-docker-เจอ-buildx-และ-compose) แล้วตั้ง context ครั้งเดียว

```bash
docker context create shared --docker host=unix:///usr/local/var/dockershare/docker.sock
docker context use shared
```

### ตรวจผล

รันในบัญชีผู้ใช้

| คำสั่ง | ผลที่ต้องได้ |
|---|---|
| `docker run --rm -v /Users:/u busybox ls /u` | เห็นแค่ `Shared` ไม่เห็น home ของใคร |
| `echo hello \| docker run --rm -i busybox cat` | `hello` |
| `docker run --rm -v /Users/Shared/workspace:/w busybox sh -c 'touch /w/.t && rm /w/.t && echo ok'` | `ok` |

จากนั้นให้คนหนึ่ง `docker compose up -d` แล้วอีกคน `docker compose down` และลอง reboot ว่า VM กลับมาเอง

### ข้อจำกัด

- สมาชิก `dockershare` เห็นและคุม container ของกันทั้งหมด รวม environment, log, `exec` และการลบ
- สมาชิกแก้ทุกไฟล์ใน `workspace` ได้ผ่าน container ในนาม `dockerdev`
- `mac-setup.sh check` จะขึ้น `FAIL` ที่ `dockerdev` เพราะไม่มีฟอนต์และ `dsh` ปล่อยไว้ได้

### ถอน

คำสั่งบรรทัดที่สองลบ image, container และ volume ของทุกคน

```bash
for p in dockershare.socket dockershare.colima; do sudo launchctl bootout system/$p; sudo rm /Library/LaunchDaemons/$p.plist; done
sudo sysadminctl -deleteUser dockerdev
sudo dseditgroup -o delete dockershare
sudo rm -r /usr/local/var/dockershare
```

## 4. Docker Desktop

ใช้ได้เฉพาะบัญชีที่ล็อกอินหน้าจอ และ[แชร์ให้บัญชีอื่นไม่ได้](https://docs.docker.com/desktop/setup/install/mac-permission-requirements/) ตรวจ[เงื่อนไขการใช้งาน](https://docs.docker.com/subscription/desktop-license/)ก่อน เพราะบางองค์กรต้องเสียเงิน

จำกัดใน **Settings** ก่อนใช้จริง ตัวอย่างสำหรับเครื่อง 12 คอร์ RAM 32 GB

| ตั้งค่า | แนะนำ |
|---|---|
| Resources → CPU limit | 4 |
| Resources → Memory limit | 8 GB |
| Resources → Disk usage limit | 64 GB |
| General → Start Docker Desktop when you sign in | ปิด |

เลิกใช้แล้วกด **Quit Docker Desktop** เพื่อคืน RAM

## ให้ docker เจอ buildx และ compose

ผู้ใช้แต่ละคนที่ใช้ `docker` จาก Homebrew ทำครั้งเดียว

```bash
mkdir -p ~/.docker/cli-plugins
ln -sfn /opt/homebrew/opt/docker-buildx/bin/docker-buildx ~/.docker/cli-plugins/docker-buildx
ln -sfn /opt/homebrew/opt/docker-compose/bin/docker-compose ~/.docker/cli-plugins/docker-compose
docker buildx version && docker compose version
```

## ข้อควรรู้

- ระบุ `127.0.0.1:8080:80` เวลาเปิดพอร์ต ไม่อย่างนั้นอาจเปิดออกทุก interface พอร์ตใช้ร่วมกันทั้งเครื่อง จึงห้ามซ้ำ
- อย่ารัน `sudo colima` และอย่าเปิดสิทธิ์ `/var/run/docker.sock` ให้คนอื่น
- image ที่ build บน Mac เป็นแบบ ARM ถ้าจะใช้บน server แบบ Intel/AMD ให้ build ที่ Linux หรือใส่ `--platform linux/amd64`
