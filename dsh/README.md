# DeepSeek Harness (`dsh`) บน Mac

ลงคำสั่ง `dsh` และต่อเข้า LLM gateway เพื่อใช้แชต DeepSeek Harness ใน [Orca](../orca/README.md) หรือใน terminal เป็นฉบับ Mac ของ[คู่มือ Linux](https://github.com/kornkritpawit/linux-multi-user-setup/tree/main/dsh)

ทุกขั้นทำในบัญชีของตัวเอง ไม่ต้องใช้ sudo แอป DeepSeek Harness ใน `/Applications` เป็นคนละตัว มีแอปแล้วก็ยังต้องลง `dsh`

## 1. ลง `dsh`

บัญชีที่สร้างด้วย `mac-user.sh add` มีให้แล้ว ข้ามไปข้อ 2 ได้ ผู้ดูแลลงให้บัญชีอื่นได้ด้วย [`mac-setup.sh user alice`](../setup/README.md#2-เพิ่มผู้ใช้ใหม่)

ต้องมี Node.js `^24.22.3` หรือ `>=26.13.1` ซึ่ง `node` จาก[คู่มือเครื่องมือ](../dev-tool/README.md)ใช้ได้ ใช้พื้นที่ราว 750 MB ต่อบัญชี

```bash
node --version
npm install -g --prefix "$HOME/.local" @deepseek-ai/dsh@0.3.0-rc.4
dsh --version
```

อย่าใช้ `brew install dsh` เพราะเป็นคนละโปรแกรม

npm จะเตือนว่าข้าม install scripts ของ 4 แพ็กเกจ ไม่ต้องเปิดให้รัน บน Apple silicon ไฟล์ที่ต้องใช้มาครบแล้ว

ถ้าใช้ DeepSeek โดยตรงและไม่มี gateway ข้ามไปข้อ 4 ได้ แต่ยังต้องมี API key ของ DeepSeek

## 2. ตั้ง gateway

ไฟล์ตั้งค่าคือ `~/.dsh/profiles/acp/cordis.patch.yml` ถ้ายังไม่มี หรือข้างในมีแค่ `[]` ให้ใช้[ตัวอย่าง](cordis.patch.yml)แทนได้เลย ถ้าเคยตั้งไว้แล้ว ให้เพิ่มเฉพาะส่วนที่ขาด รันจากโฟลเดอร์นี้

```text
mkdir -p ~/.dsh/profiles/acp
cp cordis.patch.yml ~/.dsh/profiles/acp/
nano ~/.dsh/profiles/acp/cordis.patch.yml
```

| ค่า | ใส่อะไร |
|---|---|
| `baseURL` | URL ของ gateway ที่รองรับ Anthropic Messages |
| `contextWindow` | เพดาน input ที่ gateway รับจริง ไม่ใช่ของโมเดล ถ้าใส่สูงไป แชตยาวๆ จะโดนปฏิเสธก่อนถึงจุดย่อ |
| `maxTokens` | output สูงสุดต่อครั้งที่ gateway ยอมให้ขอ |
| `input: [text, image]` | เปิดเมื่อ gateway รับรูปได้ |

## 3. ใส่ token

ใช้ token ของตัวเอง สร้างไฟล์ให้เจ้าของอ่านได้คนเดียวก่อน แล้วค่อยใส่ token

```text
touch ~/.dsh/.credentials.yaml
chmod 600 ~/.dsh/.credentials.yaml
nano ~/.dsh/.credentials.yaml
```

```yaml
version: 1
refs:
  LLM_GATEWAY_API_KEY: 'REPLACE_WITH_TOKEN'
```

ห้ามใส่ token ใน git, ในแชต หรือใน `cordis.patch.yml`

## 4. ตรวจใน Orca

```text
orca agent models --agent dsh --json
```

ต้องเห็น `deepseek-v4-flash` ถ้าตั้ง gateway ไว้ จะเห็น `my-gateway` พร้อม effort Low, High, Xhigh และ Max จากนั้นเปิดแชต DeepSeek Harness ใหม่แล้วลองส่งข้อความสั้นๆ

## ถ้าใช้ไม่ได้

| อาการ | วิธีแก้ |
|---|---|
| `dsh: command not found` | เปิด terminal ใหม่ ถ้ายังไม่เจอ ให้[ตั้ง shell](../dev-tool/README.md#2-ตั้ง-shell-ผู้ใช้แต่ละคน) |
| `env: node: No such file or directory` หรือ Orca หาโมเดลไม่เจอ | โปรแกรมที่เรียกไม่เห็น Node ให้สร้างตัวเรียกด้านล่าง |
| `MISSING_CREDENTIAL` ใน Orca | ชื่อใน `refs` ต้องตรงกับ `apiKeyEnv` |
| `MISSING_CREDENTIAL` ใน `dsh headless` | โหมดนี้ไม่อ่าน `.credentials.yaml` ต้องตั้งเป็นตัวแปร environment |
| gateway ตอบ `401` | token ใช้กับ `baseURL` นั้นไม่ได้ |

ตัวเรียกที่ระบุ path ของ Node ไว้เลย ต้องลบ `~/.local/bin/dsh` เดิมก่อน เพราะเป็น symlink ถ้าเขียนทับจะไปทับไฟล์ของ `dsh` หลังอัปเดต `dsh` ให้ทำใหม่

```bash
rm -f ~/.local/bin/dsh
printf '#!/bin/bash\nexec /opt/homebrew/bin/node "%s" "$@"\n' "$HOME/.local/lib/node_modules/@deepseek-ai/dsh/lib/bin.js" > ~/.local/bin/dsh
chmod 755 ~/.local/bin/dsh
```

## ข้อควรรู้

- **อัปเดต**: ดูรุ่นล่าสุดด้วย `npm view @deepseek-ai/dsh version` แล้วรันข้อ 1 ด้วยเลขรุ่นใหม่ ผู้ดูแลแก้ `DSH_VERSION` ใน `setup/mac-setup.sh` ด้วย ผู้ใช้ใหม่จะได้รุ่นเดียวกัน
- **ถอน**: `npm uninstall -g --prefix "$HOME/.local" @deepseek-ai/dsh` ส่วนค่าและประวัติอยู่ใน `~/.dsh`
- **token ไม่ได้ซ่อนจาก agent**: `dsh` รันคำสั่งด้วยบัญชีเดียวกับเรา จึงอ่านไฟล์ token ได้ ใช้ token ที่จำกัดสิทธิ์และเพิกถอนได้
