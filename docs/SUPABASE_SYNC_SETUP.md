# Облачная синхронизация Капитал Pro (Android ↔ iPhone) через Supabase

Капитал Pro остаётся **100% offline-first**: все операции, клиенты и записи работают без интернета в локальной SQLite, а при подключении личного проекта Supabase автоматически синхронизируются между Samsung и iPhone.

## Безопасность

- Токены доступа хранятся только в системном хранилище ключей (**Android Keystore / iOS Keychain** через `flutter_secure_storage`) и **никогда не попадают** в JSON-бэкапы.
- В базе Supabase включён **Row Level Security (RLS)** — доступ к записи имеет только твой авторизованный аккаунт (`auth.uid() = user_id`).
- При одновременных правках на двух телефонах приложение **не затирает данные молча**, а показывает выбор: оставить данные с текущего телефона или загрузить свежую версию из облака (предварительно сохраняя локальную авто-копию для отката).

---

## Быстрая настройка за 3 минуты

1. Создай бесплатный проект на [supabase.com](https://supabase.com).
2. Открой в панели Supabase раздел **SQL Editor → New query**, вставь и нажми **Run** *(этот же SQL можно скопировать одной кнопкой прямо в приложении)*:

```sql
create table if not exists public.kapital_vaults (
  user_id uuid primary key references auth.users(id) on delete cascade,
  revision bigint not null default 1,
  device_name text not null default '',
  updated_at timestamptz not null default now(),
  payload_json jsonb not null
);

alter table public.kapital_vaults enable row level security;

create policy "Users manage own vault"
  on public.kapital_vaults
  for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);
```

3. В Supabase открой **Project Settings → API** и скопируй:
   - **Project URL** (`https://xxxxx.supabase.co`)
   - **anon / publishable key**
4. *(Для мгновенной регистрации без подтверждения почты)* В **Authentication → Providers → Email** можно временно отключить **Confirm email**.
5. На первом телефоне открой **Капитал Pro → Настройки → Облачная синхронизация → Создать аккаунт**, введи URL, Anon Key, свой email и пароль — база загрузится в облако (`rev #1`).
6. На втором телефоне открой **Облачная синхронизация → Войти** с теми же данными — вся база (счета, операции, клиенты, календарь, смены 2/2, прайс услуг и настройки) автоматически подтянется!
