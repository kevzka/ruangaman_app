-- SUDAH DIJALANKAN via apply_migration: replace_teacher_update_report_status
-- Perbedaan terhadap draft awal file ini:
--   1. Pesan error memakai Bahasa Indonesia (kecuali "Another teacher already
--      claimed this report" yang memang dipetakan di Flutter).
--   2. GRANT EXECUTE ke service_role (ACL lama juga memberi akses service_role).
--   3. resolved_at dipertahankan (COALESCE) saat status kembali di-resolve,
--      dan 'closed' ikut dianggap selesai.
--   4. Masking: nilai balik diambil dari reports_masked, bukan tabel reports,
--      sehingga student_id asli tidak pernah masuk payload ke guru.
--
-- Perilaku kunci:
--   - Status selain "open" mengklaim laporan yang belum ada gurunya.
--   - Status "open" melepas klaim agar laporan kembali ke antrean.
--   - Klaim race-safe lewat SELECT ... FOR UPDATE.
--
-- Perbaikan yang dibawa versi ini:
--   - Fungsi lama memakai "IS DISTINCT FROM auth.uid()" sehingga laporan yang
--     BELUM diklaim (assigned_teacher_id IS NULL) selalu ditolak dengan pesan
--     "Another teacher already claimed this report" -> guru tidak bisa ubah
--     status tiket dari antrean G3.
--   - Fungsi lama mengembalikan baris tabel reports apa adanya sehingga
--     student_id asli bocor ke perangkat guru untuk tiket anonim.

DROP FUNCTION IF EXISTS public.teacher_update_report_status(uuid, text);

DROP FUNCTION IF EXISTS public.teacher_update_report_status(
  uuid,
  public.report_status
);

CREATE FUNCTION public.teacher_update_report_status(
  p_report_id uuid,
  p_status public.report_status
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_uid uuid := (SELECT auth.uid());
  v_assigned_teacher_id uuid;
  v_report jsonb;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Autentikasi diperlukan';
  END IF;

  IF (SELECT current_user_role()) IS DISTINCT FROM 'teacher'::user_role THEN
    RAISE EXCEPTION 'Hanya guru yang dapat mengubah status laporan';
  END IF;

  SELECT r.assigned_teacher_id
  INTO v_assigned_teacher_id
  FROM public.reports AS r
  WHERE r.id = p_report_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Laporan tidak ditemukan';
  END IF;

  IF v_assigned_teacher_id IS NOT NULL
     AND v_assigned_teacher_id <> v_uid THEN
    RAISE EXCEPTION 'Another teacher already claimed this report';
  END IF;

  UPDATE public.reports AS r
  SET status = p_status,
      assigned_teacher_id = CASE
        WHEN p_status = 'open'::public.report_status THEN NULL
        ELSE v_uid
      END,
      claimed_at = CASE
        WHEN p_status = 'open'::public.report_status THEN NULL
        ELSE COALESCE(r.claimed_at, now())
      END,
      resolved_at = CASE
        WHEN p_status IN ('resolved'::public.report_status, 'closed'::public.report_status)
          THEN COALESCE(r.resolved_at, now())
        ELSE NULL
      END,
      updated_at = now()
  WHERE r.id = p_report_id;

  SELECT to_jsonb(rm)
  INTO v_report
  FROM public.reports_masked AS rm
  WHERE rm.id = p_report_id;

  IF v_report IS NULL THEN
    RAISE EXCEPTION 'Laporan tidak tersedia';
  END IF;

  RETURN v_report;
END;
$$;

REVOKE ALL ON FUNCTION public.teacher_update_report_status(
  uuid,
  public.report_status
) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION public.teacher_update_report_status(
  uuid,
  public.report_status
) TO authenticated;

GRANT EXECUTE ON FUNCTION public.teacher_update_report_status(
  uuid,
  public.report_status
) TO service_role;
