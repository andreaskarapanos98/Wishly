-- ============================================================================
-- 005: "Bought it"
-- A claim can now be marked as bought. Friends see "Someone bought this"
-- instead of "Someone is buying this". The wish owner still sees nothing.
-- Run once in Supabase → SQL Editor. (schema.sql includes this for fresh setups.)
-- ============================================================================

alter table public.claims add column if not exists bought_at timestamptz;

-- Claimers may change only bought_at, and only on their own claims.
revoke update on public.claims from authenticated;
grant update (bought_at) on public.claims to authenticated;

drop policy if exists "Users can mark their own claims as bought" on public.claims;
create policy "Users can mark their own claims as bought"
  on public.claims for update to authenticated
  using (claimer_id = public.current_user_id())
  with check (claimer_id = public.current_user_id());

-- A bought gift can't be unclaimed (undo "bought" first).
drop policy if exists "Users can release their own claims" on public.claims;
create policy "Users can release their own claims"
  on public.claims for delete to authenticated
  using (claimer_id = public.current_user_id() and bought_at is null);

-- Which of a friend's items are taken / bought, without saying by whom.
drop function if exists public.claimed_items(text);
create function public.claimed_items(person text)
returns table (item_id uuid, mine boolean, bought boolean)
language sql
stable
security definer
set search_path = public
as $$
  select c.item_id, c.claimer_id = public.current_user_id(), c.bought_at is not null
  from public.claims c
  join public.wishlist_items i on i.id = c.item_id
  where i.owner_id = person
    and person <> public.current_user_id()
    and public.is_friend(person)
$$;

revoke execute on function public.claimed_items(text) from public, anon;
grant execute on function public.claimed_items(text) to authenticated;
