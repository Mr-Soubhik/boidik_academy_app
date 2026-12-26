# Supabase

Keep all database schema, RPC functions, and RLS policies tracked in this folder:

- `migrations/` — numbered `.sql` files, one per database change (e.g. `0001_initial_schema.sql`, `0002_attendance_rpcs.sql`). Drop in the exported SQL from what is currently applied in Supabase.
- `seed.sql` — fake test data only (never real personal data).
- `tests/` — SQL permission / RLS tests verifying each role can only access what it should.
