-- 進貨單：一張單一列，品項放在 items（[{name, qty, price}]）。權限與 entries 相同。
create table if not exists public.purchases (
  id uuid primary key default gen_random_uuid(),
  entry_date date not null,
  supplier text not null default '',
  items jsonb not null default '[]'::jsonb check (jsonb_typeof(items) = 'array'),
  note text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists purchases_entry_date_idx on public.purchases (entry_date);
alter table public.purchases enable row level security;
revoke all on public.purchases from anon, authenticated;
grant select, insert, update, delete on public.purchases to authenticated;
drop policy if exists "allowed users full access" on public.purchases;
create policy "allowed users full access" on public.purchases
  for all to authenticated using (public.is_allowed_user()) with check (public.is_allowed_user());
