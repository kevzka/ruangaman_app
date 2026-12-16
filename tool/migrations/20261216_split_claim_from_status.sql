-- =============================================================================
-- 20261216_split_claim_from_status.sql
-- Migrasi: memisahkan status "claim" dari kolom `status` (keputusan admin).
--
-- STATUS: SUDAH DIEKSEKUSI ke produksi (project jequgiqgsuolzencmqfy) pada
-- 2026-12-16 via Supabase MCP. File ini adalah REKAMAN definisi final yang
-- benar-benar berlaku di database — bukan migrasi yang masih menunggu jalan.
-- Jangan dijalankan ulang; ALTER TYPE tidak bisa diulang setelah enum
-- dipangkas. Dipakai sebagai referensi saat audit atau rebuild environment.
--
-- Model baru (keputusan admin):
--   status     : HANYA 3 nilai — open | in_progress | resolved.
--   is_claimed : boolean; true berarti sudah diklaim guru, FALSE berarti
--                belum diklaim (berlaku untuk tiket form maupun chat).
--   Klaim TIDAK mengubah `status`. Klaim terjadi lewat RPC
--   `teacher_reply_and_claim` (mengisi assigned_teacher_id + claimed_at;
--   trigger menurunkan is_claimed=true secara otomatis).
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1) Enum `report_status` dipangkas dari 5 nilai (open, claimed, in_progress,
--    resolved, closed) menjadi 3 nilai. Data uji yang statusnya 'claimed'
--    dikonversi menjadi 'open' + is_claimed=true (tanpa dihapus).
--    Urutan eksekusi saat itu (semua langkah wajib, urutan tidak boleh dibalik):
--      a. DROP index parsial yang memakai konstanta enum lama.
--      b. DROP constraint `reports_claim_shape` versi lama.
--      c. DROP kedua fungsi RPC (agar tidak mengunci tipe enum).
--      d. Konversi data: status 'claimed' -> 'open' (dengan is_claimed=true),
--         'closed' -> 'resolved' (tidak ada baris 'closed' saat itu).
--      e. Buat ulang enum + kolom, lalu objek di bawah.
-- -----------------------------------------------------------------------------

-- Kolom claim baru ------------------------------------------------------------
ALTER TABLE public.reports
  ADD COLUMN IF NOT EXISTS is_claimed boolean NOT NULL DEFAULT false;

-- Trigger sinkronisasi: is_claimed SELALU diturunkan dari assigned_teacher_id,
-- sehingga tidak mungkin selisih. ------------------------------------------------
CREATE OR REPLACE FUNCTION public.set_report_is_claimed()
RETURNS trigger
LANGUAGE plpgsql
AS $function$
BEGIN
  NEW.is_claimed := (NEW.assigned_teacher_id IS NOT NULL);
  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS reports_set_is_claimed ON public.reports;
CREATE TRIGGER reports_set_is_claimed
  BEFORE INSERT OR UPDATE ON public.reports
  FOR EACH ROW EXECUTE FUNCTION set_report_is_claimed();

-- Constraint bentuk klaim (tri-state konsisten) --------------------------------
ALTER TABLE public.reports DROP CONSTRAINT IF EXISTS reports_claim_shape;
ALTER TABLE public.reports ADD CONSTRAINT reports_claim_shape
  CHECK (
    (assigned_teacher_id IS NULL AND claimed_at IS NULL AND is_claimed = false)
    OR
    (assigned_teacher_id IS NOT NULL AND claimed_at IS NOT NULL AND is_claimed = true)
  );

-- Index parsial antrean dibuat ulang setelah swap enum -------------------------
CREATE INDEX IF NOT EXISTS reports_open_queue_idx
  ON public.reports (created_at DESC)
  WHERE status = 'open'::report_status AND assigned_teacher_id IS NULL;

-- -----------------------------------------------------------------------------
-- 2) RPC klaim guru: TIDAK mengubah status; hanya mengisi klaim.
--    Tetap SECURITY DEFINER + row lock FOR UPDATE (race-safe).
--    ACL final: {postgres, authenticated, service_role} — tanpa anon.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.teacher_reply_and_claim(
  p_report_id uuid,
  p_content text,
  p_anonymous boolean DEFAULT false
)
RETURNS public.report_messages
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_role public.user_role;
  v_report public.reports%rowtype;
  v_message public.report_messages%rowtype;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Autentikasi diperlukan';
  END IF;

  SELECT role INTO v_role FROM public.profiles WHERE id = auth.uid();
  IF v_role IS DISTINCT FROM 'teacher' THEN
    RAISE EXCEPTION 'Hanya guru yang dapat membalas dan mengklaim laporan';
  END IF;

  IF p_content IS NULL OR char_length(trim(p_content)) < 1 THEN
    RAISE EXCEPTION 'Pesan tidak boleh kosong';
  END IF;

  SELECT * INTO v_report
  FROM public.reports
  WHERE id = p_report_id
  FOR UPDATE;

  IF v_report.id IS NULL THEN
    RAISE EXCEPTION 'Laporan tidak ditemukan';
  END IF;

  IF v_report.assigned_teacher_id IS NOT NULL
     AND v_report.assigned_teacher_id <> auth.uid() THEN
    RAISE EXCEPTION 'Another teacher already claimed this report';
  END IF;

  IF v_report.assigned_teacher_id IS NULL THEN
    UPDATE public.reports
       SET assigned_teacher_id = auth.uid(),
           claimed_at = now()
     WHERE id = p_report_id;
  END IF;

  INSERT INTO public.report_messages (report_id, sender_id, content, is_teacher_anonymous)
  VALUES (p_report_id, auth.uid(), trim(p_content), COALESCE(p_anonymous, false))
  RETURNING * INTO v_message;

  RETURN v_message;
END;
$function$;

REVOKE EXECUTE ON FUNCTION public.teacher_reply_and_claim(uuid, text, boolean) FROM anon;
GRANT EXECUTE ON FUNCTION public.teacher_reply_and_claim(uuid, text, boolean) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- 3) RPC ubah status: hanya menerima 3 nilai enum (open/in_progress/resolved),
--    mengembalikan baris MASKED (jsonb dari reports_masked) agar identitas
--    asli tidak bocor, dan resolved_at di-COALESCE saat 'resolved'.
--    ACL final: {postgres, authenticated, service_role} — tanpa anon.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.teacher_update_report_status(
  p_report_id uuid,
  p_status public.report_status
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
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
      resolved_at = CASE
        WHEN p_status = 'resolved'::public.report_status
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
$function$;

REVOKE EXECUTE ON FUNCTION public.teacher_update_report_status(uuid, public.report_status) FROM anon;
GRANT EXECUTE ON FUNCTION public.teacher_update_report_status(uuid, public.report_status) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- 4) View bermasking: tetap sumber baca frontend; kini juga mengekspos
--    `origin` dan `is_claimed` tanpa mengubah aturan masking identitas.
--    Masking: student_id -> NULL utk guru saat anonim; assigned_teacher_id
--    hanya terlihat oleh guru pemilik klaim; nama lewat fungsi masked_*.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW public.reports_masked AS
SELECT r.id,
    r.ticket_code,
    r.title,
    r.description,
    r.category,
    r.origin,
    r.is_student_anonymous,
    r.status,
    r.created_at,
    r.updated_at,
    r.claimed_at,
    r.resolved_at,
    r.last_message_at,
    r.last_message_preview,
    CASE
        WHEN r.is_student_anonymous AND current_user_role() = 'teacher'::user_role THEN NULL::uuid
        ELSE r.student_id
    END AS student_id,
    masked_student_name(r.student_id, r.is_student_anonymous) AS student_name,
    CASE
        WHEN r.assigned_teacher_id IS NULL THEN NULL::uuid
        WHEN r.assigned_teacher_id = auth.uid() THEN r.assigned_teacher_id
        ELSE NULL::uuid
    END AS assigned_teacher_id,
    masked_teacher_name(r.assigned_teacher_id, COALESCE((
        SELECT m.is_teacher_anonymous
        FROM report_messages m
        WHERE m.report_id = r.id AND m.sender_id = r.assigned_teacher_id
        ORDER BY m.created_at DESC
        LIMIT 1
    ), false)) AS teacher_name,
    r.is_claimed
FROM reports r;

-- -----------------------------------------------------------------------------
-- 5) RLS tidak berubah secara semantik: policy tetap memakai
--    assigned_teacher_id (bukan status) untuk klaim, jadi perilaku
--    "guru hanya lihat antrean open yang belum diklaim / miliknya sendiri"
--    tetap sama. Konversi data saat migrasi tidak menyentuh policy.
-- -----------------------------------------------------------------------------
