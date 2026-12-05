# WishyStar rename + "Bought it" — design (approved 2026-12-05)

## Intent
The app now lives at wishystar.com and is called **WishyStar**. Gift claims need a
second step so friends can tell "someone is buying this" from "someone already
bought this".

## Goals
- Every user-visible "Wishly" becomes "WishyStar" (logo, titles, landing copy,
  sign-in heading, share text, README, package name).
- A claimer can mark a claimed gift **Bought it**, and undo that.
- Other friends see "Someone is buying this" or "Someone bought this".

## Non-goals / anti-goals
- The wish owner must still never see claims or purchases (surprise stays safe).
- The buyer is never named.
- No GitHub repo rename (would change its URL); the repo stays `Wishly`.

## Approaches
1. **`bought_at timestamptz` on `claims` (chosen).** One nullable column; null =
   buying, set = bought. Keeps one row per gift, the merge script and RLS model
   unchanged.
2. A `status` text column ('buying' | 'bought'). Same effect, loses the date.
3. A separate purchases table. More joins and policies for no benefit.

## Decisions
- Migration `005_bought.sql` (and `schema.sql` for fresh setups):
  - add `claims.bought_at timestamptz`;
  - claimers may update only `bought_at` on their own claims (column grant + policy);
  - a claim can be deleted (unclaimed) only while `bought_at is null`;
  - `claimed_items()` also returns `bought boolean`.
- UI on a friend's wish: mine+buying → "You're buying this", **Bought it** + Unclaim;
  mine+bought → "You bought this", Undo (back to buying); others → "Someone is
  buying this" / "Someone bought this".
- "Gifts I'm buying": **Bought it** button per gift, "Bought" tag + Undo when bought;
  Unclaim only while not bought.

## Left to the builder
Styling details, toast wording, icon choice.
