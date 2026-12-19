-- 讓同一個項目、同一天可以記多筆（已於 Supabase 專案 dstzurjbjhsvndyaelwf 執行）
-- entries 本來就有 uuid 的 id 主鍵，只需移除「同項目同一天只能一筆」的唯一限制。
-- 不會刪除任何既有資料。
alter table public.entries drop constraint if exists entries_category_id_entry_date_key;
