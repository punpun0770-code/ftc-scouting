FTC SCOUTING HUB — PUBLIC GUEST + GOOGLE LOGIN

ไฟล์นี้ใช้แทน index.html เดิมใน GitHub Pages โดยคงหน้าตาเดิมของเว็บ

สิ่งที่เพิ่ม:
- ทุกอุปกรณ์เชื่อม Supabase กลางอัตโนมัติ ไม่ต้องกรอก URL/Key ในแต่ละเครื่อง
- ทุกคนที่มีลิงก์เปิดดูทีม รายงาน เปรียบเทียบ และอ่านความคิดเห็นได้
- Guest ส่ง Scouting Report ใหม่ได้ แต่แก้ไข/ลบรายงานที่ส่งแล้วไม่ได้
- Google Login ส่งรายงานและแก้ไขรายงานของตัวเองได้
- Admin ยังคงจัดการทีม แบบฟอร์ม ฤดูกาล และลบรายงาน/ทีมได้ตามสิทธิ์
- Realtime ใช้ฐานข้อมูลเดียวกันทุกอุปกรณ์

ก่อนอัปโหลด:
1) เปิด index.html ด้วย VS Code หรือ Notepad
2) ค้นหา PASTE_SUPABASE_PUBLISHABLE_KEY_HERE
3) แทนที่ข้อความนั้นด้วย Supabase Publishable Key ของโปรเจกต์ (ขึ้นต้น sb_publishable_...)
4) ห้ามใช้ sb_secret_... หรือ service_role key เด็ดขาด
5) Save

ตั้งค่า Supabase:
1) สำรองข้อมูลก่อน
2) เปิด Supabase Dashboard > SQL Editor
3) วางไฟล์ supabase_setup_admin.sql แล้ว Run
4) เพิ่มอีเมล Google ของแอดมิน โดยรัน SQL นี้แยกต่างหาก:
   insert into public.ftc_admins(email)
   values (lower('อีเมลแอดมิน@gmail.com'))
   on conflict (email) do nothing;
5) ตรวจ Authentication > URL Configuration:
   Site URL: https://punpun0770-code.github.io/ftc-scouting/
   Redirect URL: https://punpun0770-code.github.io/ftc-scouting/
   Redirect URL: https://punpun0770-code.github.io/ftc-scouting/**
6) Google OAuth Provider ต้องเปิดใช้งานเหมือนเดิม

อัปเดต GitHub Pages:
1) แตก ZIP
2) เข้า GitHub repository: punpun0770-code/ftc-scouting
3) เปิดโฟลเดอร์หลักของ repository
4) กด Add file > Upload files
5) ลาก index.html และ supabase_setup_admin.sql ลงไป (ถ้ามีไฟล์ README เดิมจะทับหรือไม่ก็ได้)
6) เขียน Commit changes
7) รอ GitHub Pages deploy แล้วเปิดเว็บใหม่ด้วย Ctrl+F5

หมายเหตุ:
- Publishable Key เป็นคีย์สำหรับ client ที่เปิดเผยได้เมื่อใช้ RLS; ห้ามใส่ Secret/Service Role Key
- SQL นี้ปรับสิทธิ์ RLS ของตาราง app_state, scouting_reports, team_comments ให้เป็น Public Read + Guest Insert Report + Google Auth + Admin
- สำรองข้อมูลก่อนรัน SQL ทุกครั้ง
