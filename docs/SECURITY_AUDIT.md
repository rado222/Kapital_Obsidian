# Kapital security and reliability audit

**Repository:** rado222/Kapital_Obsidian  
**Reviewed ref:** main at `717d1577e7611fc8bf5b54492d97483b12dcc9f0`  
**Status:** initial source review plus backup-hardening changes on `audit/security-hardening`; no local build, analyzer, or test run was possible in this environment.

## Executive summary

The app is an offline-first Flutter ledger using Drift/SQLite. Financial amounts are represented as integer minor units, and the UI has a privacy mode that masks balances. The main risks found in this pass concern backup handling and release signing rather than a demonstrated remote exploit.

## Findings

### [High] Backup export places the complete financial snapshot on the system clipboard

**Location:** `lib/ui/features/settings/settings_screen.dart`, Data & Backup section; `lib/data/repositories/drift_settings_store.dart::exportLedgerJson`.

The export includes account names and balances, transaction amounts and notes, client names/phone numbers/notes, appointments, tasks, quick notes, exchange rates, and app settings. The UI copies the entire JSON to the clipboard. Clipboard contents may be visible to other apps, keyboard integrations, clipboard managers, or synced clipboard services depending on the device and OS configuration.

**Mitigation added on the audit branch:** a confirmation warning now explains that clipboard contents include sensitive financial and client data and may be exposed or synchronized. This reduces accidental copying but does not remove the underlying clipboard exposure. **Remaining recommendation:** move to an explicit file/share export flow and offer encryption with a user-chosen passphrase.

### [High] Restore accepts structurally incomplete backups and can replace the current database with partial data

**Location:** `lib/ui/features/settings/settings_screen.dart::_showImportFromClipboardDialog`; `lib/data/repositories/drift_settings_store.dart::importLedgerJson`.

Previously, the importer accepted only a basic app marker and two list checks, then silently skipped malformed records while replacing the database. On the audit branch, validation now runs before the write transaction: it checks supported backup versions (1 and 2), requires every collection in version 2 backups, checks collection/row limits, validates required field types, rejects duplicate IDs, validates transaction kinds and positive amounts, and rejects invalid transfer details and non-positive exchange rates. Clipboard import is capped at 25 MB. Regression tests were added for missing collections, malformed account values, duplicate IDs, and preservation of existing data after rejection.

**Remaining work:** add deeper cross-reference and optional-field validation, show a validation preview, and create a recoverable pre-restore backup before replacement. Runtime behavior still needs analyzer/test verification.

### [High] Android release builds use the debug signing key

**Location:** `android/app/build.gradle.kts`, `buildTypes.release.signingConfig`.

The audit branch removes the debug-key fallback. Release tasks now require a private keystore path, store password, key alias, and key password through environment variables; a release task fails closed when any value or the keystore file is missing. Pull requests run a debug APK build instead of a release build.

**Remaining setup:** the repository owner must create and protect the private upload keystore, then add the four `KAPITAL_RELEASE_*` GitHub Actions secrets documented in `docs/ANDROID_RELEASE_SIGNING.md`. No keystore or password is committed to the repository. Until those secrets are configured, production Release APK creation is intentionally blocked.

### [Medium] Local financial database is not configured for encryption at rest

**Location:** `lib/data/local/app_database.dart`.

SQLite is opened with WAL and `synchronous=NORMAL`; no database encryption or key-management configuration is visible in the reviewed database setup. Device-level encryption may provide some protection, but app-level database encryption is not evidenced here.

**Recommendation:** decide on a threat model. If protection against offline extraction from a copied app data directory is required, evaluate an encrypted SQLite solution and store its key in Android Keystore / iOS Keychain via a vetted secure-storage integration. Plan a tested migration path; do not simply change the database driver without migration and recovery tests.

### [Medium] Clipboard restore has no size or strict schema guard before JSON parsing

**Location:** `lib/ui/features/settings/settings_screen.dart::_showImportFromClipboardDialog`; `lib/data/repositories/drift_settings_store.dart::importLedgerJson`.

The clipboard string is parsed as a whole. The audit branch now limits clipboard backup imports to 25 MB and each collection to 100,000 rows, then validates the backup before database mutation. This reduces oversized-input and partial-import risks. Runtime performance and user-facing error quality remain to be tested.

## Product improvements added on the audit branch

- Added a reusable client service catalog with price, currency, description, and duration. New appointments can prefill their details from the catalog; existing appointment values remain snapshots.
- Added a personal/business purpose for each account. The mapping is stored in the existing settings table, so no SQLite schema migration is required and it is included in JSON backups.
- Existing accounts without a saved purpose default to **Personal**. Users can change each account to **Business** in its editor.
- Added personal/business wallet filters and separate account-balance totals.
- Added separate personal/business income and expense summaries on the dashboard and purpose filters in analytics.
- Client payments default to a business wallet when one is configured.
- Transfers are excluded from income/expense totals, including transfers between personal and business wallets. The overall net-worth view continues to include both types of accounts.

These changes separate reporting by the account used for the transaction; they do not yet provide legal/tax accounting, invoices, VAT treatment, or business-specific budgets. Existing account purpose assignments should be reviewed after upgrading because unmapped historical accounts are treated as personal. Reports classify a transaction using the current purpose of its account, so changing an account from Personal to Business also moves that account's historical transactions into Business reports.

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

1. Finish backup validation, including cross-references and pre-restore recovery.
2. Replace clipboard-only backup export with a safer file-based flow and encryption option.
3. Move Android release signing to protected secrets.
4. Decide and implement database-at-rest encryption if required by the product threat model.
5. Run analyzer/build/test CI and verify behavior on devices.


## Follow-up status after Stages 1–4 (`v1.2.0`)

- **Android release signing (`High`):** Resolved — private upload keystore configured via GitHub Actions secrets with fail-closed Gradle checks (`android/app/build.gradle.kts`) and automatic CI build numbering.
- **File-based backup export/import & pre-restore recovery (`High`):** Resolved — primary backup flow now exports/imports `.json` files via OS Share Sheet / File Picker (`share_plus` + `file_picker`), shows a validated `BackupPreview` with cross-reference checks, and saves an atomic pre-restore recovery snapshot (`BackupFileService`) with 1-tap rollback.
- **Purpose-aware budgets (`Product`):** Resolved — budgets support `All / Personal / Business` scopes stored in `app_settings` and evaluated cleanly in `ComputeAnalyticsUseCase`.
- **Biometric / PIN App Lock & SQLite hardening (`Medium`):** Added `local_auth` App Lock (excluded from cross-device JSON exports), `android:allowBackup="false"`, and `PRAGMA foreign_keys = ON;`.
- **Cloud Sync security:** Supabase access/refresh tokens are stored strictly in OS Keychain / Android Keystore (`flutter_secure_storage`) and never written into SQLite or JSON backups; cloud data is isolated per user via Postgres RLS (`docs/SUPABASE_SYNC_SETUP.md`).
- **Remaining optional future item:** SQLite database-at-rest encryption via SQLCipher if offline filesystem extraction protection beyond OS full-disk encryption becomes required.

### Follow-up separation work
- Added Personal / Business / All filters to the transaction journal. Income and expense operations follow their source account purpose; transfers between personal and business wallets appear in both ledger filters because they connect both sides. They remain transfers and are not counted as income or expense.
- Added a confirmation dialog before changing an existing wallet's purpose. The dialog explains that all historical operations for that wallet will be reclassified in journal and analytics views; transaction records and balances are not modified.
- Added an explicit notice on the budgets screen: budgets currently combine personal and business spending. Separate purpose-aware budgets are not yet implemented.
- Added unit tests for personal/business transaction filtering, same-purpose transfers, cross-purpose transfers, and legacy accounts defaulting to Personal.
- Added a GitHub Actions `pull_request` trigger. Each PR now runs `dart analyze`, `flutter test`, and a debug APK build. Signed Release APK builds run only after checks pass on non-PR events and require the repository signing secrets.
