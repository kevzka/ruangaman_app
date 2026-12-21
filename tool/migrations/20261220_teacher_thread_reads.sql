-- Persist teacher read cursors per conversation so unread status means
-- messages the current teacher has not opened, not messages they have not
-- replied to.

create table if not exists public.teacher_thread_reads (
  teacher_id uuid not null references auth.users (id) on delete cascade,
  report_id uuid not null references public.reports (id) on delete cascade,
  last_read_message_id uuid not null,
  last_read_at timestamptz not null,
  updated_at timestamptz not null default now(),
  primary key (teacher_id, report_id)
);

alter table public.teacher_thread_reads enable row level security;

drop policy if exists teacher_thread_reads_select_own
  on public.teacher_thread_reads;
create policy teacher_thread_reads_select_own
on public.teacher_thread_reads for select to authenticated
using (
  teacher_id = (select auth.uid())
  and (select public.current_user_role()) = 'teacher'::public.user_role
);

revoke all on public.teacher_thread_reads from anon, authenticated;
grant select on public.teacher_thread_reads to authenticated;
grant all on public.teacher_thread_reads to service_role;
grant all on public.teacher_thread_reads to postgres;

create or replace function public.teacher_mark_thread_read(
  p_report_id uuid,
  p_message_id uuid
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_teacher_id uuid := (select auth.uid());
  v_assigned_teacher_id uuid;
  v_read_at timestamptz;
begin
  if v_teacher_id is null then
    raise exception 'Autentikasi diperlukan';
  end if;

  if (select public.current_user_role())
     is distinct from 'teacher'::public.user_role then
    raise exception 'Hanya guru yang dapat menandai pesan sudah dibaca';
  end if;

  select r.assigned_teacher_id
  into v_assigned_teacher_id
  from public.reports as r
  where r.id = p_report_id;

  if not found then
    raise exception 'Laporan tidak ditemukan';
  end if;

  if v_assigned_teacher_id is not null
     and v_assigned_teacher_id <> v_teacher_id then
    raise exception 'Laporan sudah ditangani guru lain';
  end if;

  select m.created_at
  into v_read_at
  from public.report_messages as m
  where m.id = p_message_id
    and m.report_id = p_report_id;

  if not found then
    raise exception 'Pesan tidak ditemukan pada laporan ini';
  end if;

  insert into public.teacher_thread_reads as current_read (
    teacher_id,
    report_id,
    last_read_message_id,
    last_read_at,
    updated_at
  )
  values (
    v_teacher_id,
    p_report_id,
    p_message_id,
    v_read_at,
    now()
  )
  on conflict (teacher_id, report_id) do update
  set last_read_message_id = excluded.last_read_message_id,
      last_read_at = excluded.last_read_at,
      updated_at = now()
  where (
    current_read.last_read_at,
    current_read.last_read_message_id
  ) <= (excluded.last_read_at, excluded.last_read_message_id);
end;
$$;

revoke all on function public.teacher_mark_thread_read(uuid, uuid)
  from public, anon;
grant execute on function public.teacher_mark_thread_read(uuid, uuid)
  to authenticated;

do $$
begin
  if exists (
    select 1 from pg_publication where pubname = 'supabase_realtime'
  ) and not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'teacher_thread_reads'
  ) then
    alter publication supabase_realtime
      add table public.teacher_thread_reads;
  end if;
end;
$$;
