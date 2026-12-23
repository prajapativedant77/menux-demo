-- MenuX shared database foundation (Supabase / PostgreSQL)
-- Apply in a NEW Supabase project after reviewing the setup notes.
-- This creates tenant-scoped data and Row Level Security policies.

create extension if not exists pgcrypto;

create table if not exists public.restaurants (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.restaurant_members (
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'staff' check (role in ('owner','manager','staff')),
  created_at timestamptz not null default now(),
  primary key (restaurant_id, user_id)
);

create table if not exists public.dining_tables (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  table_number text not null,
  qr_token uuid not null default gen_random_uuid() unique,
  is_active boolean not null default true,
  unique (restaurant_id, table_number),
  unique (restaurant_id, id)
);

create table if not exists public.menu_categories (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  name text not null,
  sort_order integer not null default 0,
  is_active boolean not null default true,
  unique (restaurant_id, id)
);

create table if not exists public.menu_items (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  category_id uuid references public.menu_categories(id) on delete set null,
  name text not null,
  description text not null default '',
  price_paise integer not null check (price_paise >= 0),
  image_url text,
  is_available boolean not null default true,
  created_at timestamptz not null default now(),
  unique (restaurant_id, id)
);

create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete restrict,
  table_id uuid not null,
  order_number bigint generated always as identity,
  status text not null default 'new'
    check (status in ('new','accepted','preparing','ready','completed','cancelled')),
  customer_note text not null default '',
  total_paise integer not null default 0 check (total_paise >= 0),
  created_at timestamptz not null default now(),
  constraint orders_table_same_restaurant
    foreign key (restaurant_id, table_id)
    references public.dining_tables(restaurant_id, id)
);

create table if not exists public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  restaurant_id uuid not null,
  menu_item_id uuid not null,
  item_name text not null,
  unit_price_paise integer not null check (unit_price_paise >= 0),
  quantity integer not null check (quantity between 1 and 50),
  constraint order_item_order_tenant
    foreign key (restaurant_id, order_id)
    references public.orders(restaurant_id, id) on delete cascade,
  constraint order_item_menu_tenant
    foreign key (restaurant_id, menu_item_id)
    references public.menu_items(restaurant_id, id)
);

create index if not exists idx_menu_items_restaurant on public.menu_items(restaurant_id);
create index if not exists idx_orders_restaurant_created on public.orders(restaurant_id, created_at desc);
create index if not exists idx_order_items_order on public.order_items(order_id);

create or replace function public.is_restaurant_member(target_restaurant uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.restaurant_members rm
    where rm.restaurant_id = target_restaurant
      and rm.user_id = (select auth.uid())
  );
$$;

revoke all on function public.is_restaurant_member(uuid) from public;
grant execute on function public.is_restaurant_member(uuid) to authenticated;

alter table public.restaurants enable row level security;
alter table public.restaurant_members enable row level security;
alter table public.dining_tables enable row level security;
alter table public.menu_categories enable row level security;
alter table public.menu_items enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;

-- Public visitors can read active restaurant menus and active table QR metadata.
create policy "public read active restaurants" on public.restaurants
for select to anon, authenticated using (is_active);

create policy "members read own restaurant" on public.restaurants
for select to authenticated using (public.is_restaurant_member(id));

create policy "members read membership" on public.restaurant_members
for select to authenticated using (user_id = (select auth.uid()) or public.is_restaurant_member(restaurant_id));

create policy "public read active categories" on public.menu_categories
for select to anon, authenticated using (
  is_active and exists (
    select 1 from public.restaurants r
    where r.id = restaurant_id and r.is_active
  )
);

create policy "members manage categories" on public.menu_categories
for all to authenticated
using (public.is_restaurant_member(restaurant_id))
with check (public.is_restaurant_member(restaurant_id));

create policy "public read available menu items" on public.menu_items
for select to anon, authenticated using (
  is_available and exists (
    select 1 from public.restaurants r
    where r.id = restaurant_id and r.is_active
  )
);

create policy "members manage menu items" on public.menu_items
for all to authenticated
using (public.is_restaurant_member(restaurant_id))
with check (public.is_restaurant_member(restaurant_id));

create policy "public read active dining tables" on public.dining_tables
for select to anon, authenticated using (
  is_active and exists (
    select 1 from public.restaurants r
    where r.id = restaurant_id and r.is_active
  )
);

create policy "members manage dining tables" on public.dining_tables
for all to authenticated
using (public.is_restaurant_member(restaurant_id))
with check (public.is_restaurant_member(restaurant_id));

-- Customer order submission is intentionally NOT enabled yet.
-- It needs a server-side function that validates QR token, item availability,
-- quantities and prices, then creates the order atomically. Never trust totals
-- or prices sent by a customer's browser.
create policy "members read restaurant orders" on public.orders
for select to authenticated
using (public.is_restaurant_member(restaurant_id));

create policy "members update restaurant orders" on public.orders
for update to authenticated
using (public.is_restaurant_member(restaurant_id))
with check (public.is_restaurant_member(restaurant_id));

create policy "members read order items" on public.order_items
for select to authenticated
using (public.is_restaurant_member(restaurant_id));

create policy "members manage order items" on public.order_items
for all to authenticated
using (public.is_restaurant_member(restaurant_id))
with check (public.is_restaurant_member(restaurant_id));

-- Do not expose service_role keys in the browser. Keep customer order creation
-- disabled until the validated server-side RPC/Edge Function is implemented.
