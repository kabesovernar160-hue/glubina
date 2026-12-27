# Код

## Как подключается
Rojo: `src/shared` → `ReplicatedStorage.Shared`, `src/server` → `ServerScriptService.Server`, `src/client` → `StarterPlayerScripts.Client`.

`Main` на каждой стороне зовёт `Loader.run`: сначала `init()` у всех модулей по алфавиту (ждать нельзя), потом `start()` у каждого в своём потоке. Новый файл в `Services/` или `Controllers/` подхватится сам.

## Состояние лодки
Лежит атрибутами на модели `Workspace.Submarine`, поэтому клиентам не нужны события.
- Менять — только функциями `SubStateService`.
- Читать — через `Shared/SubState`: `read()` даёт снимок, `water`, `phase`, `isDiving`, `course`, `worldPosition`, `worldToCabin`, `cabinToWorld`, `parts`, `upgrade`, `leakPoints`, `zone`, `signal`, `heightAboveMap`.
- Список атрибутов — `SubState.Attributes`.
- Зоны: `Zone` (id из `Config/Zones`), `Meters` (показание глубиномера), `Signal` (точка следующей записи или пути вниз), `DescentStart` (время сервера, когда начался спуск; пусто — спуска нет).

Отдельно: `Open` на точках пробоин, `Calling` на рации, `ScanProgress` на `PostDiver`, `Position` и `State` на `ReplicatedStorage.Creatures.Listener`; `Kind`, `Position`, `Ready`, `Amount` на `ReplicatedStorage.Finds.*`; `Outside`, `SuitAir`, `Carried`, `HatchSide` на `Player` (ставит `DiverService`).

## События
Все имена в `Net.Names`, создаёт сервер в `Net.setup()`, брать через `Net.get()`.
- Клиент просит: `RequestDriveInput`, `RequestLights`, `RequestPing`, `RequestCourse`, `RequestPowerSplit`, `RequestCollect`, `RequestEnter`, `RequestSignal`, `RequestUpgrade`, `RequestRole`. Сервер проверяет место, роль и числа.
- Сервер сообщает: `SonarEcho`, `Cue` (звук), `Message` (ключ текста из `Config/Mission.Texts.Messages`, второй аргумент — имя для `%s`).

## Кто от кого зависит на сервере
```
SubStateService
├ ZoneService ── FindService, MissionService
└ DriverService
  └ MechanicService
    └ CreatureService
      ├ RadioService ── SonarService
      └ DiverService
        └ FindService
UpgradeService — только SubStateService
CrewService — ни от кого, роли при новом заходе остаются
MissionService — знает всех, все сбрасывает
```
Зависимость идёт только вниз по схеме. В обратную сторону сообщать через колбэк, как `DriverService.onImpact` или `CreatureService.onDiverHit`, иначе `require` зациклится.

## Кто может работать на посту
`Shared/Crew`: `canUse` (роль или роль никем не занята), `isSeatedAt`, `isNear`. Сервер проверяет всегда, даже если клиент уже проверил.

## Рисовать каждый кадр
`GlubinaOutsideView` — камера снаружи, `Camera + 1`. `GlubinaDiverView` — вид водолаза поворачивается вместе с миром, `Camera - 1`. `GlubinaMood` — крен, `Camera + 2`, после камеры.

---
Связано: [Движение и мир](World.md), [Интерфейс](Interface.md), [Проверка в Studio](Testing.md)
