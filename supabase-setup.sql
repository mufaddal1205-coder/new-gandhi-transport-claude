-- NEW GANDHI TRANSPORT: run this whole file once in Supabase > SQL Editor > New query > Run

create table profiles(id uuid primary key references auth.users on delete cascade, name text, role text check(role in('admin','office')) not null, office text);
create sequence rashid_seq start 1001;
create table bookings(
  id text primary key default 'NGT-'||nextval('rashid_seq'),
  office text not null, date date not null default current_date,
  sender text, smob text, receiver text, rmob text, dest text, goods text,
  qty int, weight numeric, freight numeric, status int not null default 0,
  truck text, x boolean not null default false, hist jsonb not null default '[]',
  created_at timestamptz not null default now());
create table trucks(id text primary key, no text, driver text, office text, status text default 'Loading', created_at timestamptz default now());
create table enquiries(id bigserial primary key, name text, mobile text, dest text, goods text, created_at timestamptz default now());

create function is_admin() returns boolean language sql security definer stable set search_path=public as $$ select exists(select 1 from profiles where id=auth.uid() and role='admin') $$;
create function my_office() returns text language sql security definer stable set search_path=public as $$ select office from profiles where id=auth.uid() $$;

alter table profiles enable row level security;
alter table bookings enable row level security;
alter table trucks enable row level security;
alter table enquiries enable row level security;

create policy "own profile" on profiles for select using (id=auth.uid());
create policy "bookings read" on bookings for select using (is_admin() or office=my_office());
create policy "bookings add" on bookings for insert with check (is_admin() or office=my_office());
create policy "bookings edit" on bookings for update using (is_admin() or office=my_office()) with check (is_admin() or office=my_office());
create policy "trucks read" on trucks for select using (is_admin() or office=my_office());
create policy "trucks add" on trucks for insert with check (is_admin() or office=my_office());
create policy "trucks edit" on trucks for update using (is_admin() or office=my_office()) with check (is_admin() or office=my_office());
create policy "anyone can send enquiry" on enquiries for insert to anon, authenticated with check (true);
create policy "admin reads enquiries" on enquiries for select using (is_admin());

-- Public tracking: returns only masked, non-private details for ONE Rashid number
create function track_shipment(p_id text) returns json language sql security definer stable set search_path=public as $$
  select json_build_object('id',id,'office',office,'date',date,'dest',dest,'goods',goods,'qty',qty,'status',status,
    'sender',left(sender,1)||'***','receiver',left(receiver,1)||'***',
    'hist',(select coalesce(json_agg(json_build_object('s',h->>'s','t',h->>'t')),'[]'::json) from jsonb_array_elements(hist) h))
  from bookings where id=upper(trim(p_id)) and not x $$;
grant execute on function track_shipment(text) to anon, authenticated;

alter publication supabase_realtime add table bookings, trucks;

-- STEP 2 (after creating users in Authentication > Users): give each user a role. Replace the emails, then run.
-- insert into profiles(id,name,role,office) select id,'Owner','admin',null from auth.users where email='owner@example.com';
-- insert into profiles(id,name,role,office) select id,'Ahmedabad Main staff','office','Ahmedabad Main' from auth.users where email='ahmedabad@example.com';
-- insert into profiles(id,name,role,office) select id,'Sarkhej staff','office','Sarkhej' from auth.users where email='sarkhej@example.com';
-- insert into profiles(id,name,role,office) select id,'Aslali staff','office','Aslali' from auth.users where email='aslali@example.com';
