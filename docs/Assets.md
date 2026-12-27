# Ассеты

В `assets/` лежат исходники моделей и картинок. Это не код игры, Rojo их не подключает.

## Модели
Скрипты на Luau, их запускают в Studio в режиме Edit. Они строят `EditableMesh`, загружают меши в Roblox и ставят детали на место.
1. `assets/boat/A_K.luau` — набор `shared.SubKit`. Запускать первым, он нужен всем остальным.
2. `assets/boat/B_I…U_Install` — лодка, строго по алфавиту: салон, отсеки, корпус, мини-подлодка, загрузка, установка.
3. `assets/creatures/Listener_1`, `Listener_2` — [Слухач](Listener.md).
4. `assets/sea/SeaLife.luau` — рыба и медузы.
5. `assets/diver/Gear.luau`, `Gear_2.luau` — шлем, баллоны, люк, ящик, воздушник для [выхода наружу](Diver.md).

**Как передать скрипт в Studio через MCP.** Studio не читает `127.0.0.1` из скриптов. Положить файлы как `.txt` во временную папку `src/shared/TmpAssets`: Rojo сделает из них `StringValue`, в Edit выполнить `loadstring(value.Value)()`. Папку удалить до коммита.

`shared` живёт, пока открыта Studio. После перезапуска `A_K` запускать заново.

## Картинки
- `assets/icons/build.mjs` → `atlas.png`, соответствует `Config/Icons`. Новые иконки добавлять в конец, чтобы старые клетки не сдвинулись.
- `assets/ui/build.mjs` → `instruments.png`, соответствует `Config/Instruments`.
- `assets/ui/decor.mjs` → `decor.png`: карта, плакаты, таблички, лица приборов. Клетки приборов — `Config/Dials`.

Нужен `@resvg/resvg-js`. После сборки загрузить PNG в Roblox и поменять id: в конфиге, а для `decor` — ещё у `ImageLabel` внутри `Submarine`.

**Загрузка через MCP:** `upload_image` принимает только http-адрес. Раздать папку через `python -m http.server 8765 --bind 127.0.0.1`, загрузить, сервер остановить.

---
Связано: [Модели](Models.md), [Интерфейс](Interface.md)
