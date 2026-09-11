# Agents

Parley is unreleased and in active development. Prefer clean breaks over compatibility.

## No migrations, no legacy

Do not add data migrations, fallbacks for old keys/schemas, or keep deprecated fields “just in case.”

Renaming Keychain services, wiping Drift tables, changing SharedPreferences keys, or reshaping models is fine. Users can sign in again. Losing local state is acceptable.

If you find leftover migration or compatibility code, delete it.

## After every code edit

```bash
dart format . && dart fix --apply && dart analyze
```

Do not consider the change done until analyze is clean.
