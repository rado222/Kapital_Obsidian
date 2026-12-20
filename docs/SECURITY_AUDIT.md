# Kapital security and reliability audit

**Repository:** rado222/Kapital_Obsidian  
**Reviewed ref:** main at `717d1577e7611fc8bf5b54492d97483b12dcc9f0`  
**Status:** source review only; no local build, analyzer, or test run was performed.

## Executive summary

The app is an offline-first Flutter ledger using Drift/SQLite. Financial amounts are represented as integer minor units, and the UI has a privacy mode that masks balances. The main risks found in this pass concern backup handling and release signing rather than a demonstrated remote exploit.

## Findings

### [High] Backup export places the complete financial snapshot on the system clipboard

**Location:** `lib/ui/features/settings/settings_screen.dart`, Data & Backup section; `lib/data/repositories/drift_settings_store.dart::exportLedgerJson`.

The export includes account names and balances, transaction amounts and notes, client names/phone numbers/notes, appointments, tasks, quick notes, exchange rates, and app settings. The UI copies the entire JSON to the clipboard. Clipboard contents may be visible to other apps, keyboard integrations, clipboard managers, or synced clipboard services depending on the device and OS configuration.

**Recommendation:** replace clipboard-only export with an explicit file/share export flow, warn that the backup contains sensitive personal/financial data, and offer encrypted export with a user-chosen passphrase. Keep clipboard export only as an explicitly acknowledged advanced option, if retained.

### [High] Restore accepts structurally incomplete backups and can replace the current database with partial data

**Location:** `lib/ui/features/settings/settings_screen.dart::_showImportFromClipboardDialog`; `lib/data/repositories/drift_settings_store.dart::importLedgerJson`.

The UI checks only the app marker and that `accounts` and `transactions` are lists. The importer treats many other collections as optional empty lists, clears all existing tables inside a transaction, and silently skips malformed rows. A truncated, hand-edited, or otherwise incomplete JSON file can therefore be accepted and restore only a subset of the original data. The transaction protects against SQL exceptions, but it does not protect against semantically incomplete data that the importer silently ignores.

**Recommendation:** validate backup version and all required collections before opening the write transaction; validate row types, required fields, IDs, numeric ranges, and cross-references; reject malformed records rather than silently skipping them; show a restore preview; and create a recoverable pre-restore backup before replacement. Add tests for truncated, wrong-version, malformed-row, duplicate-ID, and missing-collection inputs.

### [High] Android release builds use the debug signing key

**Location:** `android/app/build.gradle.kts`, `buildTypes.release.signingConfig`.

The release build is explicitly configured with `signingConfigs.getByName("debug")`. This is not suitable for a production distribution because it does not establish a stable, privately controlled release signing identity.

**Recommendation:** configure a private release keystore via CI secrets or local untracked properties; fail release builds when signing configuration is absent. Never commit keystore files or passwords.

### [Medium] Local financial database is not configured for encryption at rest

**Location:** `lib/data/local/app_database.dart`.

SQLite is opened with WAL and `synchronous=NORMAL`; no database encryption or key-management configuration is visible in the reviewed database setup. Device-level encryption may provide some protection, but app-level database encryption is not evidenced here.

**Recommendation:** decide on a threat model. If protection against offline extraction from a copied app data directory is required, evaluate an encrypted SQLite solution and store its key in Android Keystore / iOS Keychain via a vetted secure-storage integration. Plan a tested migration path; do not simply change the database driver without migration and recovery tests.

### [Medium] Clipboard restore has no size or strict schema guard before JSON parsing

**Location:** `lib/ui/features/settings/settings_screen.dart::_showImportFromClipboardDialog`; `lib/data/repositories/drift_settings_store.dart::importLedgerJson`.

The clipboard string is parsed as a whole and then iterated as arbitrary-length lists. There is no explicit maximum input size, collection-size limit, or strict backup schema/version validation. This is primarily a robustness/denial-of-service concern for malformed or unexpectedly large clipboard contents.

**Recommendation:** impose a reasonable maximum backup size and per-collection limits, validate before any database mutation, and surface actionable validation errors.

## Positive controls observed

- Money values are stored as integer minor units rather than floating-point amounts.
- Database writes use Drift transactions in the reviewed stores.
- The UI includes a balance-masking privacy setting.
- CI is configured to run `dart analyze`, `flutter test`, and an Android release build.

## Not yet verified

- Full review of every repository file and every dependency.
- Whether foreign-key constraints are enabled and enforced for all tables.
- Whether sensitive values are logged elsewhere.
- Runtime behavior on physical Android/iOS devices.
- Whether current CI passes; no workflow run was triggered by this audit.

## Recommended implementation order

1. Harden backup validation and stop silent partial restores.
2. Replace clipboard-only backup export with a safer file-based flow and encryption option.
3. Move Android release signing to protected secrets.
4. Decide and implement database-at-rest encryption if required by the product threat model.
5. Add regression tests and run analyzer/build/test CI.
