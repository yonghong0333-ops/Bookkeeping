-- 進貨：purchase_items 是品項清單，purchase_qty 是每個品項每天的進貨數量。
-- 權限與 entries 相同。（早先的 public.purchases 進貨單資料表已不使用。）
create table if not exists public.purchase_items (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  price numeric not null default 0,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);
create table if not exists public.purchase_qty (
  item_id uuid not null references public.purchase_items(id) on delete cascade,
  entry_date date not null,
  qty numeric not null check (qty > 0),
  price numeric not null default 0,
  updated_at timestamptz not null default now(),
  primary key (item_id, entry_date)
);
create index if not exists purchase_qty_entry_date_idx on public.purchase_qty (entry_date);
do $$
declare t text;
begin
  foreach t in array array['purchase_items','purchase_qty'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
    execute format('drop policy if exists "allowed users full access" on public.%I', t);
    execute format('create policy "allowed users full access" on public.%I for all to authenticated using (public.is_allowed_user()) with check (public.is_allowed_user())', t);
  end loop;
end $$;

-- 品項分類
alter table public.purchase_items add column if not exists category text not null default '其它';

-- 可自行新增／刪除的分類（預設值只需在建表時寫入一次）
create table if not exists public.purchase_cats (
  name text primary key check (name <> '' and name <> '全部類別'),
  sort_order integer not null default 0
);
alter table public.purchase_cats enable row level security;
revoke all on public.purchase_cats from anon, authenticated;
grant select, insert, update, delete on public.purchase_cats to authenticated;
drop policy if exists "allowed users full access" on public.purchase_cats;
create policy "allowed users full access" on public.purchase_cats
  for all to authenticated using (public.is_allowed_user()) with check (public.is_allowed_user());
insert into public.purchase_cats (name, sort_order)
select n, i from unnest(array['其它','油品','輪胎','引擎','電裝','煞車','車體','驅動系統','轉向系統','工資','其它耗材']) with ordinality as t(n, i)
on conflict (name) do nothing;

-- price 是本錢，sale_price 是外售價。
-- 上線時另外把原本填的單價一次性搬到 sale_price（本錢歸零），該步驟不要重跑。
alter table public.purchase_items add column if not exists sale_price numeric not null default 0;
alter table public.purchase_qty add column if not exists sale_price numeric not null default 0;

-- 同一品項同一天可以記多筆（一次性遷移，既有資料保留）
alter table public.purchase_qty add column if not exists id uuid not null default gen_random_uuid();
alter table public.purchase_qty add column if not exists created_at timestamptz not null default now();
alter table public.purchase_qty drop constraint if exists purchase_qty_pkey;
alter table public.purchase_qty add primary key (id);
create index if not exists purchase_qty_item_date_idx on public.purchase_qty (item_id, entry_date);
