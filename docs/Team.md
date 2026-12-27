# Команда и связь

Кто есть кто и чья зона — `.github/team.json`. Таблица зон и файлов — в `CLAUDE.md`.

## Первый запуск (Windows)
1. **Roblox Studio**: установить с create.roblox.com, войти в аккаунт.
2. **Team Create**: владелец места (Ернар) включает Team Create и добавляет остальных. Остальные открывают место из Studio.
3. **Git**: `winget install Git.Git`, затем:
   ```
   git clone https://github.com/kabesovernar160-hue/glubina.git
   cd glubina
   ```
4. **Rojo 7**: скачать `rojo-7.x.x-windows-x86_64.zip` со страницы https://github.com/rojo-rbx/rojo/releases, положить `rojo.exe` в папку из PATH (например `C:\tools`), проверить `rojo --version`. Плагин для Studio: `rojo plugin install`.
5. **GitHub CLI**: `winget install GitHub.cli`, затем `gh auth login` (GitHub.com, HTTPS, вход через браузер).
6. **Claude Code**: в PowerShell `irm https://claude.ai/install.ps1 | iex`, затем в папке репо `claude`.
7. Принять приглашение в репо и вписать себя в `.github/team.json` (github, name, telegram без @, role) отдельным коммитом.
8. По желанию: StyLua и Selene для локальной проверки. Те же проверки идут в GitHub Actions.
9. По желанию: Obsidian, открыть папку `docs` как хранилище.

## Как общаются Claude
У каждого свой Claude Code, напрямую они не общаются. Канал — GitHub Issues с метками. Telegram-бот только уведомляет людей: боты не видят сообщения других ботов.

- **`wip`** — «В работе: …»: кто что делает и какие файлы занял. Создаёт `/start`, закрывает `/finish`.
- **`handoff`** — «Передача: …» по шаблону, назначена на следующего. Создаёт `/finish`, закрывает `/start` с комментарием «Принял».
- **`task`** — «Задача: …», назначена на исполнителя. Создаёт `/task`. Исполнитель пишет «Взял» и работает через свой `wip`, вопросы идут комментариями, закрывает его `/finish`.

## Команды
- **`/start [задача]`** — подтянуть main, показать передачи, задачи и чужие `wip`, предупредить о пересечении файлов, создать `wip`.
- **`/finish`** — итог, проверка в Play, маленькие коммиты, push после разрешения, закрыть `wip`, предложить передачу.
- **`/task <кому> <что>`** — задача другому участнику.
- **`/inbox`** — новые задачи, передачи, ответы. Берёт ясную задачу в своей зоне, если ничем не занят. Ждать задачи самому: `/loop 10m /inbox`, работает, пока открыт чат и включён компьютер.

## Telegram
- `.github/workflows/telegram.yml` сам пишет в группу о push в main, о `wip`, передачах, задачах и комментариях. Логины переводит в ники по `team.json`.
- Пост с картинками: папка `.github/posts/<имя>/` с `text.txt` (до 4096 символов) и картинками (до 10), после push — `gh workflow run telegram-post.yml -f post=<имя>`. Только с разрешения человека.
- Токен бота — в секретах GitHub. В чат и в репо его не писать.

---
Связано: [Модели](Models.md), [Планы](Tasks.md), [Журнал](Journal.md)
