# План безопасной установки на VPS

Этот план ничего не меняет на сервере автоматически. Выполняйте его из отдельной администраторской сессии и проверяйте каждый путь перед действием.

1. **Инвентаризация.** Запишите текущий владелец процесса, путь production-сайта, фактическую команду Vite build и способ публикации. Не удаляйте старого бота/агента, пока новая копия не прошла локальную проверку.
2. **Отдельный service user.** Создайте непривилегированного пользователя `segova-agent` без shell-login, sudo, Docker group и SSH private keys. Production-каталог должен быть недоступен ему, если deployment не нужен.
3. **Раздельные каталоги.** Создайте `sites` (read-only), `staging`, `new-projects`, `backups`, `state`. Они не должны быть вложены друг в друга и не должны быть symbolic links. Настройте владельца `segova-agent` только для staging/new/backups/state. Не указывайте `/root` или весь `/srv` как рабочий корень.
4. **Копия, не перенос.** Скопируйте один непроизводственный Vite-проект в `sites/<name>` как тестовые входные данные. Проверьте владельца, отсутствие symlinks и что `npm run build` проходит вручную под service user.
5. **Развёртывание кода.** Поместите этот комплект в отдельный каталог, например `/opt/segova-agent`, с read-only кодом для service user. Используйте Python 3.11 или 3.12, создайте venv, установите `requirements.txt`, скопируйте `.env.example` в `.env` и установите права `0600` на `.env`.
6. **Секреты.** Вносите токен Telegram, OpenAI API key и numeric Telegram ID только непосредственно в `.env` на VPS. Не добавляйте `.env` в git, backup или systemd unit. Используйте отдельный ограниченный OpenAI API key для этого сервиса.
7. **Сначала deployment выключен.** Оставьте `PRODUCTION_ROOT=` пустым. В `VITE_EXECUTABLE` задайте реальный абсолютный путь npm. Запустите сервис вручную, выполните `/improve`, затем `/approve`; убедитесь, что меняется только staging и что в Telegram приходит diff.
8. **Systemd после теста.** Создайте unit от `segova-agent` с `WorkingDirectory=/opt/segova-agent`, `EnvironmentFile=/opt/segova-agent/.env`, `NoNewPrivileges=true`, `PrivateTmp=true`, `ProtectSystem=strict`, `ProtectHome=true`, `ReadWritePaths=` только для staging/new/backups/state (и production **только если** вы осознанно включаете deployment). В production не запускайте несколько экземпляров бота с одним Telegram token.
9. **Production — отдельное решение.** Если всё же нужен встроенный deployment, выделите конкретный `PRODUCTION_ROOT` (не общий `/var/www`), дайте service user минимальные права только на его дочерние каталоги, перезапустите сервис и проверьте `/prepare_deploy` + `/confirm_deploy` на тестовом проекте. Первая production-публикация должна происходить в окно наблюдения с доступным rollback.
10. **Устаревший агент.** Только после нескольких успешных staging-циклов остановите старую службу, сохраните её конфигурацию/логи и отключите автозапуск. Не удаляйте каталоги, токены или backups до подтверждения стабильной работы новой версии.

## Пример systemd unit

В комплекте есть готовый файл `segova-agent.service.example`. Скопируйте его на VPS в `/etc/systemd/system/segova-agent.service`, проверьте пути и только затем выполните `systemctl daemon-reload` и `systemctl enable --now segova-agent`.

Ниже приведено его содержимое для справки; реальный `.env` остаётся в `/opt/segova-agent/.env` с правами `0600`.

```ini
[Unit]
Description=Segova staged Telegram agent
After=network-online.target

[Service]
Type=simple
User=segova-agent
Group=segova-agent
WorkingDirectory=/opt/segova-agent
EnvironmentFile=/opt/segova-agent/.env
ExecStart=/opt/segova-agent/.venv/bin/python /opt/segova-agent/main.py
Restart=on-failure
RestartSec=5
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ProtectHome=true
ReadWritePaths=/srv/segova/staging /srv/segova/new-projects /srv/segova/backups /srv/segova/state

[Install]
WantedBy=multi-user.target
```

`SOURCE_ROOT` нужен только для чтения и потому отсутствует из `ReadWritePaths`. Не добавляйте production в этот список, пока не решили включить deployment.
