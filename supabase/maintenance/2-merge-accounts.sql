-- ============================================================================
-- MERGE old development accounts into new production accounts.
-- Run 1-preview-account-merge.sql first and check the list.
--
-- For every email that has exactly two profiles (old dev + new production):
--   * birthday, name day and bio are copied to the new profile if it has none
--   * wishes, reserved gifts and friendships move to the new id
--   * the old profile is deleted
-- Everything runs in one transaction: if any step fails, nothing changes.
-- Safe to run again later for people who sign up after the first run.
-- Wish photos stay where they are (public URLs keep working).
--
-- Run in Supabase -> SQL Editor.
-- ============================================================================

begin;

create temp table id_map as
with ranked as (
  select p.id, lower(p.email) as email, p.created_at,
         row_number() over (partition by lower(p.email) order by p.created_at) as n,
         count(*)     over (partition by lower(p.email))                      as n_profiles
  from public.profiles p
  where p.email is not null
)
select o.id as old_id, n.id as new_id, o.email
from ranked o
join ranked n on n.email = o.email and n.n = 2
where o.n = 1 and o.n_profiles = 2;

-- 1. Profile details the user filled in by hand.
update public.profiles np
set birthday = coalesce(np.birthday, op.birthday),
    nameday  = coalesce(np.nameday,  op.nameday),
    bio      = coalesce(np.bio,      op.bio)
from id_map m
join public.profiles op on op.id = m.old_id
where np.id = m.new_id;

-- 2. Wishes.
update public.wishlist_items w
set owner_id = m.new_id
from id_map m
where w.owner_id = m.old_id;

-- 3. Reserved gifts.
update public.claims c
set claimer_id = m.new_id
from id_map m
where c.claimer_id = m.old_id;

-- 3b. Who gave which gift ("Gifts I received"). Skipped if migration 006
--     hasn't been run yet.
do $
begin
  if to_regclass('public.item_givers') is not null then
    delete from public.item_givers g
    using id_map m
    where g.giver_id = m.old_id
      and exists (select 1 from public.item_givers g2
                  where g2.item_id = g.item_id and g2.giver_id = m.new_id);
    update public.item_givers g
    set giver_id = m.new_id
    from id_map m
    where g.giver_id = m.old_id;
  end if;
end $;

-- 4. Friendships. Work out each row's new pair first. If the same two people
--    already re-added each other after the switch, keep one row per pair
--    (an accepted one before a pending one, then the oldest).
create temp table fr_map as
select f.id,
       coalesce(r.new_id, f.requester_id) as req,
       coalesce(a.new_id, f.addressee_id) as addr,
       f.status, f.created_at
from public.friendships f
left join id_map r on r.old_id = f.requester_id
left join id_map a on a.old_id = f.addressee_id;

-- Someone's old and new account befriending each other would become a
-- friendship with themselves: drop it.
delete from public.friendships
where id in (select id from fr_map where req = addr);

delete from public.friendships
where id in (
  select id from (
    select id, row_number() over (
             partition by least(req, addr), greatest(req, addr)
             order by (status = 'accepted') desc, created_at
           ) as rn
    from fr_map
    where req <> addr
  ) x
  where rn > 1
);

update public.friendships f
set requester_id = fm.req,
    addressee_id = fm.addr
from fr_map fm
where fm.id = f.id
  and (fm.req <> f.requester_id or fm.addr <> f.addressee_id);

-- 5. Old profiles are now empty: remove them.
delete from public.profiles p
using id_map m
where p.id = m.old_id;

commit;

-- Summary of what was merged.
select m.email,
       (select count(*) from public.wishlist_items w where w.owner_id = m.new_id) as wishes_now,
       (select count(*) from public.friendships f where m.new_id in (f.requester_id, f.addressee_id)) as friendships_now
from id_map m
order by m.email;

drop table id_map;
drop table fr_map;
