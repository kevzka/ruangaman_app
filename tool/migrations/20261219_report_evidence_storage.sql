-- ============================================================
-- Migrasi: report-evidence
-- Tereksekusi di Supabase sebagai migrasi `add_report_evidence_storage`.
-- Disetujui admin ("terapkan solusinya") untuk memperbaiki upload bukti
-- pada form laporan siswa (S2) yang sebelumnya selalu gagal diam-diam
-- (bucket tidak ada + tidak ada policy Storage + metadata tidak disimpan).
--
-- 1. Bucket privat `report-evidence`:
--    - public = false (akses hanya via signed URL).
--    - file_size_limit = 5 MB (5242880 byte).
--    - allowed_mime_types = image/jpeg, image/png, image/webp, application/pdf.
--
-- 2. Policy pada storage.objects (folder pertama WAJIB = reports.id):
--    - INSERT  : hanya siswa pemilik laporan (reports.student_id = auth.uid()).
--    - SELECT  : siswa pemilik + guru yang ditugaskan (assigned_teacher_id).
--    - DELETE  : hanya siswa pemilik.
--    Guru belum ditugaskan / guru lain / anon => tidak bisa apa pun.
--
-- 3. Tabel `public.report_evidence` (metadata bukti agar path tersimpan):
--    - FK report_id -> reports(id) ON DELETE CASCADE.
--    - storage_path unik, file_size 1..5 MB.
--    - uploaded_by diisi trigger `set_report_evidence_uploader` dari
--      auth.uid() => klien tidak dapat mengisi/memalsukan identitas pengunggah.
--    - ACL kolom: klien (authenticated) hanya boleh
--      SELECT (id, report_id, storage_path, file_name, mime_type, file_size,
--      created_at) dan INSERT (report_id, storage_path, file_name, mime_type,
--      file_size) => kolom uploaded_by tidak pernah terekspos ke payload
--      jaringan; anon tidak punya akses sama sekali.
--
-- Hasil verifikasi probe per-peran (semua di-ROLLBACK, data probe bersih):
--   T0 create_report (siswa)                     SUKSES
--   T1 siswa upload folder laporannya sendiri    OK
--   T2 siswa upload folder asing                 DITOLAK
--   T3 siswa membaca objeknya                    terlihat=1
--   T4 siswa insert metadata (tanpa uploaded_by) OK, trigger mengisi uploaded_by
--   T5 guru mengklaim lalu membaca bukti         terlihat=1
--   T6 guru lain (belum ditugaskan) membaca      tersembunyi (0 baris)
--   T7 guru lain menulis metadata                DITOLAK
--   T8 klien membaca kolom uploaded_by           TERSEMBUNYI (permission denied)
--   T9 anon menulis ke bucket                    DITOLAK
-- ============================================================

-- 1) Bucket privat
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('report-evidence', 'report-evidence', false, 5242880,
        array['image/jpeg','image/png','image/webp','application/pdf'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- 2) Policy pada storage.objects
drop policy if exists report_evidence_insert_owner on storage.objects;
drop policy if exists report_evidence_select_participants on storage.objects;
drop policy if exists report_evidence_delete_owner on storage.objects;

create policy report_evidence_insert_owner
on storage.objects for insert to authenticated
with check (
  bucket_id = 'report-evidence'
  and exists (
    select 1 from public.reports r
    where r.id::text = (storage.foldername(name))[1]
      and r.student_id = auth.uid()
  )
);

create policy report_evidence_select_participants
on storage.objects for select to authenticated
using (
  bucket_id = 'report-evidence'
  and exists (
    select 1 from public.reports r
    where r.id::text = (storage.foldername(name))[1]
      and (r.student_id = auth.uid() or r.assigned_teacher_id = auth.uid())
  )
);

create policy report_evidence_delete_owner
on storage.objects for delete to authenticated
using (
  bucket_id = 'report-evidence'
  and exists (
    select 1 from public.reports r
    where r.id::text = (storage.foldername(name))[1]
      and r.student_id = auth.uid()
  )
);

-- 3) Tabel metadata bukti
create table public.report_evidence (
  id uuid primary key default gen_random_uuid(),
  report_id uuid not null references public.reports (id) on delete cascade,
  storage_path text not null unique,
  file_name text not null,
  mime_type text not null,
  file_size bigint not null check (file_size between 1 and 5242880),
  uploaded_by uuid not null,
  created_at timestamptz not null default now()
);

alter table public.report_evidence enable row level security;

create index report_evidence_report_id_idx on public.report_evidence (report_id);

-- Trigger server-side: uploaded_by selalu = pengunggah terautentikasi
create or replace function public.set_report_evidence_uploader()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.uploaded_by := auth.uid();
  if new.uploaded_by is null then
    raise exception 'Uploader tidak terautentikasi';
  end if;
  return new;
end;
$$;

create trigger report_evidence_set_uploader
before insert on public.report_evidence
for each row execute function public.set_report_evidence_uploader();

-- Policy RLS tabel metadata
create policy report_evidence_insert_owner
on public.report_evidence for insert to authenticated
with check (
  exists (
    select 1 from public.reports r
    where r.id = report_evidence.report_id
      and r.student_id = auth.uid()
  )
);

create policy report_evidence_select_participants
on public.report_evidence for select to authenticated
using (
  exists (
    select 1 from public.reports r
    where r.id = report_evidence.report_id
      and (r.student_id = auth.uid() or r.assigned_teacher_id = auth.uid())
  )
);

create policy report_evidence_delete_owner
on public.report_evidence for delete to authenticated
using (
  exists (
    select 1 from public.reports r
    where r.id = report_evidence.report_id
      and r.student_id = auth.uid()
  )
);

-- ACL: identitas uploader tidak terekspos ke klien
revoke all on public.report_evidence from anon, authenticated, service_role;
grant select (id, report_id, storage_path, file_name, mime_type, file_size, created_at)
  on public.report_evidence to authenticated;
grant insert (report_id, storage_path, file_name, mime_type, file_size)
  on public.report_evidence to authenticated;
grant delete on public.report_evidence to authenticated;
grant all on public.report_evidence to service_role;
grant all on public.report_evidence to postgres;
