# Kontrak API — Preferensi Profil Student ("Profil Saya")

Penerbit: SystemDesign · Tanggal: 2026-12-12
Status: **kontrak siap dikerjakan FullstackDev; 1 migrasi SQL menunggu dijalankan admin**

---

## 1. Ringkasan

Ada dua jalur implementasi.

| | Jalur A: `user_metadata` | Jalur B: kolom `profiles` |
|---|---|---|
| Perlu DDL | Tidak | Ya (1 file SQL) |
| Data tersimpan di | `auth.users.user_metadata` | `public.profiles` |
| Bisa dibaca lintas device | Ya | Ya |
| Bisa queried/filtered di DB | Tidak | Ya |
| Risiko | `user_metadata` bisa diubah user sendiri (aman untuk preferensi, **tidak** aman untuk role) | butuh trigger guard |
| Status | **Terbukti jalan di server** | Migrasi siap, belum dijalankan |

Rekomendasi: kerjakan Jalur A sekarang supaya fitur tidak tertahan, lalu migrasi ke
Jalur B setelah SQL dijalankan.

---

## 2. Jalur A — `user_metadata` (langsung jalan, tanpa DDL)

### 2.1 Baca

```
GET https://jequgiqgsuolzencmqfy.supabase.co/auth/v1/user
Headers:
  apikey: <SUPABASE_ANON_KEY>
  Authorization: Bearer <access_token>
```

```json
{
  "id": "e26b3359-...",
  "email": "siswa.budi@sma-1.sch.id",
  "user_metadata": {
    "full_name": "Budi Santoso",
    "role": "student",
    "anonymous_mode": true,
    "notifications_enabled": false
  }
}
```

> `full_name` dan `role` sudah ada di metadata (dipasang Edge Function
> `register-user`). `role` di metadata **tidak boleh dipakai untuk otorisasi** —
> tetap andalkan `profiles.role`.

### 2.2 Tulis

```
PUT https://jequgiqgsuolzencmqfy.supabase.co/auth/v1/user
Headers:
  apikey: <SUPABASE_ANON_KEY>
  Authorization: Bearer <access_token>
  Content-Type: application/json
Body:
{
  "data": {
    "full_name": "Budi Santoso",
    "role": "student",
    "anonymous_mode": true,
    "notifications_enabled": false
  }
}
```

Respons `200` dengan objek user lengkap.

### 2.3 Aturan wajib

1. **Selalu kirim ulang `full_name` dan `role`.**
   `PUT /auth/v1/user` dengan `data` bersifat **replace**, bukan merge.
   Kalau metadata lama tidak ikut dikirim, `full_name` dan `role` **hilang**.
   Flutter sudah punya keduanya di `AuthScope.read(context).account`.
2. Cek status HTTP; jangan diasumsikan sukses.
3. `class_name` yang ada di metadata akun uji adalah data contoh dari
   verifikasi — bukan sumber kebenaran.

---

## 3. Jalur B — kolom `profiles` (target akhir)

### 3.1 Migrasi SQL

File: `tool/migrations/20261212_profile_preferences_and_rls_fix.sql`
Jalankan di **Supabase Dashboard → SQL Editor → New query → Run**.

| Kolom | Tipe | Default | Keterangan |
|---|---|---|---|
| `anonymous_mode` | `boolean` | `true` | Mode anonim default ON sesuai prototype |
| `notifications_enabled` | `boolean` | `false` | Notifikasi default OFF |
| `class_name` | `text` | `null` | Baris "Kelas" di Figma; opsional |
| `account_status` | `text` | `'active'` | `active` / `inactive` / `suspended` |

### 3.2 RPC tulis

```
POST /rest/v1/rpc/update_my_profile_preferences
Headers: apikey, Authorization: Bearer <access_token>, Content-Type: application/json
Body:
{
  "p_anonymous_mode": true,
  "p_notifications_enabled": false,
  "p_class_name": "XII-A"
}
```

- Semua argumen opsional (`null` = tidak diubah).
- Return: baris `profiles` terbaru.
- `SECURITY DEFINER`, hanya baris milik caller sendiri.

### 3.3 RPC baca

```
GET /rest/v1/profiles?id=eq.<userId>&select=id,full_name,nis,class_name,role,account_status,anonymous_mode,notifications_enabled
```

---

## 4. Temuan keamanan — privilege escalation pada `profiles` (WAJIB DIPERBAIKI)

Policy UPDATE `profiles` mengizinkan klien mengubah `role` dan `is_active`
miliknya sendiri.

### Bukti (semua dijalankan nyata ke project live)

```
PATCH /rest/v1/profiles?id=eq.e26b3359-...  {"role":"teacher"}   -> 200 OK
PATCH /rest/v1/profiles?id=eq.e26b3359-...  {"is_active":false} -> 200 OK
```

### Dampak terverifikasi (bukan asumsi)

Siswa **Budi** menyamar jadi guru, lalu membaca laporan siswa **lain**:

```
BUDI as student
  reports_masked -> [ RA-3EB2-253A "Uji eskalasi role" ]        (1 baris, sendiri)

BUDI with forged role=teacher
  reports_masked -> [ RA-3EB2-253A "Uji eskalasi role",
                      RA-4801-1170 "Laporan siswa lain" ]        (2 baris!)
```

Laporan `RA-4801-1170` milik siswa lain, dibuat anonim (`is_anonymous=true`),
dan **tetap terbaca** oleh siswa yang menyamar. Ini membatalkan garansi RLS:

- "Siswa hanya melihat laporan sendiri" → **dilanggar**.
- "Anonymitas ditegakkan di database" → **dilanggar**.
- Guru yang belum mengklaim tidak boleh membaca thread claimed → **dilanggar**.

Perbaikannya ada di Bagian 2 file migrasi: trigger
`trg_guard_profile_privileged_columns` menolak perubahan `role`, `is_active`,
`anonymous_alias`, `email`, `created_at` oleh klien. Trigger (bukan policy
dengan subquery ke tabel yang sama) dipilih agar tidak memicu infinite
recursion pada policy RLS.

Guard otomatis dilewati bila `auth.uid()` IS NULL, sehingga jalur admin
(service_role / postgres owner) tetap bisa mengubah role dan status.

> Penting: **verifikasi ulang setelah migrasi diterapkan.** Yang perlu dicek:
> 1. `PATCH profiles {"role":"teacher"}` oleh siswa → harus ditolak.
> 2. `PATCH profiles {"is_active":false}` oleh siswa → harus ditolak.
> 3. `PATCH profiles {"anonymous_mode":false}` oleh siswa → harus **berhasil**.
> 4. Admin mengubah role via service_role → harus berhasil.
> 5. Siswa membaca `reports_masked` → hanya baris sendiri.

---

## 5. Temuan lain yang terverifikasi

| Temuan | Status |
|---|---|
| Bucket Storage `report-evidence` | **Belum ada** (`GET /storage/v1/bucket` → `[]`). Uploader bukti di S2 akan selalu gagal; mitigated karena upload bersifat soft-failure, tapi bucket + policy Storage tetap perlu dibuat |
| Password dummy `RuangAman123` | Masih aktif pada akun uji — wajib diganti sebelum usage nyata |
| RPC `create_report` | Berfungsi; mengembalikan `ticket_code` format `RA-XXXX-XXXX` ✓ |
| View `reports_masked` | Berfungsi; masih mengirim `student_id` (bukan nama), sehingga tidak bocor identitas nama |

---

## 6. Yang perlu dikerjakan FullstackDev

1. Buat `ProfilePreferencesRepository` (interface di `domain/`, implementasi
   `data/`), mengikuti pola `supabase_report_repository.dart`.
2. `StudentProfileController` diisi dari repository saat inisialisasi:
   - `anonymousMode` ← server, fallback `true`.
   - `notificationsEnabled` ← server, fallback `false`.
   - `classLine` ← `class_name` bila ada, jika tidak `Siswa - NIS <nis>`.
   - `Status Akun` ← `account_status` → `Aktif` / `Nonaktif` / `Ditangguhkan`,
     **bukan lagi hardcoded "Aktif"**.
3. Saat toggle berubah → simpan ke server, optimistic update, **rollback** bila
   gagal.
4. "Keluar Akun" tetap memakai `AuthScope.signOut()` yang sudah ada.

### 6.1 Kontrak repository

```dart
abstract class ProfilePreferencesRepository {
  Future<ProfilePreferences> load();
  Future<ProfilePreferences> save({
    bool? anonymousMode,
    bool? notificationsEnabled,
    String? className,
  });
}

class ProfilePreferences {
  final bool anonymousMode;
  final bool notificationsEnabled;
  final String? className;
  final String accountStatus; // active | inactive | suspended
}
```

### 6.2 Perilaku yang diminta

- Toggle **tidak terkunci** selama request berjalan.
- Kegagalan simpan harus mengembalikan nilai toggle ke posisi semula — jangan
  biarkan UI menampilkan state bohong.
- Semua teks error Bahasa Indonesia.
- Jalur A: saat menulis `user_metadata`, kirim ulang `full_name` dan `role`
  dari `AuthScope.read(context).account`.

---

## 7. Status akhir

| Item | Status |
|---|---|
| Koneksi Figma "Profil Saya" | Berhasil (FullstackDev) |
| Halaman Profil Saya UI | Selesai (FullstackDev) |
| Baca `profiles` dari UI | Sudah jalan (read-only) |
| Jalur A tulis preferensi | **Terbukti jalan di server** |
| Jalur B kolom + RPC | Migrasi siap, belum dijalankan |
| Celah RLS role escalation | **Terkonfirmasi dengan bukti, perlu Bagian 2 migrasi** |
| Bucket Storage `report-evidence` | **Belum ada, perlu dibuat** |
| Password dummy | Masih aktif, wajib diganti |
