-- ============================================================
-- Migrasi: teacher_evidence_unclaimed_read
-- Permintaan admin: SEMUA guru dapat MELIHAT (SELECT) bukti laporan
-- yang BELUM diklaim (assigned_teacher_id IS NULL), baik metadata
-- di public.report_evidence maupun file di storage bucket privat
-- report-evidence (unduhan tetap via createSignedUrl).
--
-- Aturan akses SELECT final setelah migrasi:
--   1. Siswa pemilik laporan             -> boleh (tidak berubah).
--   2. Guru, laporan BELUM diklaim       -> boleh (PERILAKU BARU).
--   3. Guru yang ditugaskan              -> boleh (tidak berubah).
--   4. Guru lain SETELAH laporan diklaim -> TIDAK boleh (tetap tertutup).
--   5. Siswa lain / authenticated non-teacher / anon -> TIDAK boleh.
--
-- TIDAK diubah:
--   - Policy INSERT/DELETE pada report_evidence dan storage.objects
--     (tetap hanya siswa pemilik laporan).
--   - Bucket tetap privat (public = false), unduhan via signed URL.
--   - ACL kolom (uploaded_by tetap tidak terekspos ke klien).
--
-- Pemeriksaan role teacher memakai public.current_user_role() yang sudah
-- berlaku di project (STABLE SECURITY DEFINER, membaca profiles.role dari
-- auth.uid()) - sama seperti policy pada reports dan report_messages.
-- Konsistensi dengan reports_select_participants: guru hanya melihat
-- laporan belum diklaim atau yang ditugaskan ke dirinya, sehingga bukti
-- mengikuti visibilitas laporannya.
--
-- Idempotent: drop policy if exists lalu create ulang dengan definisi baru.
-- Hanya mengubah dua policy SELECT yang diminta admin.
--
-- Hasil verifikasi probe per-peran (simulasi auth per role, lihat laporan):
--   T1 siswa pemilik, belum diklaim    -> metadata terlihat, objek terlihat
--   T2 guru, belum diklaim             -> metadata terlihat, objek terlihat (BARU)
--   T3 siswa lain, belum diklaim       -> tersembunyi (0 baris)
--   T4 anon                            -> ditolak
--   T5 guru ditugaskan (setelah klaim) -> metadata terlihat, objek terlihat
--   T6 guru lain (setelah klaim)       -> tersembunyi (0 baris)
--   T7 siswa pemilik (setelah klaim)   -> metadata terlihat, objek terlihat
--   T8 guru INSERT/DELETE bukti        -> tetap DITOLAK
-- ============================================================

-- 1) public.report_evidence: SELECT metadata bukti
drop policy if exists report_evidence_select_participants on public.report_evidence;
create policy report_evidence_select_participants
on public.report_evidence for select to authenticated
using (
  exists (
    select 1 from public.reports r
    where r.id = report_evidence.report_id
      and (
        r.student_id = auth.uid()
        or (
          public.current_user_role() = 'teacher'::public.user_role
          and (r.assigned_teacher_id is null or r.assigned_teacher_id = auth.uid())
        )
      )
  )
);

-- 2) storage.objects (bucket report-evidence): SELECT isi file
drop policy if exists report_evidence_select_participants on storage.objects;
create policy report_evidence_select_participants
on storage.objects for select to authenticated
using (
  bucket_id = 'report-evidence'
  and exists (
    select 1 from public.reports r
    where r.id::text = (storage.foldername(name))[1]
      and (
        r.student_id = auth.uid()
        or (
          public.current_user_role() = 'teacher'::public.user_role
          and (r.assigned_teacher_id is null or r.assigned_teacher_id = auth.uid())
        )
      )
  )
);
