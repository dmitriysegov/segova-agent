# Segova Inc — агент сайта (Telegram)

> English version: [README.en.md](README.en.md)

Агент улучшает один Vite-сайт (`SITE_ROOT`) по задачам из Telegram, экономно расходуя токены, и ведёт историю изменений в git.

## Как работает задача

1. Вы пишете боту обычным текстом, что улучшить (или присылаете фото с подписью-задачей).
2. Дешёвый запрос: модель видит **только список файлов** и выбирает 1–6 нужных.
3. Второй запрос: модель получает **только эти файлы** и возвращает короткие правки «найти → заменить».
4. Python применяет правки в рабочей копии (`WORK_ROOT/build`) и запускает `vite build`. Сайт пока не тронут.
   - Если сборка упала — кнопка **🔧 Исправить ошибку** отправляет модели текст ошибки (до `MAX_FIX_ATTEMPTS` раз).
5. Бот присылает diff и кнопки **Применить / Отменить / 📸 Скриншоты** (ПК и телефон, с правкой, до применения).
6. «Применить» → правки пишутся в `SITE_ROOT`, создаётся **git-коммит** (и `git push`, если есть remote), свежая сборка публикуется в `PUBLISH_ROOT`.

Типичная задача — 2–6 тыс. токенов на `gpt-4o-mini`.

## Команды

| Команда | Что делает |
|---|---|
| любой текст | задача для сайта |
| фото / картинка-файл | сжимает в WebP ≤1920px, кладёт в `public/images/`, коммитит; подпись = задача |
| `/model` | выбрать дешёвую (`OPENAI_MODEL`) или умную (`OPENAI_SMART_MODEL`) модель |
| `/screenshot` | скриншоты текущего сайта |
| `/history` | последние 10 коммитов |
| `/rollback` | откатить последнее изменение агента (`git revert`, с подтверждением) |
| `/rollback <хеш>` | откатить конкретный коммит из `/history` |
| `/status` | модель, пути, расход токенов за сегодня |

## Ограничения безопасности

- Писать боту могут только ID из `TELEGRAM_ALLOWED_USER_IDS`.
- Модель может менять только текстовые файлы в `index.html`, `src/**`, `public/**`. `package.json`, lock-файлы и `vite.config.js` недоступны — она не может добавить зависимости или код, выполняемый при сборке.
- Пути с `..`, абсолютные пути и символические ссылки отклоняются.
- Зависимости ставятся только `npm ci --ignore-scripts` и только когда меняется `package-lock.json`.
- Секреты (`*TOKEN*`, `*KEY*`) не передаются в процессы npm и git.
- Коммиты агента подписаны `Segova Agent <agent@dkln-inc.com>`; коммитятся только файлы правки.

## Запуск локально (Windows)

```powershell
py -3.14 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe -m playwright install chromium
Copy-Item .env.example .env   # впишите токены и пути
.\run.bat
```

## Сервер

Рабочая установка на VPS (dkln-inc.com):

| Что | Где |
|---|---|
| пользователь службы | `segova` (без входа в shell) |
| код агента | `/srv/segova/agent` — клон этого репозитория (deploy key только на чтение) |
| сайт | `/srv/segova/site` — клон `segova-inc` (deploy key с записью: агент пушит коммиты) |
| рабочая папка | `/srv/segova/work` |
| опубликованный сайт | `/var/www/segova/site` — его отдаёт nginx |
| служба | `segova-agent.service` (этот файл → `/etc/systemd/system/`) |

SSH-ключи и алиасы `github-site` / `github-agent` — в `/srv/segova/.ssh/`.

Обновить агента на сервере после `git push`:

```bash
cd /srv/segova/agent && sudo -u segova git pull && sudo -u segova .venv/bin/pip install -q -r requirements.txt && systemctl restart segova-agent
```

Логи: `journalctl -u segova-agent -f`. Если сайт правили вручную и запушили — `sudo -u segova git -C /srv/segova/site pull`.

Не запускайте бота одновременно на ПК и сервере с одним токеном.
