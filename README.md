# mychord

เว็บคลังคอร์ดกีตาร์สำหรับเปิดเล่นบน iPad เขียนด้วย Flutter Web ทุกคนอ่าน ค้นหา และเลื่อนคีย์ได้ทีละครึ่งเสียง การปรับคีย์มีผลเฉพาะหน้าอ่าน เพลงที่บันทึกไว้ยังเก็บคีย์ต้นฉบับ

## โครงสร้างโค้ด Flutter

- `lib/main.dart` เปิด Supabase และโหลดค่าที่บันทึกไว้ก่อนเริ่มแอป ส่วนสีของธีมอยู่ใน `lib/songbook_theme.dart`
- `lib/catalog.dart` เป็นจุดที่ติดต่อ Supabase สำหรับคลังเพลง บัญชี และสิทธิ์ รวมถึงการตรวจ revision ตอนบันทึกเพลง
- `lib/library/library_controller.dart` ใช้ `ChangeNotifier` จัดการการโหลดเพลง รายชื่อศิลปิน ผลค้นหา และสิทธิ์ปัจจุบัน ส่วน `library_page.dart` ดูแลการเปิดหน้าและประวัติการนำทาง
- `lib/song.dart` เก็บกติกาการอ่านคอร์ด แบ่งห้อง และ transpose ส่วน `lib/reader/chart_line.dart` วาดคอร์ดกับเนื้อร้องแต่ละบรรทัด
- `lib/display_settings.dart` บันทึกธีม ขนาดตัวอักษร จำนวนคอลัมน์ การจัดแนว และความเร็วเลื่อน ส่วนคีย์ที่เลื่อนกับตำแหน่งเลื่อนเป็น state ของหน้า `Reader`

## คำสั่งสั้นใน VS Code

เปิด PowerShell ในโฟลเดอร์ `mychord` แล้วเลือกคำสั่งตามงาน สคริปต์ใช้ Node.js และ Flutter SDK ที่ติดตั้งบนเครื่อง และค้นหา SDK จากตำแหน่งเดิมใน `Documents\development\flutter` ได้ด้วย

| คำสั่ง | ใช้เมื่อ |
| --- | --- |
| `.\mychord dev` | เปิด Chrome พร้อมเพลงตัวอย่าง กด `r` ใน Terminal เพื่อดูผลหลังแก้โค้ด |
| `.\mychord dev-live` | เปิด Chrome พร้อมคลัง Supabase ตาม `config.local.json` การบันทึกจะเปลี่ยนข้อมูลในคลังนั้น |
| `.\mychord build-local` | สร้างเว็บแบบ release ด้วยเพลงตัวอย่างเพื่อทดสอบบนเครื่อง |
| `.\mychord preview` | เปิดเซิร์ฟเวอร์สำหรับ local release ล่าสุดที่สร้างสำเร็จ ใช้ URL ที่แสดงใน Terminal และกด Ctrl+C เพื่อหยุด |
| `.\mychord check` | วิเคราะห์โค้ด Flutter |
| `.\mychord test` | รันชุดทดสอบ Flutter |
| `.\mychord build` | สร้าง production release ที่ต่อ Supabase พร้อม ZIP สำหรับอัปโหลดขึ้น Cloudflare Pages |
| `.\mychord help` | ดูรายการคำสั่ง |

รอบแรกเปิด [http://localhost:7357/](http://localhost:7357/) แล้วเลือก **เช้าวันซ้อม** ลองกดลดคีย์สามครั้ง คีย์ C จะเป็น A และ G/B จะเป็น E/G# เพลงตัวอย่างสองเพลงใช้ได้ทันที โหมดนี้เปิดให้อ่านอย่างเดียว

## เปิดใช้คลังเพลงของคุณ

1. สร้างโปรเจกต์ **mychord** ใน [Supabase](https://supabase.com/dashboard) เลือก Free plan ได้ นำไฟล์ `supabase/migrations/001_songbook.sql` ไปรันหนึ่งครั้งใน SQL Editor ของโปรเจกต์ใหม่ คลังจริงเริ่มว่าง
2. ใน Supabase เปิด **Authentication → Sign In / Providers → Google** แล้วคัดลอก Callback URL ของโปรเจกต์
3. ใน [Google Auth Platform](https://console.cloud.google.com/auth/overview) ตั้งชื่อแอป **mychord** สร้าง OAuth client ประเภท **Web application** และใส่ Callback URL จากข้อ 2 ใน **Authorized redirect URIs** ถ้าแอปอยู่ในสถานะ Testing ให้เพิ่มอีเมลที่จะล็อกอินใน Test users
4. ใส่ Client ID กับ Client Secret ในหน้า Google provider ของ **Supabase** แล้วเปิด provider สำหรับโปรเจกต์นี้ให้ใช้ Google เป็น OAuth provider เพียงรายเดียว และปิด Email และ Anonymous sign-ins
5. ใน **Authentication → URL Configuration** ตั้ง Site URL เป็น `http://localhost:7357/` สำหรับพัฒนา และเพิ่ม URL นี้ใน Redirect URLs เมื่อนำขึ้นเว็บให้ตั้ง Site URL เป็น HTTPS ของเว็บจริงและเพิ่ม URL จริงในรายการด้วย
6. คัดลอกไฟล์ตั้งค่า แล้วใส่ Project URL กับ **publishable key** จาก Supabase ในไฟล์ใหม่ เฉพาะสองค่านี้จะถูกฝังในเว็บ ส่วน Google Client Secret เก็บในหน้า provider ของ Supabase เท่านั้น

```powershell
Copy-Item config.example.json config.local.json
# ใส่ค่าของโปรเจกต์ใน config.local.json ก่อนรัน
.\mychord dev-live
```

7. กด **เข้าด้วย Google** ด้วยบัญชีเจ้าของเว็บครั้งแรก ระบบจะให้สิทธิ์ Viewer จากนั้นคัดลอก User UID ของบัญชีนี้จาก **Authentication → Users** ตรวจอีเมลให้ตรงกับบัญชีเจ้าของ แล้วรันคำสั่งนี้ใน SQL Editor แทนที่ข้อความในเครื่องหมายอัญประกาศด้วย UID จริง

```sql
insert into mychord_private.members (user_id, role)
values ('YOUR_GOOGLE_USER_UUID'::uuid, 'admin');
```

8. โหลดเว็บใหม่ เจ้าของจะเห็นปุ่ม **เพิ่มเพลง** และ **จัดการสิทธิ์** หากต้องการเพิ่ม Editor ให้คนนั้นล็อกอินด้วย Google หนึ่งครั้งก่อน แล้ว Admin จึงใส่อีเมลใน **จัดการสิทธิ์ Editor** และกด **ให้สิทธิ์** ให้ผู้รับโหลดหน้าใหม่เพื่อเห็นปุ่มแก้ไข การถอนสิทธิ์มีผลที่ฐานข้อมูลตั้งแต่คำขอเขียนถัดไป

| บัญชี | อ่าน / ปรับคีย์ | เพิ่ม / แก้เพลง | ให้ / ถอนสิทธิ์ Editor |
| --- | --- | --- | --- |
| ผู้เยี่ยมชม หรือ Viewer | ได้ | – | – |
| Editor ที่เข้าด้วย Google | ได้ | ได้ | – |
| Admin ที่เข้าด้วย Google | ได้ | ได้ | ได้ |

ฐานข้อมูลบังคับสิทธิ์ด้วย Row Level Security และ unique index จำกัด Admin ไว้สูงสุดหนึ่งบัญชี ถ้าคนสองคนเปิดแก้เพลงเวอร์ชันเดียวกัน คนที่บันทึกทีหลังจะได้รับข้อความให้เปิดเพลงล่าสุดก่อน

## เขียนคอร์ด

ใส่คอร์ดในวงเล็บเหลี่ยมตรงคำที่จะเริ่มเล่น รองรับทั้งบรรทัดคอร์ดล้วนและบรรทัดเนื้อร้อง ใส่ชื่อท่อนในวงเล็บปีกกาแยกบรรทัด

```text
{Intro}
[C]   [Am7]   [Fmaj7]   [G]

{Verse}
[C]แสงเช้า [G/B]ริมหน้าต่าง
```

## ตรวจและ build

```powershell
.\mychord check
.\mychord test
.\mychord build
```

เมื่อสร้าง ZIP สำเร็จ Terminal จะแสดงพาธ `build/releases/production-<เวลา>.zip` อัปโหลด ZIP นั้นที่ Cloudflare Pages ของโปรเจกต์ mychord แล้วเปิด URL ของเว็บจาก Safari บน iPad แต่ละ release ใช้โฟลเดอร์ใหม่เพื่อเก็บเวอร์ชันก่อนหน้าไว้

ทดสอบกับบัญชีจริงหลังตั้งค่าโดยเปิดหน้าต่างส่วนตัวเพื่ออ่านเพลง ลองเข้าด้วย Viewer และให้ Admin เพิ่มเป็น Editor จากนั้นเพิ่มเพลง โหลดหน้าใหม่ ตรวจว่าเพลงยังอยู่และลองแก้ไข สุดท้ายเปิดฟอร์มแก้เพลงค้างไว้แล้วให้ Admin ถอนสิทธิ์จากอีกบัญชี การบันทึกครั้งถัดไปต้องไม่เปลี่ยนข้อมูล

[คู่มือ Google OAuth ของ Supabase](https://supabase.com/docs/guides/auth/social-sign-in/auth-google) · [Flutter Web deployment](https://docs.flutter.dev/deployment/web)
#   m y c h o r d  
 