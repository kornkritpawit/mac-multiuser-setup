# Build แอป iOS บน Mac ที่ใช้ร่วมกัน

ผู้ดูแลลง Xcode และ iOS Simulator runtime ครั้งเดียว ใช้ร่วมกันทั้งเครื่อง ส่วนเครื่องจำลอง ไฟล์ build และ certificate เป็นของแต่ละคน

| | ผู้ดูแลลงครั้งเดียว (ใช้ร่วมกัน) | ของแต่ละคน |
|---|---|---|
| Xcode | `/Applications/Xcode.app` ราว 4 GB | ไฟล์ build → `~/Library/Developer/Xcode/DerivedData` |
| Simulator | iOS runtime ราว 8 GB | เครื่องจำลอง → `~/Library/Developer/CoreSimulator` |
| Signing | | Apple Account ใน Xcode และ certificate ใน keychain |

## 1. ลง Xcode (ผู้ดูแล)

ลง [Xcode จาก App Store](https://apps.apple.com/app/xcode/id497799835) ที่หน้าจอเครื่อง Xcode 27.3 ต้องใช้ [macOS 26.6 ขึ้นไป](https://developer.apple.com/support/xcode/) แล้วรันทีละบรรทัด

```bash
sudo xcode-select -s /Applications/Xcode.app     # ใช้ Xcode แทน Command Line Tools
sudo xcodebuild -runFirstLaunch                  # ลง component ของระบบและยอมรับ license
xcodebuild -downloadPlatform iOS                 # โหลด iOS Simulator runtime
```

**ลง Xcode แล้วยัง build ไม่ได้จนกว่าจะรัน `-runFirstLaunch`** แม้จะยอมรับ license ไปแล้ว

## 2. ตรวจผล (ผู้ใช้แต่ละคน)

```bash
xcodebuild -checkFirstLaunchStatus && echo พร้อม
xcrun simctl list devices available
```

ต้องขึ้น `พร้อม` และเห็นรายชื่อ iPhone จากนั้นลอง build และรัน test ใน simulator จริง ถ้าไม่มี `iPhone 17` ให้ใช้ชื่ออื่นจากรายชื่อ

```bash
mkdir ~/ios-check && cd ~/ios-check
swift package init --type library --name Demo
xcodebuild -scheme Demo -destination 'platform=iOS Simulator,name=iPhone 17' test
```

ต้องจบด้วย `** TEST SUCCEEDED **` แล้วลบ `~/ios-check` ได้เลย

## 3. Build และเปิดแอปใน simulator

รันในโฟลเดอร์ของโปรเจกต์ ดูชื่อ scheme ด้วย `xcodebuild -list` แล้วใส่แทน `APP` และใส่ bundle id ของแอปแทน `com.example.app`

```bash
xcodebuild -scheme APP -destination 'generic/platform=iOS Simulator' -derivedDataPath ~/ios-out build
xcrun simctl boot 'iPhone 17'
xcrun simctl install 'iPhone 17' ~/ios-out/Build/Products/Debug-iphonesimulator/APP.app
xcrun simctl launch 'iPhone 17' com.example.app
xcrun simctl io 'iPhone 17' screenshot ~/ios-out/screen.png
xcrun simctl shutdown 'iPhone 17'                # คืน RAM เมื่อเลิกใช้
```

ถ้าอยู่ที่หน้าจอเครื่อง เปิดดูได้ด้วย Device Hub ซึ่งมาแทน Simulator.app ตั้งแต่ Xcode 27

```bash
open /Applications/Xcode.app/Contents/Applications/DeviceHub.app
```

เช็กว่าคอมไพล์สำหรับ iPhone จริงผ่านไหม โดยยังไม่ต้องมี certificate

```bash
xcodebuild -scheme APP -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

## 4. ลง iPhone จริงหรือส่ง App Store (ผู้ใช้แต่ละคน)

> ข้อนี้เขียนตามเอกสารของ Apple ยังไม่ได้ทดสอบ

| บัญชี | ทำอะไรได้ |
|---|---|
| Apple Account ฟรี | ลงเครื่องตัวเองได้ 3 เครื่อง แอปหมดอายุใน [7 วัน](https://developer.apple.com/support/compare-memberships/) แล้วต้อง build ใหม่ |
| Apple Developer Program (เสียเงิน) | TestFlight และ App Store |

1. login ที่หน้าจอเครื่องด้วยบัญชีของตัวเอง บัญชีที่สร้างด้วย `mac-user.sh` ต้องให้ผู้ดูแลตั้งรหัสด้วย `sudo passwd alice` ก่อน
2. เปิด Xcode → Settings → Accounts แล้วเพิ่ม Apple Account
3. เปิดโปรเจกต์ เลือก target → Signing & Capabilities → Team

ถ้า build ผ่าน SSH ให้ปลดล็อก keychain ใน session เดียวกันก่อน คำสั่งจะถามรหัสผ่านเอง อย่าใส่รหัสในคำสั่ง

```bash
security unlock-keychain
```

## เจอปัญหา

| ข้อความ | วิธีแก้ |
|---|---|
| `A required plugin failed to load` หรือ `simctl: No such file or directory` | ผู้ดูแลรัน `sudo xcodebuild -runFirstLaunch` |
| `requires a development team` | ยังไม่ได้เลือก Team ดูข้อ 4 หรือใส่ `CODE_SIGNING_ALLOWED=NO` ถ้าแค่เช็กว่าคอมไพล์ผ่าน |
| `errSecInternalComponent` ตอนเซ็นผ่าน SSH | [keychain ล็อกอยู่](https://developer.apple.com/forums/thread/712005) รัน `security unlock-keychain` |

## ข้อควรรู้

- หลังอัปเดต Xcode ให้รัน `xcodebuild -checkFirstLaunchStatus` ถ้าไม่ผ่าน ผู้ดูแลต้องทำข้อ 1 ซ้ำ
- โปรเจกต์ที่ใช้ CocoaPods หรือ fastlane ให้ขอผู้ดูแลลงด้วย `brew install cocoapods fastlane`
- `DerivedData` โตขึ้นเรื่อย ๆ ลบของตัวเองได้ Xcode จะสร้างใหม่ตอน build
- อย่า commit หรือวาง `.p12`, `.p8` ในโฟลเดอร์ร่วม ใครได้ไปจะเซ็นหรือส่งแอปแทนเราได้
