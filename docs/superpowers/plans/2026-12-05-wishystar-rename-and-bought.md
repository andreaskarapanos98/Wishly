# WishyStar rename + "Bought it" Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rename the app to WishyStar and let a claimer mark a gift as bought.

**Architecture:** One nullable `claims.bought_at` column, exposed to friends only as a boolean through `claimed_items()`; React UI reads it in `ItemCard` and `Gifts`.

**Tech Stack:** React 19 + Vite, Supabase (Postgres RLS), Clerk.

**Spec:** `docs/superpowers/specs/2026-12-05-wishystar-rename-and-bought-design.md`

## Global Constraints
- Brand spelling: `WishyStar` (one word, capital S).
- Owner of a wish never sees claim or bought state; buyer never named.
- No test framework in the project: verification = `npm run build` + browser check.

## Review Focus
- Unclaim on a bought gift → refused by the database, UI never offers it.
- Claimer tries to change `item_id`/`claimer_id` via update → refused (column grant).
- Frontend deployed before migration 005 runs → Gifts/friend pages error; run migration first.
- Two tabs: friend unclaims while you mark bought → error toast, list reloads.
- Owner viewing own list → no bought info (claimed_items returns nothing for self).

---

### Task 1: Database — migration 005
**Files:** Create `supabase/migrations/005_bought.sql`; Modify `supabase/schema.sql` (claims table, claims policies, `claimed_items`).
**Produces:** `claims.bought_at timestamptz null`; `claimed_items(person text) returns table (item_id uuid, mine boolean, bought boolean)`.
- [ ] Add column; `revoke update on claims from authenticated; grant update (bought_at) on claims to authenticated`; update policy `claimer_id = current_user_id()` (using + check); delete policy adds `and bought_at is null`; drop + recreate `claimed_items` with `bought`, re-grant execute to authenticated.
- [ ] Verify: user runs it in Supabase SQL Editor without error.

### Task 2: API + UI
**Files:** Modify `src/lib/api.js`, `src/components/ItemCard.jsx`, `src/pages/Person.jsx`, `src/pages/Gifts.jsx`, `src/styles/global.css`.
**Consumes:** Task 1 column/function. **Produces:** `setBought(sb, itemId, bought: boolean): Promise<void>`; item `claim: { mine, bought }`; `listMyClaims` rows include `bought_at`.
- [ ] ItemCard friend states per spec (Bought it / Unclaim / You bought this + Undo / Someone bought this). `onBought(item, bought)` prop.
- [ ] Gifts: Bought it button, "Bought" tag + Undo, Unclaim hidden when bought.
- [ ] Verify: `npm run build` passes.

### Task 3: Rename
**Files:** `index.html`, `package.json` (name `wishystar`), `src/components/Logo.jsx`, `AppLayout.jsx`, `SetupNotice.jsx`, `Friends.jsx`, `Landing.jsx`, `global.css` comment, `README.md`, `vite.config.js` comment, `public/privacy.html` (already WishyStar).
- [ ] Replace user-visible "Wishly" with "WishyStar"; README live URL → https://wishystar.com.
- [ ] Verify: `grep -rn Wishly src index.html` shows only repo URLs; build passes; commit; push after migration is confirmed.
