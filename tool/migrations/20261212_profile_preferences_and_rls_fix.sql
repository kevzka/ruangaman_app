-- RuangAman / antiBully
-- Migrasi: preferensi profil (Student "Profil Saya") + perbaikan RLS `profiles`
--
-- CARA JALAN: buka Supabase Dashboard -> SQL Editor -> New query -> tempel file ini -> Run.
--
-- ------------------------------------------------------------------
-- BAGIAN 1 (UTAMA)
-- Menambah kolom preferensi pada `profiles`:
--   - anonymous_mode        : default ON, mengikuti prototype Figma
--   - notifications_enabled : default OFF
--   - class_name            : opsional (Figma menampilkan baris "Kelas")
--   - account_status        : 'active' | 'inactive' | 'suspended'
-- ------------------------------------------------------------------

alter table public.profiles
  add column if not exists anonymous_mode boolean not null default true,
  add column if not exists notifications_enabled boolean not null default false,
  add column if not exists class_name text,
  add column if not exists account_status text not null default 'active';

alter table public.profiles
  drop constraint if exists profiles_account_status_check;
alter table public.profiles
  add constraint profiles_account_status_check
  check (account_status in ('active', 'inactive', 'suspended'));

-- ------------------------------------------------------------------
-- BAGIAN 2 (KEAMANAN - WAJIB) - privilege escalation pada `profiles`
--
-- TEMUAN (terverifikasi nyata pada akun siswa dummy):
--     PATCH profiles?id=eq.<uid> {"role":"teacher"}  -> 200 OK
--     PATCH profiles?id=eq.<uid> {"is_active":false} -> 200 OK
-- Efek terverifikasi: siswa yang menyamar jadi guru bisa membaca laporan
-- siswa LAIN yang seharusnya tidak terlihatnya, lewat `reports_masked`.
--
-- Perbaikan memakai trigger BEFORE UPDATE sebagai guard, bukan policy
-- dengan subquery ke tabel yang sama (meng risking infinite recursion
-- pada policy RLS).
--
-- Guard hanya aktif untuk caller terautentikasi (auth.uid() IS NOT NULL).
-- Operation via service_role / postgres owner tidak punya auth.uid(),
-- sehingga jalur admin tetap bisa mengubah role dan status.
-- ------------------------------------------------------------------

create or replace function public.guard_profile_privileged_columns()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := (select auth.uid());
begin
  if v_uid is null then
    -- service role / postgres: lewati guard.
    return new;
  end if;

  if new.id <> v_uid then
    raise exception 'Hanya boleh mengubah profil sendiri';
  end if;

  if new.role is distinct from old.role then
    raise exception 'Kolom role tidak boleh diubah oleh klien';
  end if;

  if new.is_active is distinct from old.is_active then
    raise exception 'Kolom is_active tidak boleh diubah oleh klien';
  end if;

  if new.anonymous_alias is distinct from old.anonymous_alias then
    raise exception 'Kolom anonymous_alias tidak boleh diubah oleh klien';
  end if;

  if new.email is distinct from old.email then
    raise exception 'Kolom email tidak boleh diubah oleh klien';
  end if;

  if new.created_at is distinct from old.created_at then
    raise exception 'Kolom created_at tidak boleh diubah oleh klien';
  end if;

  return new;
end;
$$;

drop trigger if exists trg_guard_profile_privileged_columns on public.profiles;
create trigger trg_guard_profile_privileged_columns
before update on public.profiles
for each row
execute function public.guard_profile_privileged_columns();

-- ------------------------------------------------------------------
-- BAGIAN 3 (TERAPI) - RPC untuk menyimpan preferensi profil.
-- SECURITY DEFINER, hanya mengubah baris milik caller sendiri.
-- Signature dibuat agar tidak bentrok bila versi lama sudah ada.
-- ------------------------------------------------------------------

create or replace function public.update_my_profile_preferences(
  p_anonymous_mode boolean default null,
  p_notifications_enabled boolean default null,
  p_class_name text default null
)
returns public.profiles
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := (select auth.uid());
  v_row public.profiles;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  update public.profiles
  set anonymous_mode = coalesce(p_anonymous_mode, anonymous_mode),
      notifications_enabled = coalesce(p_notifications_enabled, notifications_enabled),
      class_name = coalesce(nullif(trim(p_class_name), ''), class_name),
      updated_at = now()
  where id = v_uid
  returning * into v_row;

  if v_row.id is null then
    raise exception 'Profile not found';
  end if;

  return v_row;
end;
$$;

revoke all on function public.update_my_profile_preferences(boolean, boolean, text) from public;
grant execute on function public.update_my_profile_preferences(boolean, boolean, text) to authenticated;

-- ------------------------------------------------------------------
-- BAGIAN 4 (TERAPI) - account_status ikut terisi dari is_active agar
-- "Status Akun" di UI tidak hardcoded "Aktif".
-- ------------------------------------------------------------------

create or replace function public.sync_profile_account_status()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.is_active = false and new.account_status = 'active' then
    new.account_status := 'inactive';
  elsif new.is_active = true and new.account_status = 'inactive' then
    new.account_status := 'active';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_sync_profile_account_status on public.profiles;
create trigger trg_sync_profile_account_status
before update on public.profiles
for each row
execute function public.sync_profile_account_status();
