-- ============================================================================
-- 006: "Gifts I received"
-- The wish owner marks a wish as gifted and says who gave it: one or more
-- friends and/or a typed name ("Mum"). Gifted wishes leave the wishlist and
-- show up in "Gifts I received", visible to the owner and their friends.
-- Run once in Supabase → SQL Editor. (schema.sql includes this for fresh setups.)
-- ============================================================================

alter table public.wishlist_items
  add column if not exists gifted_at date,
  add column if not exists gifted_other text check (char_length(gifted_other) <= 100);

create table if not exists public.item_givers (
  item_id   uuid not null references public.wishlist_items (id) on delete cascade,
  giver_id  text not null references public.profiles (id) on delete cascade,
  primary key (item_id, giver_id)
);
create index if not exists item_givers_giver_idx on public.item_givers (giver_id);

alter table public.item_givers enable row level security;
revoke all on public.item_givers from anon, authenticated;
grant select on public.item_givers to authenticated;

drop policy if exists "Givers are visible to whoever can see the wish" on public.item_givers;
create policy "Givers are visible to whoever can see the wish"
  on public.item_givers for select to authenticated
  using (
    exists (
      select 1 from public.wishlist_items i
      where i.id = item_givers.item_id
        and (i.owner_id = public.current_user_id() or public.is_friend(i.owner_id))
    )
  );

-- No new claims on a wish that has already been gifted.
drop policy if exists "Users can claim their friends' items" on public.claims;
create policy "Users can claim their friends' items"
  on public.claims for insert to authenticated
  with check (
    claimer_id = public.current_user_id()
    and exists (
      select 1 from public.wishlist_items i
      where i.id = claims.item_id
        and i.owner_id <> public.current_user_id()
        and i.gifted_at is null
    )
  );

-- Mark one of your wishes as gifted (or change who gave it).
create or replace function public.mark_gifted(
  item uuid, givers text[], other_name text, on_date date
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  me text := public.current_user_id();
  v_name text := nullif(btrim(coalesce(other_name, '')), '');
  g text;
begin
  if me is null or not exists (select 1 from wishlist_items where id = item and owner_id = me) then
    raise exception 'You can only mark your own wishes as gifted.';
  end if;
  if coalesce(cardinality(givers), 0) = 0 and v_name is null then
    raise exception 'Choose at least one friend or type a name.';
  end if;
  if char_length(v_name) > 100 then
    raise exception 'The name is too long.';
  end if;
  foreach g in array coalesce(givers, '{}') loop
    if not public.is_friend(g) then
      raise exception 'Givers must be your friends.';
    end if;
  end loop;

  update wishlist_items
  set gifted_at = coalesce(on_date, current_date), gifted_other = v_name
  where id = item;

  delete from item_givers where item_id = item;
  insert into item_givers (item_id, giver_id)
  select item, x from unnest(coalesce(givers, '{}')) as x
  on conflict do nothing;

  -- The gift has been given: the claim is done.
  delete from claims where item_id = item;
end;
$$;

-- Put a gifted wish back on your wishlist.
create or replace function public.unmark_gifted(item uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  me text := public.current_user_id();
begin
  if me is null or not exists (select 1 from wishlist_items where id = item and owner_id = me) then
    raise exception 'You can only change your own wishes.';
  end if;
  update wishlist_items set gifted_at = null, gifted_other = null where id = item;
  delete from item_givers where item_id = item;
end;
$$;

-- Gifts a person received (for yourself or a friend), newest first, with givers.
create or replace function public.received_gifts(person text)
returns table (
  id uuid, title text, url text, image_url text, price numeric, currency text,
  gifted_at date, gifted_other text, givers jsonb
)
language sql
stable
security definer
set search_path = public
as $$
  select i.id, i.title, i.url, i.image_url, i.price, i.currency, i.gifted_at, i.gifted_other,
         coalesce(
           (select jsonb_agg(jsonb_build_object('id', p.id, 'full_name', p.full_name, 'avatar_url', p.avatar_url)
                             order by p.full_name)
            from item_givers g join profiles p on p.id = g.giver_id
            where g.item_id = i.id),
           '[]'::jsonb
         )
  from wishlist_items i
  where i.owner_id = person
    and i.gifted_at is not null
    and (person = public.current_user_id() or public.is_friend(person))
  order by i.gifted_at desc, i.updated_at desc
$$;

revoke execute on function public.mark_gifted(uuid, text[], text, date) from public, anon;
revoke execute on function public.unmark_gifted(uuid) from public, anon;
revoke execute on function public.received_gifts(text) from public, anon;
grant execute on function public.mark_gifted(uuid, text[], text, date) to authenticated;
grant execute on function public.unmark_gifted(uuid) to authenticated;
grant execute on function public.received_gifts(text) to authenticated;
