--!strict
-- One dive: the signals to record in every zone, how it ends, and every text about it. See CLAUDE.md.

export type Signal = {
	id: string,
	position: Vector3?, -- world coordinates (Workspace.World)
	marker: string?, -- or the name of a part in World.Markers
	title: string,
	record: string, -- what the crew hears
}

local light: { Signal } = {
	{
		id = "Boat",
		position = Vector3.new(28, -48, -210),
		title = "ЗАПИСЬ 1. ШЛЮПКА",
		record = "«Сонар не включаем. Оно плывёт на звук. Гребём молча»",
	},
	{
		id = "Bell",
		position = Vector3.new(18, -168, -560),
		title = "ЗАПИСЬ 2. ВОДОЛАЗНЫЙ КОЛОКОЛ",
		record = "«Снаружи стучат. Просят открыть. Голосом Миши. Миша сидит рядом со мной»",
	},
	{
		id = "Post",
		position = Vector3.new(-14, -197, -700),
		title = "ЗАПИСЬ 3. ГРАНИЦА ОТРАДЫ",
		record = "«Всем лодкам. Город закрыт. Если попросит о помощи — не отвечайте ему»",
	},
}

local twilight: { Signal } = {
	{
		id = "Wreck",
		marker = "Parking",
		title = "ЗАПИСЬ 4. ЛОДКА № 3",
		record = "«Мы ответили. Оно сказало спасибо голосом капитана. Капитан стоял рядом и молчал»",
	},
}

return table.freeze({
	-- By zone id (Config/Zones)
	Signals = table.freeze({
		Light = table.freeze(light),
		Twilight = table.freeze(twilight),
	}) :: { [string]: { Signal } },

	-- Recording: the boat holds still next to the signal while someone listens at the sonar.
	RecordRange = 75, -- studs from the boat to the signal
	RecordMaxSpeed = 2, -- studs per second
	RecordTime = 22, -- seconds
	RecordDecay = 0.02, -- progress lost per second when the crew breaks off

	-- Start: the dive begins when the boat leaves the pier.
	StartDistance = 6, -- studs from the pier
	-- Home: the crew wins when the boat surfaces at the pier with all records.
	HomePosition = Vector3.new(0, 0, 0),
	HomeRange = 60,
	HomeDepth = 6,

	-- Danger grows with every record; the way home is the worst. Index: signals done + 1.
	Danger = table.freeze({ 0.7, 1, 1.25, 1.5 }),
	-- A smaller crew gets a calmer sea. Index: players on board.
	CrewEase = table.freeze({ 0.6, 0.75, 0.9, 1 }),

	ResultTime = 14, -- seconds the result stays on screen before the next dive
	UpdateInterval = 0.25,

	Texts = table.freeze({
		-- Goal line under the compass
		Ready = "Сядьте за штурвал и отведите лодку от причала",
		Search = "Найдите сигнал %d из %d. Акустик слышит, откуда он идёт",
		Near = "Сигнал рядом. Остановите лодку и слушайте у сонара",
		Recording = "Идёт запись. Не шумите",
		Passage = "Записи у вас. Найдите обрыв и встаньте над ним: акустик слышит, где он",
		Descent = "Лодка уходит вниз. Заделайте пробоины, пока есть время",
		Return = "Все записи у вас. Вернитесь к причалу и всплывите",
		Won = "ВЫ ВЕРНУЛИСЬ",
		LostTitle = "ЛОДКА НЕ ВЕРНУЛАСЬ",
		Lost = table.freeze({
			Hull = "Корпус не выдержал",
			Air = "В отсеках кончился воздух",
		}),
		WonText = "Три записи доставлены на берег. Отрада всё ещё подаёт сигнал",
		WonDeepTitle = "ПУТЬ ВНИЗ НАЙДЕН",
		WonDeep = "Записи собраны, край Тьмы найден. Дальше экипаж пока не спускался",
		ResultTime = "Время под водой",
		ResultSignals = "Записи",
		ResultHull = "Корпус",
		ResultPings = "Импульсы сонара",
		NextDive = "Новое погружение через %d",
		NextTry = "Снова от последнего спуска через %d",

		-- Short messages. Keys are sent with Net.Names.Message.
		Messages = table.freeze({
			Start = "Погружение началось. Следите за тишиной",
			Passage = "Дальше только вниз. Ищите обрыв",
			Descent = "Дна не видно. Лодка уходит в темноту",
			DescentDiver = "Водолаз снаружи. Заберите его, прежде чем спускаться",
			DescentRest = "Руль свободен. Чините корпус и собирайте улучшения",
			Arrived = "Спуск окончен. %s",
			ExitDescent = "Лодка падает. Выйти нельзя",
			Leak = "Пробоина! Кто-то должен заделать её",
			Hit = "Удар по корпусу",
			Scrape = "Лодка задела скалу",
			NoRoomRise = "Здесь тесно. Всплывите выше, чтобы развернуться",
			NoRoomBack = "Здесь тесно. Отойдите от стены, чтобы развернуться",
			CreatureNear = "За бортом что-то движется",
			CreatureHunt = "Оно кружит рядом. Заглушите лодку или светите на него",
			CreatureLost = "Оно потеряло вас",
			CreatureScared = "Свет его отогнал",
			ScanStart = "Сканирование. Подпустите его ближе и держитесь",
			ScanFail = "Рядом никого нет",
			ScanDone = "Слухач. Слеп, идёт на звук, боится света фар",
			ExitSpeed = "Лодка идёт. Выйти можно, только когда она стоит",
			ExitEarly = "Сначала отойдите от причала",
			ExitFlooded = "Шлюзовая затоплена",
			ExitBlocked = "Снаружи скала. Пусть водитель отойдёт от неё",
			ExitBusy = "Все скафандры заняты",
			ExitAir = "Баллоны ещё не заправлены",
			DiverOut = "%s за бортом. Держите лодку на месте",
			DiverIn = "%s снова на борту",
			DiverSignalPull = "%s: тяните меня, подойдите ближе!",
			DiverSignalDanger = "%s: здесь опасно!",
			DiverSignalFound = "%s: нашёл, стойте здесь",
			DiverParts = "Принесли деталей: %s. Верстак в шлюзовой",
			DiverTow = "Водолаз на тросе! Стоп машина",
			DiverLowAir = "У водолаза мало кислорода",
			DiverDanger = "Водолаз задыхается!",
			DiverBlackout = "%s без сознания. Лебёдка втянула его в шлюз",
			CreatureDiver = "Оно услышало водолаза. Замрите или прижмитесь к лодке",
			DiverHit = "Оно ударило водолаза",
			HandsFull = "Больше не унести. Отнесите детали в лодку",
			UpgradeHull = "Корпус усилен",
			UpgradeLights = "Фары усилены",
			UpgradeOxygen = "Скафандры и трос улучшены",
			LowBattery = "Батарея садится",
			NoBattery = "Батарея пуста",
			LowAir = "Мало воздуха. Дайте энергию на кислород",
			-- Radio (RadioService); %s is a name from the crew
			RadioOn = "Рация включилась сама. Снаружи её слышно",
			RadioCall1 = "Рация: «Лодка, слышу вас. Ответьте, и я покажу дорогу»",
			RadioCall2 = "Рация: «Говорит Отрада. У нас темно. Просто ответьте»",
			RadioCall3 = "Рация: «Это %s. Я снаружи. Откройте шлюз»",
			RadioOff = "Рация выключена",
			RadioAnswered = "Рация: «Спасибо. Теперь я знаю, где вы». Метка стоит на компасе",
			Voice = "Рация: «Помогите. Мы ещё живы. Вернитесь». Это ваш голос",
		}),
	}),
})
