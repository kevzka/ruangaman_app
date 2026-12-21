-- Persist each student's read cursor for every report conversation.

create table if not exists public.student_thread_reads (
  student_id uuid not null references auth.users (id) on delete cascade,
  report_id uuid not null references public.reports (id) on delete cascade,
  last_read_message_id uuid not null,
  last_read_at timestamptz not null,
  updated_at timestamptz not null default now(),
  primary key (student_id, report_id)
);

alter table public.student_thread_reads enable row level security;

drop policy if exists student_thread_reads_select_own
  on public.student_thread_reads;
create policy student_thread_reads_select_own
on public.student_thread_reads for select to authenticated
using (
  student_id = (select auth.uid())
  and (select public.current_user_role()) = 'student'::public.user_role
);

revoke all on public.student_thread_reads from anon, authenticated;
grant select on public.student_thread_reads to authenticated;
grant all on public.student_thread_reads to service_role;
grant all on public.student_thread_reads to postgres;

create or replace function public.student_mark_thread_read(
  p_report_id uuid,
  p_message_id uuid
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_student_id uuid := (select auth.uid());
  v_report_student_id uuid;
  v_read_at timestamptz;
begin
  if v_student_id is null then
    raise exception 'Autentikasi diperlukan';
  end if;

  if (select public.current_user_role())
     is distinct from 'student'::public.user_role then
    raise exception 'Hanya siswa yang dapat menandai pesan sudah dibaca';
  end if;

  select r.student_id
  into v_report_student_id
  from public.reports as r
  where r.id = p_report_id;

  if not found or v_report_student_id <> v_student_id then
    raise exception 'Laporan tidak ditemukan';
  end if;

  select m.created_at
  into v_read_at
  from public.report_messages as m
  where m.id = p_message_id
    and m.report_id = p_report_id;

  if not found then
    raise exception 'Pesan tidak ditemukan pada laporan ini';
  end if;

  insert into public.student_thread_reads as current_read (
    student_id,
    report_id,
    last_read_message_id,
    last_read_at,
    updated_at
  )
  values (
    v_student_id,
    p_report_id,
    p_message_id,
    v_read_at,
    now()
  )
  on conflict (student_id, report_id) do update
  set last_read_message_id = excluded.last_read_message_id,
      last_read_at = excluded.last_read_at,
      updated_at = now()
  where (
    current_read.last_read_at,
    current_read.last_read_message_id
  ) <= (excluded.last_read_at, excluded.last_read_message_id);
end;
$$;

revoke all on function public.student_mark_thread_read(uuid, uuid)
  from public, anon;
grant execute on function public.student_mark_thread_read(uuid, uuid)
  to authenticated;

create or replace function public.student_unread_report_ids()
returns table (report_id uuid)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  v_student_id uuid := (select auth.uid());
begin
  if v_student_id is null then
    raise exception 'Autentikasi diperlukan';
  end if;

  if (select public.current_user_role())
     is distinct from 'student'::public.user_role then
    raise exception 'Hanya siswa yang dapat membaca status percakapan';
  end if;

  return query
  select distinct r.id
  from public.reports as r
  join public.report_messages as message
    on message.report_id = r.id
  join public.profiles as sender_profile
    on sender_profile.id = message.sender_id
   and sender_profile.role = 'teacher'::public.user_role
  left join public.student_thread_reads as read_cursor
    on read_cursor.report_id = r.id
   and read_cursor.student_id = v_student_id
  left join public.report_messages as cursor_message
    on cursor_message.id = read_cursor.last_read_message_id
   and cursor_message.report_id = r.id
  where r.student_id = v_student_id
    and (
      read_cursor.last_read_message_id is null
      or cursor_message.id is null
      or (message.created_at, message.id)
         > (cursor_message.created_at, cursor_message.id)
    );
end;
$$;

revoke all on function public.student_unread_report_ids()
  from public, anon;
grant execute on function public.student_unread_report_ids()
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
      and tablename = 'student_thread_reads'
  ) then
    alter publication supabase_realtime
      add table public.student_thread_reads;
  end if;
end;
$$;
