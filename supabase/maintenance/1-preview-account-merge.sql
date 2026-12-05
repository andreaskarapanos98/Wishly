-- ============================================================================
-- PREVIEW (changes nothing): which old development accounts will be merged
-- into which new production accounts.
--
-- Background: moving Clerk from the development instance to production gives
-- every user a new Clerk user id. Their old wishes, claims and friendships are
-- still stored under the old id. An old and a new profile are matched by
-- email (case-insensitive): the older profile is the dev account, the newer
-- one the production account.
--
-- Run in Supabase -> SQL Editor.
-- ============================================================================

with ranked as (
  select p.*,
         row_number() over (partition by lower(p.email) order by p.created_at)      as n_old,
         row_number() over (partition by lower(p.email) order by p.created_at desc) as n_new,
         count(*)     over (partition by lower(p.email))                            as n_profiles
  from public.profiles p
  where p.email is not null
)
select
  lower(o.email)                                                   as email,
  o.full_name                                                      as name,
  o.id                                                             as old_id,
  n.id                                                             as new_id,
  (select count(*) from public.wishlist_items w where w.owner_id = o.id)          as wishes_to_move,
  (select count(*) from public.claims c where c.claimer_id = o.id)                as claims_to_move,
  (select count(*) from public.friendships f where o.id in (f.requester_id, f.addressee_id)) as friendships_to_move
from ranked o
join ranked n on lower(n.email) = lower(o.email) and n.n_new = 1
where o.n_old = 1 and o.n_profiles = 2
order by email;

-- People who have NOT signed up again yet (only one profile with their email),
-- plus anything unusual (3+ profiles with the same email -> check by hand).
select lower(email) as email, count(*) as profiles, min(created_at) as first_seen, max(created_at) as last_seen
from public.profiles
group by lower(email)
having count(*) <> 2
order by profiles desc, email;
