# "Gifts I received" — design (approved 2026-12-05)

## Intent
When a friend gives you one of your wishes, keep it as a memory instead of deleting it:
mark it **Gifted**, say who gave it, and collect these in a "Gifts I received" list that
you and your friends can see.

## Decisions (user)
- Visible to the owner **and their friends**.
- Givers: **one or more friends, plus an optional free-text name** (e.g. "Mum").
- Storage: **gifted fields on the wish + a small `item_givers` table** (option 1).

## Approaches considered
1. Fields on `wishlist_items` + `item_givers(item_id, giver_id)` — chosen: real links to
   profiles, FK integrity, simple undo.
2. Array of giver ids on the wish — no integrity, dangling ids.
3. Separate received-gifts table — duplicates data, messy undo.

## Design
- Migration `006_gifted.sql`: `wishlist_items.gifted_at date`, `gifted_other text (≤100)`;
  table `item_givers` (PK item_id+giver_id, cascades), readable by whoever can read the item;
  writes only through functions:
  - `mark_gifted(item, givers text[], other_name text, on_date date)` — owner only; givers must
    be accepted friends; needs ≥1 giver or a name; replaces givers; clears the item's claim.
  - `unmark_gifted(item)` — owner only; wish goes back to the wishlist.
  - `received_gifts(person)` — for self or a friend: gifted wishes with giver names/photos
    (security definer, so names show even if the viewer isn't friends with the giver).
  - New claims on gifted wishes are refused.
- UI: owner wish card gets **Gifted** → modal (friend checkboxes, "Someone else", date,
  default today). New nav tab **Gifts I received** (`/app/received`) with Undo per gift.
  A friend's page shows "Gifts {name} received" below their wishlist (read-only).
  Wishlists (own and friends') hide gifted wishes.
- Account-merge script also moves `item_givers.giver_id`.

## Non-goals
No notifications to givers; no editing givers except Undo + mark again.
