-- RuangAman / antiBully — migrasi tertahan (menunggu persetujuan admin)
-- Project: jequgiqgsuolzencmqfy
-- Semua objek dibuat dengan IF NOT EXISTS / CREATE OR REPLACE agar idempoten.

-- ============================================================================
-- 1) Catatan internal guru (G4) — kolom persisten
-- ============================================================================
ALTER TABLE public.reports
  ADD COLUMN IF NOT EXISTS internal_note text;

-- ============================================================================
-- 2) Trigger otomatis isi resolved_at saat status -> resolved
-- ============================================================================
CREATE OR REPLACE FUNCTION public.set_report_resolved_at()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  IF NEW.status = 'resolved' AND NEW.resolved_at IS NULL THEN
    NEW.resolved_at = now();
  ELSIF NEW.status <> 'resolved' THEN
    NEW.resolved_at = NULL;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_reports_resolved_at ON public.reports;
CREATE TRIGGER trg_reports_resolved_at
  BEFORE UPDATE OF status ON public.reports
  FOR EACH ROW EXECUTE FUNCTION public.set_report_resolved_at();

-- ============================================================================
-- 3) Tabel histori perubahan status (timeline "Laporan Saya" / S4 / G4)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.report_status_history (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  report_id   uuid NOT NULL REFERENCES public.reports(id) ON DELETE CASCADE,
  old_status  public.report_status,
  new_status  public.report_status NOT NULL,
  changed_by  uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  changed_at  timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_report_status_history_report
  ON public.report_status_history(report_id, changed_at DESC);

ALTER TABLE public.report_status_history ENABLE ROW LEVEL SECURITY;

-- Siswa boleh baca histori milik sendiri; guru boleh baca histori laporan yang
-- sudah diklaimnya (atau yang belum diklaim = antrean).
DROP POLICY IF EXISTS report_status_history_select_participants ON public.report_status_history;
CREATE POLICY report_status_history_select_participants
  ON public.report_status_history FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.reports r
      WHERE r.id = report_status_history.report_id
        AND (
          r.student_id = (SELECT auth.uid())
          OR (
            (SELECT current_user_role()) = 'teacher'::user_role
            AND (r.assigned_teacher_id IS NULL OR r.assigned_teacher_id = (SELECT auth.uid()))
          )
        )
    )
  );

-- Otomatis catat histori setiap kali status berubah (dipanggil dari RPC status).
CREATE OR REPLACE FUNCTION public.log_report_status_change()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  IF NEW.status IS DISTINCT FROM OLD.status THEN
    INSERT INTO public.report_status_history (report_id, old_status, new_status, changed_by)
    VALUES (NEW.id, OLD.status, NEW.status, (SELECT auth.uid()));
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_reports_status_history ON public.reports;
CREATE TRIGGER trg_reports_status_history
  AFTER UPDATE OF status ON public.reports
  FOR EACH ROW EXECUTE FUNCTION public.log_report_status_change();

-- Backfill histori untuk laporan yang sudah ada (tidak Destination ganda).
INSERT INTO public.report_status_history (report_id, old_status, new_status, changed_by, changed_at)
SELECT r.id, NULL, r.status, r.assigned_teacher_id, COALESCE(r.claimed_at, r.created_at)
FROM public.reports r
WHERE NOT EXISTS (
  SELECT 1 FROM public.report_status_history h WHERE h.report_id = r.id
);

-- View masked untuk histori status (frontend tidak boleh baca tabel langsung).
DROP VIEW IF EXISTS public.report_status_history_masked;
CREATE VIEW public.report_status_history_masked
WITH (security_invoker = true) AS
SELECT
  h.id,
  h.report_id,
  h.old_status,
  h.new_status,
  h.changed_at,
  CASE
    WHEN h.changed_by IS NULL THEN NULL
    WHEN (SELECT current_user_role()) = 'teacher'::user_role THEN h.changed_by
    ELSE NULL
  END AS changed_by
FROM public.report_status_history h
WHERE EXISTS (
  SELECT 1 FROM public.reports r
  WHERE r.id = h.report_id
    AND (
      r.student_id = (SELECT auth.uid())
      OR (
        (SELECT current_user_role()) = 'teacher'::user_role
        AND (r.assigned_teacher_id IS NULL OR r.assigned_teacher_id = (SELECT auth.uid()))
      )
    )
);

-- ============================================================================
-- 4) Bucket Storage report-evidence + policy
-- ============================================================================
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'report-evidence', 'report-evidence', false, 5242880,
  ARRAY['image/jpeg','image/png','image/webp','application/pdf']
)
ON CONFLICT (id) DO UPDATE
  SET public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- Siswa: upload bukti ke folder report/<report_id>/ dan read file milik sendiri.
DROP POLICY IF EXISTS report_evidence_insert_own ON storage.objects;
CREATE POLICY report_evidence_insert_own
  ON storage.objects FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'report-evidence'
    AND (SELECT auth.uid()) IS NOT NULL
    AND (storage.foldername(name))[1] = 'report'
    AND EXISTS (
      SELECT 1 FROM public.reports r
      WHERE r.id::text = (storage.foldername(name))[2]
        AND r.student_id = (SELECT auth.uid())
    )
  );

DROP POLICY IF EXISTS report_evidence_select_participants ON storage.objects;
CREATE POLICY report_evidence_select_participants
  ON storage.objects FOR SELECT TO authenticated
  USING (
    bucket_id = 'report-evidence'
    AND EXISTS (
      SELECT 1 FROM public.reports r
      WHERE r.id::text = (storage.foldername(name))[2]
        AND (
          r.student_id = (SELECT auth.uid())
          OR (
            (SELECT current_user_role()) = 'teacher'::user_role
            AND (r.assigned_teacher_id IS NULL OR r.assigned_teacher_id = (SELECT auth.uid()))
          )
        )
    )
  );
