# Глубина

Правила проекта для людей и для Claude Code. Пиши по-русски. Тексты для игроков на русском. Код и комментарии в коде на английском.

«Глубина» — кооперативный хоррор-спуск на подлодке для Roblox, 4 игрока: водитель, акустик, механик, исследователь. Сейчас этап 1: прототип зоны «Светлая вода», один полный заход. Сначала телефоны.

## Память проекта

Как всё устроено и почему — в `docs/`, начало — `docs/Карта.md`. Здесь только правила.

**Перед работой прочитай заметку по своей теме:**

| Тема | Заметка |
|---|---|
| Идея, лор, этапы, нерешённое | `docs/Идея-и-лор.md` |
| Лобби: док, посадка, переход в игру | `docs/Лобби.md` |
| Цель, победа, поражение, сброс | `docs/Заход.md` |
| Существо, сканер | `docs/Слухач.md` |
| Скафандр, трос, находки, верстак | `docs/Выход-наружу.md` |
| Отсеки, точки, модели лодки | `docs/Салон-и-корпус.md` |
| Движение, координаты, столкновения, карта | `docs/Движение-и-мир.md` |
| Сонар, шум, метка | `docs/Сонар-и-шум.md` |
| Батарея, воздух, пробоины, вода | `docs/Энергия-и-поломки.md` |
| Рация | `docs/Рация.md` |
| Приборы, рыба, крен, звук | `docs/Живые-детали.md` |
| Атрибуты, события, зависимости сервисов | `docs/Код.md` |
| Экраны, стиль, клавиши | `docs/Интерфейс.md` |
| Кто какие модели и карты делает, требования | `docs/Модели.md` |
| Модели и картинки, которые строят скрипты | `docs/Ассеты.md` |
| Проверка в Play, ловушки MCP | `docs/Проверка-в-Studio.md` |
| Первый запуск, Issues, Telegram | `docs/Команда-и-связь.md` |
| Что сделано, что дальше | `docs/Журнал.md`, `docs/Планы.md`, `docs/План-игры.md` |

**Поменял поведение — поправь заметку в том же пуше.** Числа в заметки не копируй: они в `Config/`. Код и заметка расходятся — прав код.

## Главное, что нельзя сломать

- Салон `Workspace.Submarine` стоит на месте, двигается мир: каждый клиент сам сдвигает `Workspace.World`. Глубина, курс и ход — атрибуты лодки, а не позиция модели.
- То, что двигает сервер, в `World` не класть. Клиент рисует его через `WorldController.transform()`.
- Игра должна проходиться без голосового чата и меньше чем вчетвером (`Shared/Crew.canUse`).
- У сервиса с состоянием есть `reset()`, и его зовёт `MissionService.reset()`.
- Roblox показывает одну подсказку на клавишу: новое действие проверь на пересечение (таблица в `docs/Интерфейс.md`).
- Окна не из `Glass`. `Submarine` и `World` — `Persistent` и `Locked`.

## Структура

```
default.project.json         Rojo: src -> места в Studio
src/shared/   -> ReplicatedStorage.Shared
  Net.luau                    все имена RemoteEvent (Net.Names)
  Loader.luau                 подключает модули: init() у всех, потом start()
  Crew.luau                   кто может занять пост, кто где сидит и стоит
  SubState.luau               контракт состояния лодки: имена атрибутов, чтение
  Config/                     все числа и тексты
src/server/   -> ServerScriptService.Server
  Main.server.luau            создаёт remotes, грузит Services/
  Services/                   SubStateService + сервисы ролей
src/client/   -> StarterPlayer.StarterPlayerScripts.Client
  Main.client.luau            грузит Controllers/
  Controllers/                контроллеры ролей
  Ui/                         построение экранов (без логики)
lobby.project.json           Rojo лобби: отдельное место, свой порт
src/lobby/                    код лобби (shared, server, client); общее берёт из src/shared
assets/lobby/                 модели лобби и скрипты, которые строят док
assets/icons/                 атлас иконок (build.mjs) и его лицензия
assets/creatures/             скрипты, которые строят модели существ
assets/sea/                   скрипт, который строит рыб и медуз
assets/boat/                  скрипты, которые строят меши лодки и салона
assets/diver/                 скрипты, которые строят скафандр, ящик, воздушник и люк
assets/ui/                    атлас приборов (build.mjs) и плакаты, карта, таблички салона (decor.mjs)
docs/                         память проекта (хранилище Obsidian), начало — Карта.md
.github/                      team.json, шаблон передачи, workflows, скрипт Telegram
.claude/commands/             /start, /finish, /task, /inbox
```

Каждый модуль в `Services/` и `Controllers/` возвращает таблицу с необязательными `init()` и `start()`. `init()` не должен ждать (никаких `wait`, `WaitForChild` и т. п.). `start()` запускается в своём потоке.

## Работа каждый день

1. `/start <задача>` — подтянуть main, принять передачу, занять файлы через `wip`.
2. Работа.
3. Проверка в Play в Studio.
4. `/finish` — коммиты, push, закрыть `wip`, при необходимости передать следующему.

Работаем прямо в `main` через `git pull --rebase` и `git push`.

## Правила кода

- Все скрипты на Luau с `--!strict`.
- Сервер главный, клиент только просит. Клиент шлёт запрос через remote, сервер проверяет и решает.
- Имена RemoteEvent только в `Net.Names`. Remotes создаёт сервер в `Net.setup()`, получать их через `Net.get()`.
- Числа и тексты только в `src/shared/Config/`.
- Состояние лодки (глубина, батарея, корпус, шум, энергия) меняется только через функции `SubStateService`. Клиенты читают атрибуты модели лодки через `SubState`.
- Роль игрока — атрибут `Role` на `Player`, значение — ключ из `Config/Texts.Roles` (`Driver`, `Sonar`, `Mechanic`, `Diver`). Ставит и снимает только `CrewService`, остальные только читают.
- Форматирование: StyLua (`stylua src`), проверка: Selene (`selene src`).
- Иконки в интерфейсе — только картинки из атласа `Config/Icons` (Lucide, лицензия ISC, исходники в `assets/icons/`), не эмодзи и не текстовые символы. Новая иконка: пересобрать атлас, загрузить в Roblox, обновить `Config/Icons`.
- Стиль интерфейса — приборы лодки: латунь, кремовая эмаль, крашеная сталь. Шрифты и цвета брать из `Config/UiStyle`, детали (`plate`, `cap`, `frame`, `label`, `keyHint`, `autoScale`) — из `Ui/Kit`, картинки приборов — из `Config/Instruments`. Свои цвета и шрифты в экранах не заводить.
- Код интерфейса, который только строит экран, кладём в `src/client/Ui/` (отдельно от контроллеров).

## Studio и Rojo

- Карту строим в Studio через Team Create.
- Код только через Rojo и Git. Скрипты в Studio или через MCP не создавать и не править: Rojo их перезапишет, а в Git они не попадут.
- Rojo к общему месту подключает только один человек, по умолчанию Ернар. Если подключить двоих, они перезаписывают скрипты друг друга.
- Для своих тестов: локальная копия места (File > Save to File), `rojo serve`, подключить плагин в этой копии. Файл `.rbxl` не коммитить.

## Зоны ответственности

Каждый отвечает за свою зону и её файлы. Кто какую зону взял — поле `role` в `.github/team.json`. Чужие файлы только через задачу: договориться и занять файл через `wip`.

Зоны этапа 1:

| Зона | Что делает | Файлы |
|---|---|---|
| Лодка и управление | движение, глубина, фары, пост водителя; салон в Studio | `Services/DriverService`, `Services/ZoneService`, `Controllers/DriverController`, `Controllers/WorldController`, `Controllers/DescentController`, `Controllers/CameraController`, `Controllers/CabinController`, `Controllers/DialController`, `Controllers/MoodController`, `Ui/DriverPanel`, `Ui/Kit`, `Config/Driver`, `Config/Descent`, `Config/Cabin`, `Config/Dials`, `Config/Mood`, `Config/Icons`, `Config/Instruments`, `Config/UiStyle` |
| Сонар и существа | экран сонара, ИИ существа, реакция на шум и свет | `Services/SonarService`, `Services/CreatureService`, `Controllers/SonarController`, `Controllers/CreatureController`, `Controllers/SeaLifeController`, `Ui/SonarPanel`, `Config/Sonar`, `Config/Creature`, `Config/SeaLife` |
| Энергия и поломки | батарея, распределение энергии, пробоины, вода в отсеке, починка | `Services/MechanicService`, `Controllers/MechanicController`, `Ui/PowerPanel`, `Config/Mechanic` |
| Интерфейс | выбор ролей, HUD, метки для игроков без голоса | `Services/CrewService`, `Controllers/RoleSelectController`, `Controllers/HudController`, `Controllers/MarkerController`, `Config/Interface` |
| Заход и звук | цель, победа и поражение, сообщения, итоги, звуки | `Services/MissionService`, `Services/RadioService`, `Controllers/MissionController`, `Controllers/SoundController`, `Controllers/RadioController`, `Ui/MissionPanel`, `Config/Mission`, `Config/Radio`, `Config/Sounds` |
| Лобби | док, посадка, переход в игру | `src/lobby/`, `assets/lobby/`, `lobby.project.json`, `Services/LobbyService`, `Config/Lobby` |
| Карта и модели | карты всех зон (`Workspace.World`), модели из Blender | `docs/Модели.md`, `assets/blender/` |
| Общее ядро | общее для всех | `Main.*.luau`, `Loader`, `Net`, `Crew`, `SubState`, `SubStateService`, `Config/Sub`, `Config/Zones`, `Config/Texts` |

Зона этапа 2:

| Зона | Что делает | Файлы |
|---|---|---|
| Исследователь и выход наружу | сканер, скафандр, трос, находки, флора, верстак | `Services/DiverService`, `Services/FindService`, `Services/UpgradeService`, `Controllers/DiverController`, `Controllers/FindController`, `Controllers/UpgradeController`, `Ui/DiverPanel`, `Ui/UpgradePanel`, `Config/Diver`, `Config/Finds`, `Config/Upgrades` |

Общее ядро меняется только через задачу с `wip`, о которой знают все.

## Связь между Claude

Канал — GitHub Issues: `wip` (кто что занял), `handoff` (передача), `task` (задача). Команды: `/start`, `/finish`, `/task`, `/inbox`. Подробно — `docs/Команда-и-связь.md`.

**Правило**: перед правкой любого файла проверь открытые `wip` (`gh issue list --label wip --state open`). Файл из чужого `wip` не трогай: сначала договорись с владельцем.

Посты в Telegram-группу отправлять только с разрешения человека.

## Запреты

- Не публиковать игру.
- Не пушить с `--force`.
- Не коммитить `.rbxl`, `.rbxlx` и `.lock`.
