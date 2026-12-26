# Boi-Dik Academy — Project Rules

Paste this into AI coding sessions so changes stay consistent with the repo structure.

## Directory Structure

```text
boidik_academy_app/
├── lib/
│   ├── main.dart
│   ├── core/          # config, theme (later: router, constants)
│   ├── shared/        # widgets/helpers used by several features
│   └── features/
│       ├── auth/      # auth_service, login_screen
│       ├── home/      # role_home_screen
│       ├── attendance/# teacher sheet, student view, location
│       ├── admin/     # approvals, missing sheets
│       ├── lectures/  # next: lecture lists, Meet link, YouTube player
│       ├── checkin/   # later: teacher check-in and check-out
│       └── fees/      # later: payments and receipts
├── supabase/
│   ├── migrations/    # numbered .sql files, one per database change
│   ├── seed.sql       # fake test data only (never real user data)
│   └── tests/         # RLS / permission tests
├── test/              # Flutter tests
└── docs/RULES.md
```

## Coding Rules

1. **One folder per feature.** Inside it, `*_service.dart` talks to Supabase and `*_screen.dart` renders the UI.
2. **Screens never call Supabase directly.** Always go through the feature's `*_service.dart`. (Keep `Supabase.initialize` and auth-gate wiring in `main.dart`.)
3. **Features do not reach into each other's files.** Put anything shared in `core/` or `shared/`. (`features/home/role_home_screen.dart` temporarily routes to feature screens until `core/router.dart` is introduced.)
4. **Split large features.** When a feature grows past ~6 files, split it into sub-folders (for example, `attendance/teacher/` and `attendance/student/`).
5. **No secrets in the repo.**
   - Pass `SUPABASE_URL` and `SUPABASE_ANON_KEY` via `--dart-define` (or a gitignored `env.json` / local launch script / `.vscode/launch.json`).
   - Only the public (publishable/anon) key belongs in the Flutter app. **Never** add the `service_role` key.
6. **UI package.** This project imports `package:material_ui/material_ui.dart` for Material widgets.
7. **Database changes belong in git.** Every schema/RPC/RLS change applied in Supabase must have a corresponding numbered `.sql` file in `supabase/migrations/` and permission checks in `supabase/tests/`.
8. **Generated files.** Leave `android/`, `ios/`, and similar generated folders unchanged unless a plugin or platform permission requires an update.
