# Docker บน Mac ที่ใช้ร่วมกัน

ใช้ [Colima](https://github.com/abiosoft/colima) แยกรายคน แต่ละคนมี VM, image และ container ของตัวเอง ติดตั้งใน home โดยไม่ต้องใช้ sudo, Homebrew หรือ Docker Desktop

| | Linux | Mac |
|---|---|---|
| daemon รันที่ไหน | บนเครื่องโดยตรง | ใน Linux VM ของผู้ใช้ |
| container เห็นไฟล์อะไร | ทั้งเครื่อง ถ้าอยู่กลุ่ม `docker` | home ของเจ้าของ VM เท่านั้น |
| ใช้ร่วมกันหลายคน | rootless daemon กลาง | ไม่แนะนำ ใครใช้ socket ของเราได้จะแก้ไฟล์ใน home ของเราได้ |

## ติดตั้ง (ผู้ใช้แต่ละคน)

ทำ [ข้อ 2 ของ dev-tool](../dev-tool/README.md#2-เตรียม-shell) ก่อน

```bash
latest() { curl -fsSL -o /dev/null -w '%{url_effective}' "$1" | sed 's|.*/||'; }
ARCH=$(uname -m)
DARCH=$(echo "$ARCH" | sed 's/arm64/aarch64/')
mkdir -p ~/.local/bin ~/.docker/cli-plugins

L=$(latest https://github.com/lima-vm/lima/releases/latest)
curl -fsSL "https://github.com/lima-vm/lima/releases/download/$L/lima-${L#v}-Darwin-$ARCH.tar.gz" | tar -xz -C ~/.local

C=$(latest https://github.com/abiosoft/colima/releases/latest)
curl -fsSL "https://github.com/abiosoft/colima/releases/download/$C/colima-Darwin-$ARCH" -o ~/.local/bin/colima

D=$(curl -fsSL "https://download.docker.com/mac/static/stable/$DARCH/" | grep -o 'docker-[0-9.]*tgz' | sort -V | tail -1)
curl -fsSL "https://download.docker.com/mac/static/stable/$DARCH/$D" | tar -xz -C ~/.local/bin --strip-components=1 docker/docker

curl -fsSL "https://github.com/docker/compose/releases/latest/download/docker-compose-darwin-$DARCH" -o ~/.docker/cli-plugins/docker-compose
chmod +x ~/.local/bin/colima ~/.docker/cli-plugins/docker-compose
```

## ใช้งาน

```bash
colima start --cpu 2 --memory 2 --disk 20 --vm-type vz
docker run --rm busybox echo ok
docker compose up -d
colima stop                 # คืน RAM เมื่อเลิกใช้
```

- VM ของแต่ละคนกิน CPU และ RAM แยกกัน ตกลงขนาดกันก่อน และ `colima stop` เมื่อไม่ใช้
- ระบุ `127.0.0.1:8080:80` เวลาเปิดพอร์ต เพื่อไม่ให้เปิดออกทุก interface พอร์ตใช้ร่วมกันทั้งเครื่อง จึงห้ามซ้ำ
- โฟลเดอร์นอก home เช่น `/Users/Shared/workspace` จะว่างเมื่อ mount เข้า container ต้องเพิ่มเองด้วย `colima start --mount /Users/Shared/workspace:w --mount "$HOME:w"`
- ลบทั้งหมดด้วย `colima delete --data`

## ตรวจผล

```bash
docker context ls                                   # ต้องเลือก colima อยู่
ls -l ~/.colima/default/docker.sock                 # srw------- เจ้าของคนเดียว
docker run --rm -v /Users:/u busybox ls /u          # เห็นเฉพาะชื่อของเรา
```
