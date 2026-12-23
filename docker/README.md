# Docker บน Mac ที่ใช้ร่วมกัน

ผู้ดูแลลง [Colima](https://github.com/abiosoft/colima) ผ่าน Homebrew ครั้งเดียว แล้วแต่ละคนเปิด VM ของตัวเอง image และ container จึงแยกกัน ไม่ต้องใช้ Docker Desktop

| | Linux | Mac |
|---|---|---|
| daemon รันที่ไหน | บนเครื่องโดยตรง | ใน Linux VM ของผู้ใช้ |
| container เห็นไฟล์อะไร | ทั้งเครื่อง ถ้าอยู่กลุ่ม `docker` ซึ่งเท่ากับ root | home ของเจ้าของ VM เท่านั้น |
| ใช้ร่วมกันหลายคน | rootless daemon กลาง | ไม่แนะนำ ใครใช้ socket ของเราได้จะแก้ไฟล์ใน home ของเราได้ |

## 1. ติดตั้ง (ผู้ดูแล)

ลง Homebrew ตาม [dev-tool](../dev-tool/README.md#1-ลง-homebrew-และเครื่องมือ-ผู้ดูแล) ก่อน

```bash
brew install colima docker docker-compose
```

## 2. ให้ docker เจอ compose (ผู้ใช้แต่ละคน)

```bash
mkdir -p ~/.docker/cli-plugins
ln -sfn /opt/homebrew/opt/docker-compose/bin/docker-compose ~/.docker/cli-plugins/docker-compose
```

## 3. ใช้งาน

```bash
colima start --cpu 2 --memory 2 --disk 20 --vm-type vz
docker run --rm busybox echo ok
docker compose up -d
colima stop                 # คืน RAM เมื่อเลิกใช้
```

- VM ของแต่ละคนกิน CPU และ RAM แยกกัน ตกลงขนาดกันก่อน และ `colima stop` เมื่อไม่ใช้
- อย่ารัน `sudo colima` หรือ `brew services start colima` ในบัญชีผู้ดูแลแล้วแชร์ socket ให้คนอื่น
- ระบุ `127.0.0.1:8080:80` เวลาเปิดพอร์ต เพื่อไม่ให้เปิดออกทุก interface พอร์ตใช้ร่วมกันทั้งเครื่อง จึงห้ามซ้ำ
- โฟลเดอร์นอก home เช่น `/Users/Shared/workspace` จะว่างเมื่อ mount เข้า container ต้องเพิ่มเองด้วย `colima start --mount /Users/Shared/workspace:w --mount "$HOME:w"`
- ลบทั้งหมดด้วย `colima delete --data`

## ตรวจผล

```bash
docker compose version
docker context ls                                   # ต้องเลือก colima อยู่
ls -l ~/.colima/default/docker.sock                 # srw------- เจ้าของคนเดียว
docker run --rm -v /Users:/u busybox ls /u          # เห็นเฉพาะชื่อของเรา
```
