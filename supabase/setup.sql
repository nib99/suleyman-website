-- SUSE / SULEYMAN : Supabase setup. Run the whole file in Dashboard > SQL Editor.
-- Safe to run again: it never drops tables or content.
begin;

-- 1. Owner allow-list (rows are added by you in the SQL Editor only)
create table if not exists public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

-- Owner = signed in AND allow-listed AND (if MFA is enrolled) verified with MFA.
create or replace function public.is_owner()
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.admin_users a where a.user_id = auth.uid())
     and ( coalesce(auth.jwt() ->> 'aal', 'aal1') = 'aal2'
           or not exists (select 1 from auth.mfa_factors f
                          where f.user_id = auth.uid() and f.status = 'verified') );
$$;
revoke all on function public.is_owner() from public;
grant execute on function public.is_owner() to anon, authenticated;

-- 2. Content tables
create table if not exists public.owner_profile (
  id int primary key default 1 check (id = 1),
  name text not null check (char_length(name) between 1 and 100),
  phone text not null check (char_length(phone) between 1 and 30),
  email text not null check (char_length(email) between 3 and 150),
  location text not null check (char_length(location) between 1 and 150),
  portrait text not null default '' check (portrait = '' or portrait ~ '^(https://|_assets/)'),
  logo text not null default '' check (logo = '' or logo ~ '^(https://|_assets/)'),
  about_image text not null default '' check (about_image = '' or about_image ~ '^(https://|_assets/)'),
  published boolean not null default true,
  updated_at timestamptz not null default now()
);
create table if not exists public.site_settings (
  id int primary key default 1 check (id = 1),
  video_url text not null default '' check (video_url = '' or video_url ~ '^https://'),
  published boolean not null default true,
  updated_at timestamptz not null default now()
);
create table if not exists public.services (
  id text primary key,
  icon text not null default '✦' check (char_length(icon) <= 8),
  title jsonb not null default '{}'::jsonb check (jsonb_typeof(title) = 'object'),
  body jsonb not null default '{}'::jsonb check (jsonb_typeof(body) = 'object'),
  sort_order int not null default 0,
  published boolean not null default false,
  updated_at timestamptz not null default now()
);
create table if not exists public.blog_posts (
  id text primary key,
  post_date date,
  title jsonb not null default '{}'::jsonb check (jsonb_typeof(title) = 'object'),
  body jsonb not null default '{}'::jsonb check (jsonb_typeof(body) = 'object'),
  sort_order int not null default 0,
  published boolean not null default false,
  updated_at timestamptz not null default now()
);
create table if not exists public.gallery_items (
  id text primary key,
  src text not null check (src ~ '^(https://|_assets/)'),
  caption text not null default '' check (char_length(caption) <= 120),
  category text not null default '' check (char_length(category) <= 60),
  sort_order int not null default 0,
  published boolean not null default false,
  updated_at timestamptz not null default now()
);
create table if not exists public.social_links (
  platform text primary key check (platform in ('Facebook','Telegram','WhatsApp','Instagram','YouTube','LinkedIn','TikTok')),
  url text not null default '' check (url = '' or url ~ '^https://'),
  published boolean not null default true,
  updated_at timestamptz not null default now()
);
create table if not exists public.translations (
  lang text primary key check (lang in ('en','om','am','ti','so','ar')),
  hero_line text not null default '' check (char_length(hero_line) <= 100),
  hero_name text not null default '' check (char_length(hero_name) <= 100),
  hero_desc text not null default '' check (char_length(hero_desc) <= 500),
  about text not null default '' check (char_length(about) <= 1500),
  published boolean not null default true,
  updated_at timestamptz not null default now()
);
create table if not exists public.contact_messages (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(btrim(name)) between 1 and 100),
  phone text not null check (char_length(btrim(phone)) between 1 and 30),
  email text not null default '' check (char_length(email) <= 150),
  service text not null default 'General enquiry' check (char_length(service) <= 60),
  message text not null check (char_length(btrim(message)) between 1 and 2000),
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

-- 3. Row Level Security and least-privilege grants
alter table public.admin_users enable row level security;
revoke all on public.admin_users from anon, authenticated;
-- no policies and no grants: only the SQL Editor / is_owner() can read it.

do $$
declare t text;
begin
  foreach t in array array['owner_profile','site_settings','services','blog_posts','gallery_items','social_links','translations'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant select on public.%I to anon, authenticated', t);
    execute format('grant insert, update, delete on public.%I to authenticated', t);
    execute format('drop policy if exists public_read on public.%I', t);
    execute format('create policy public_read on public.%I for select to anon, authenticated using (published)', t);
    execute format('drop policy if exists owner_all on public.%I', t);
    execute format('create policy owner_all on public.%I for all to authenticated using (public.is_owner()) with check (public.is_owner())', t);
  end loop;
end $$;

alter table public.contact_messages enable row level security;
revoke all on public.contact_messages from anon, authenticated;
grant insert (name, phone, email, service, message) on public.contact_messages to anon, authenticated;
grant select, delete on public.contact_messages to authenticated;
grant update (is_read) on public.contact_messages to authenticated;

drop policy if exists visitor_send on public.contact_messages;
create policy visitor_send on public.contact_messages for insert to anon, authenticated with check (is_read = false);
drop policy if exists owner_read on public.contact_messages;
create policy owner_read on public.contact_messages for select to authenticated using (public.is_owner());
drop policy if exists owner_update on public.contact_messages;
create policy owner_update on public.contact_messages for update to authenticated using (public.is_owner()) with check (public.is_owner());
drop policy if exists owner_delete on public.contact_messages;
create policy owner_delete on public.contact_messages for delete to authenticated using (public.is_owner());

-- Basic flood protection for the public form
create or replace function public.limit_contact_messages()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if (select count(*) from public.contact_messages
      where phone = new.phone and created_at > now() - interval '1 hour') >= 3
     or (select count(*) from public.contact_messages
         where created_at > now() - interval '10 minutes') >= 30 then
    raise exception 'Too many messages. Please try again later.';
  end if;
  return new;
end $$;
revoke all on function public.limit_contact_messages() from public;
drop trigger if exists contact_rate_limit on public.contact_messages;
create trigger contact_rate_limit before insert on public.contact_messages
  for each row execute function public.limit_contact_messages();

-- 4. Storage buckets (size and MIME type are enforced by Supabase Storage)
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('profile-images','profile-images', true,  5242880, array['image/jpeg','image/png','image/webp','image/avif']),
  ('logos',         'logos',          true,  2097152, array['image/jpeg','image/png','image/webp','image/avif']),
  ('about-images',  'about-images',   true,  5242880, array['image/jpeg','image/png','image/webp','image/avif']),
  ('gallery-images','gallery-images', true,  5242880, array['image/jpeg','image/png','image/webp','image/avif']),
  ('site-media',    'site-media',     true, 26214400, array['image/jpeg','image/png','image/webp','image/avif','video/mp4']),
  ('private-media', 'private-media',  false,10485760, array['image/jpeg','image/png','image/webp','image/avif','application/pdf'])
on conflict (id) do update set public = excluded.public,
  file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;

-- 5. Storage policies: only the owner may list, upload, replace or delete.
-- Public buckets still serve a file to anyone who has its exact URL.
drop policy if exists suse_owner_media on storage.objects;
create policy suse_owner_media on storage.objects for all to authenticated
  using (bucket_id in ('profile-images','logos','about-images','gallery-images','site-media','private-media') and public.is_owner())
  with check (bucket_id in ('profile-images','logos','about-images','gallery-images','site-media','private-media') and public.is_owner());

commit;
