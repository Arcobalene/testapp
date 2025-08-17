# Shopping List (Flutter + Supabase)

Минимальное мультиплатформенное приложение список покупок: добавление, отметка «куплено», редактирование, удаление и онлайн‑синхронизация через Supabase.

## Настройка Supabase
1. Создайте проект в Supabase.
2. В консоли Supabase перейдите в SQL Editor и выполните файл `supabase/setup.sql` из этого репозитория.
3. Откройте Project Settings → API и скопируйте `Project URL` и `anon public` ключ.

## Запуск
Рекомендуется передавать ключи через `--dart-define`:

- Web:
```
flutter run -d chrome \
  --dart-define SUPABASE_URL=ВАШ_URL \
  --dart-define SUPABASE_ANON_KEY=ВАШ_ANON_KEY
```

- Android/iOS/Desktop (пример для Linux):
```
flutter run -d linux \
  --dart-define SUPABASE_URL=ВАШ_URL \
  --dart-define SUPABASE_ANON_KEY=ВАШ_ANON_KEY
```

Альтернатива: задайте значения по умолчанию в `lib/main.dart` для `kSupabaseUrl` и `kSupabaseAnonKey`.

## Возможности
- Добавление позиции
- Отметка «куплено»/«не куплено»
- Редактирование названия
- Удаление свайпом
- Реалтайм‑синхронизация между устройствами (Supabase Realtime)
- Анонимная авторизация для изоляции данных пользователя

## Платформы
Android, iOS, Web, Linux, macOS, Windows.
