# <img src="art/logo.svg" width="48" height="48" align="absmiddle" alt=""> Бережск • Вечерняя линия

[![CI](https://github.com/iskanye/metro-game/actions/workflows/ci.yml/badge.svg)](https://github.com/iskanye/metro-game/actions/workflows/ci.yml)

Вечерняя прогулка по метро вымышленного российского города. На «Заречье» уходит за горизонт солнце. Можно сесть у окна, доехать до конечной или пропустить поезд и отправиться искать киноархив.

![Открытая станция «Заречье» на закате](.github/zarechye.png)

Из пяти станций только «Заречье» находится над землёй. С запада поезда выходят из тоннеля на мост через Бережку, с востока подходят к станции по эстакаде над жилыми кварталами. Два крайних перегона целиком проходят под землёй. На западе в свете редких ламп видна кирпичная кладка, на востоке тоннель ныряет под старый город и поднимается к конечной. Поезда идут в обе стороны по расписанию. Поездка по всей линии занимает около 12 минут.

На «Заводской» кирпичные опоры идут по центру платформы. Между ними стоят двусторонние скамейки. Лестница в западном торце ведёт к проходной. На «Заречье» к Речному парку можно подняться с открытой террасы, а на «Бассейне» выход на набережную находится на переходе над поездами.

У двух станций есть верхние вестибюли с кассами. На «Малахитовой» эскалаторы начинаются в восточном торце зелёной колоннады, на «Площади Мира» — в западном торце зала под люстрами. Встаньте на ленту под зелёной стрелкой. До верха она довезёт примерно за 43 и 50 секунд соответственно. Можно идти по ходу движения.

Наверху на «Малахитовой» следуйте за зелёными полосами вдоль мозаики. На «Площади Мира» обойдите круглую кассу под люстрой. Один сводчатый коридор ведёт к театру, другой — к площади. Прогулка заканчивается у дверей.

В служебных помещениях ищите кнопку с бирюзовой подсветкой и нажимайте E. На «Заводской» у ремонтной тележки загораются фары, и она трогается с места. На «Заречье» за стрелкой радара тянется зелёный след. В киноархиве «Площади Мира» можно сесть перед экраном и посмотреть фильм. Повторное нажатие E останавливает механизм и возвращает дежурный свет.

В тоннелях есть ещё 12 мастерских и технических помещений. Подсветите путь фонариком по L. В сортировочной можно запустить ленту с посылками, в монтажной проследить за плёнкой между катушками, а в узле задвижек увидеть поток воды в смотровых трубках и движение стрелок манометров.

На линии чередуются три поколения поездов. У старых бордовых вагонов деревянные скамьи, у синих — мягкие рыжие сиденья, у новейшей «Волны» — синие кресла и жёлтые поручни. В каждом составе три вагона одной модели.

## Запуск

1. Установите [Godot 4.7.2 Standard](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable).
2. Склонируйте репозиторий командой `git clone https://github.com/iskanye/metro-game.git`.
3. Импортируйте `metro-game/project.godot` в Godot, дождитесь импорта ресурсов и нажмите F5.

Начальная станция — «Заречье». Обернитесь у перехода, чтобы найти схему, справочник и витрину для коллекции. Соберите 15 значков, чтобы получить золотой проездной. Подсказки есть на обороте стенда.

| Действие | Клавиатура и мышь | Геймпад (Xbox / PlayStation) | Сенсорный экран |
| --- | --- | --- | --- |
| Идти | WASD | Левый стик | Сдвиньте палец в нужную сторону на левой половине экрана и удерживайте |
| Ускорить шаг | Shift | Удерживайте RT / R2 | Отведите палец дальше от точки касания |
| Осмотреться | Мышь | Правый стик | Ведите пальцем по правой половине экрана |
| Приблизить | Правая кнопка мыши | Удерживайте LT / L2 | Удерживайте палец справа, затем можно вести им для обзора |
| Подобрать значок, включить экспонат или нажать кнопку | E | A / × (снизу) | Коротко коснитесь экрана справа |
| Сесть или встать | F | X / □ (слева) | Коротко коснитесь экрана слева |
| Фонарь | L | Y / △ (сверху) | Коснитесь правого верхнего угла |
| Пауза или продолжение | Esc | Start, Menu или Options | Коснитесь левого верхнего угла |
| Выйти из игры | Q на паузе | На паузе удерживайте B / ○ (справа) две секунды | Закройте приложение |

Геймпад можно подключить и во время игры. Чем дальше отклонён левый стик, тем быстрее шаг. Правым стиком можно осматриваться на ходу и сидя. Пока геймпад подключён, справочник «Заречья» показывает раскладку кнопок.

На сенсорном экране можно идти и осматриваться одновременно. Каждый палец сохраняет свою роль, даже если пересечёт середину экрана. Чтобы остановиться или убрать приближение, отпустите соответствующий палец. Без геймпада справочник на сенсорном экране показывает жесты.

[Подробнее о поездках, источниках звука и текстурах](CREDITS.md)

## Скриншоты

[<img src=".github/zavod.jpg" width="49%" alt="Центральный ряд опор под фермами «Заводской»">](.github/zavod.jpg)
[<img src=".github/malachite.jpg" width="49%" alt="Зелёные колонны центрального зала «Малахитовой»">](.github/malachite.jpg)
[<img src=".github/carriage.jpg" width="49%" alt="Салон вагона с деревянными скамьями и видом на Бережку">](.github/carriage.jpg)
[<img src=".github/bridge.jpg" width="49%" alt="Мост через Бережку на закате">](.github/bridge.jpg)
[<img src=".github/pool.jpg" width="49%" alt="Лестница к переходу над путями на «Бассейне»">](.github/pool.jpg)
[<img src=".github/peace.jpg" width="49%" alt="Пилоны и люстры станции «Площадь Мира»">](.github/peace.jpg)
[<img src=".github/escalator.jpg" width="49%" alt="Подъём на эскалаторе «Малахитовой»">](.github/escalator.jpg)
[<img src=".github/vestibule.jpg" width="49%" alt="Касса в ротонде «Площади Мира»">](.github/vestibule.jpg)
[<img src=".github/gallery.jpg" width="49%" alt="Пешеходная галерея к улице Геологов">](.github/gallery.jpg)
[<img src=".github/theatre.jpg" width="49%" alt="Сводчатый проход к театру">](.github/theatre.jpg)
[<img src=".github/radar.jpg" width="49%" alt="Радар над Бережкой">](.github/radar.jpg)
[<img src=".github/archive.jpg" width="49%" alt="Сеанс в киноархиве «Площади Мира»">](.github/archive.jpg)
[<img src=".github/tunnel.jpg" width="49%" alt="Дежурный свет на перегоне">](.github/tunnel.jpg)
[<img src=".github/torch.jpg" width="49%" alt="Тот же участок с включённым фонариком">](.github/torch.jpg)
[<img src=".github/valve.jpg" width="49%" alt="Манометр и смотровая трубка в узле задвижек">](.github/valve.jpg)
[<img src=".github/parcels.jpg" width="49%" alt="Лента с посылками в сортировочной">](.github/parcels.jpg)
[<img src=".github/shunter.jpg" width="49%" alt="Маневровый тягач на поворотном круге">](.github/shunter.jpg)
[<img src=".github/armature.jpg" width="49%" alt="Дуга над обмоткой между фарфоровыми изоляторами">](.github/armature.jpg)
[<img src=".github/reservoir.jpg" width="49%" alt="Наполнение резервуара через два патрубка">](.github/reservoir.jpg)
[<img src=".github/splicer.jpg" width="49%" alt="Плёнка на монтажном столе">](.github/splicer.jpg)

## Разработка

В [world/Evening.tscn](world/Evening.tscn) собраны основные сцены и связи сигналов. Чтобы редактировать карту, откройте [world/Line.tscn](world/Line.tscn). В редакторе сразу видно «Заречье» и мост. У остальных станций и перегонов стоят маркеры. В поле `Scene Path` каждого маркера указан путь к сцене. Для правки откройте соответствующую сцену из [stations](stations), [ambience](ambience) или [rail/stretches](rail/stretches). При запуске [line_sections.gd](world/line_sections.gd) загружает их до инициализации поездов и табло. [AGENTS.md](AGENTS.md) описывает порядок работы и договорённости по игре.

| Что меняем | Где искать |
| --- | --- |
| Игровое время, пауза, порядок обновления мира | [world/metro.gd](world/metro.gd) |
| Закатный свет и тени | [world/Sky.tscn](world/Sky.tscn), [shaders/occlusion.gdshader](shaders/occlusion.gdshader) и [shaders/column.gdshader](shaders/column.gdshader) |
| Игрок, камера, посадка, лестницы и ходьба по путям | [player/Walker.tscn](player/Walker.tscn) и [player/walker.gd](player/walker.gd) |
| Геймпад, сенсорное управление и памятка на стенде | [player/gamepad.gd](player/gamepad.gd), [player/touch.gd](player/touch.gd) и [collection/ControlsGuide.tscn](collection/ControlsGuide.tscn) |
| Трасса, уклоны и положение колей | [rail/line.gd](rail/line.gd), [rail/alignment.gd](rail/alignment.gd) и [rail/stretches](rail/stretches) |
| Рельсы, тоннели, эстакады и мост | [rail/Track20.tscn](rail/Track20.tscn), [rail/Tunnel20.tscn](rail/Tunnel20.tscn), [rail/Viaduct.tscn](rail/Viaduct.tscn) и [rail/Bridge.tscn](rail/Bridge.tscn) |
| Светильники, въезды в тоннель и проходы к служебным комнатам | [rail/TunnelLamp.tscn](rail/TunnelLamp.tscn), [rail/Portal.tscn](rail/Portal.tscn) и [rail/rooms/Chamber.tscn](rail/rooms/Chamber.tscn) |
| Оба направления, расписание, двери и табло | [rail/Run.tscn](rail/Run.tscn) и [rail/schedule.gd](rail/schedule.gd) |
| Табло на платформе, подвесы и указатели у входа | [DepartureBoard.tscn](stations/DepartureBoard.tscn), [SignHangers.tscn](stations/SignHangers.tscn) и [ToTrains.tscn](stations/ToTrains.tscn) |
| Лестницы к выходам и переход над путями | [WorksExit.tscn](stations/WorksExit.tscn), [QuayExit.tscn](stations/QuayExit.tscn), [TideHall.tscn](stations/TideHall.tscn) и [UpperStair.tscn](stations/UpperStair.tscn) |
| Верхние вестибюли и движение эскалаторов | [JadeExit.tscn](stations/JadeExit.tscn), [PalaceExit.tscn](stations/PalaceExit.tscn), [JadeVestibule.tscn](stations/JadeVestibule.tscn), [PalaceVestibule.tscn](stations/PalaceVestibule.tscn) и [escalator.gd](stations/escalator.gd) |
| Свет на лестницах и отсечение скрытых объектов | [StairLight.tscn](stations/StairLight.tscn), [ConcourseOccluders.tscn](stations/ConcourseOccluders.tscn) и [EndWalls.tscn](stations/EndWalls.tscn) |
| Пассажирские составы | [ArchiveTrain.tscn](rail/stock/ArchiveTrain.tscn), [ClassicTrain.tscn](rail/stock/ClassicTrain.tscn) и [LagoonTrain.tscn](rail/stock/LagoonTrain.tscn) |
| Переходы между вагонами, кабины, двери и номера | [rail/Train.tscn](rail/Train.tscn), [Cab.tscn](rail/stock/Cab.tscn) и [rail/train.gd](rail/train.gd) |
| Служебный состав и ответвления в тоннелях | [Service.tscn](rail/stock/Service.tscn) и [rail/rooms](rail/rooms) |
| Вестибюли, платформы, экспонаты и служебные комнаты | [stations](stations), [stations/details](stations/details), [stations/service](stations/service) |
| Входы у путей, помещения и механизмы | [Access.tscn](rail/rooms/Access.tscn), [rail/rooms](rail/rooms), [stations/service](stations/service) и [motion.gd](rail/rooms/motion.gd) |
| Значки, стенд, золотой проездной и сохранение | [collection/Tour.tscn](collection/Tour.tscn) и [collection/album.gd](collection/album.gd) |
| Виды города, движение машин, звуки и объявления | [ambience](ambience), [sound/Audio.tscn](sound/Audio.tscn) и [sound/soundscape.gd](sound/soundscape.gd) |
| Модели, материалы, схемы и общие шейдеры | [models](models), [surfaces](surfaces), [art](art), [shaders](shaders) |

Исходники для Blender 4.5 находятся в [models/source](models/source). В `Fleet.blend` откройте коллекцию нужного вагона с пометкой `complete`. В `City.blend` собраны городские объекты и убранство станций, в `Workshop.blend` — экспонаты и оборудование. В `Line.blend` находятся секции архитектуры и пути. В [Stations.blend](models/source/Stations.blend) собраны [модели выходов, эскалаторов, скамеек и опор](stations/models). Здесь же находятся архитектура служебных помещений и подвижные части механизмов. Имена коллекций совпадают с именами GLB. Включайте коллекции в Outliner по одной, поскольку отдельные детали хранятся в локальных координатах.

Blender для запуска игры не требуется. В сценах используются GLB и готовые сетки `ArrayMesh` из каталогов `meshes`. Имя коллекции в `Line.blend` соответствует имени ресурса без расширения. Материалы секций назначены в `.tscn` по порядку поверхностей. При обновлении кабины сохраните порядок материалов кузова и огней, а также цветовой атрибут `Pigment`.

У моделей служебных помещений развёртка и цвет вершин сохранены в GLB. В цвет вершин стен и машин запечены контактные тени. В `.glb.import` имена материалов связываются с картами из [surfaces](surfaces) через внешние ресурсы `.tres`. Для материалов `Rubber001`, `Dial` и `Sight` в [rail/rooms](rail/rooms) есть отдельные шейдеры.

В [Instruments.blend](models/source/Instruments.blend) собраны приборы остальных 15 помещений. При экспорте сохраните порядок поверхностей. Первая использует `Metal009`, второй назначается шейдер через `surface_material_override/1` в сцене комнаты. Дальность показа прибора ограничена 24 метрами. Укажите его узел `MeshInstance3D` в поле `instrument` у `Apparatus`. [Контроллер](rail/rooms/motion.gd) передаёт шейдерам время работы в секундах через `drive.x` и смещение по оси движения в метрах со знаком через `drive.y`. При остановке оба значения сбрасываются.

В [перегонах](rail/stretches) узлы East и West содержат секции по 100 м. Координата X задаёт положение вдоль линии по расписанию. При открытии сцены скрипт `alignment.gd` подгоняет полотно, тоннели и ограждения по профилю `Route.point()` с шагом 20 м. Тот же профиль задаёт движение вагонов и высоту прохода на путях.

[Tunnel100.tscn](rail/Tunnel100.tscn) объединяет пять отрезков круглого тоннеля и освещение. Сцены `Section0`–`Section3` задают отделку и цвет света. Узлы `Portals` есть только на подходах к «Заречью». Координаты въездов должны совпадать с `WEST_PORTAL` и `EAST_PORTAL` в `rail/line.gd`. На первых 22 метрах тоннеля плавно гаснут фоновый свет и подсветка тумана. У служебных комнат средний отрезок заменён расширенной камерой с боковым выходом.

В служебных помещениях узел `Apparatus` входит в группу `machines`. Положение `Switch` задаёт точку взаимодействия. Узел `Moving` вращается со скоростью `angular_speed` и перемещается на расстояние `stroke` за половину цикла.

При переносе станции сверьте её координаты в `STOPS` и `Line/Stations`, положение значков в [Tour.tscn](collection/Tour.tscn) и примыкание моста. Порядок значков важен для сохранений. На пассажирской [схеме](art/Berezhsk.svg) станции расположены в один ряд. Чтобы обновить все полосы на платформах и в поездах, выполните `godot --script res://art/print_strips.gd` в графическом режиме из корня проекта. В игре используются готовые PNG.

На открытых участках солнце освещает объекты со слоем `Sunlight`. Для целой ветки сцены добавьте её корень в группу `sunlit`. При запуске игры дочерние модели получат этот слой. Тени вагонов от солнца задают упрощённые формы `SunShadow`. Фонарь использует геометрию первого слоя, чтобы свет проходил через открытые двери.

У [верхнего марша](stations/UpperStair.tscn) начало координат находится у нижней ступени. Марш поднимается вдоль локальной оси −Z к маркеру `Landing`. Боковые ограждения действуют на обоих уровнях, перила перехода и кассы используют слой 8. У эскалатора маркер находится внутри узла `Drive`. Длина наклона определяет время поездки. Обе ленты смещаются на один шаг ступени и возвращаются в начало цикла у гребёнок.

При переносе стен или лестниц проверьте, что объёмы `OccluderInstance3D` остаются внутри непрозрачных стен и перекрытий. Сцену `EndWalls.tscn` используют только четыре крытые станции. У табло в сценах платформ `metadata/stop` задаёт индекс станции, а `metadata/line` — путь (0 или 1). Высота подвесов задаётся масштабом узла `Hangers` по оси Y.

Для локальных проверок нужны Bash, Make, Python и Godot. Установите инструменты GDScript в виртуальное окружение из корня проекта.

```sh
python3 -m venv .venv
source .venv/bin/activate
python -m pip install gdtoolkit==4.8.0
make style
make test
```

Для полного прогона установите также [actionlint](https://github.com/rhysd/actionlint/releases/tag/v1.7.12) и [ShellCheck](https://www.shellcheck.net/), затем выполните `make check`. Если Godot отсутствует в PATH, передайте путь к исполняемому файлу. На macOS подойдёт `make check GODOT=/Applications/Godot.app/Contents/MacOS/Godot`.

| Команда | Что делает |
| --- | --- |
| `make format` | Форматирует все GDScript-файлы, включая тесты |
| `make style` | Проверяет форматирование, правила gdlint и пробельные ошибки в индексе Git |
| `make workflow` | Проверяет конфигурацию GitHub Actions через actionlint и тестовый скрипт через ShellCheck |
| `make test` | Импортирует проект, запускает игровые тесты, собирает и запускает пакет PCK |
| `make check` | Запускает все три проверки |

Используйте табуляцию для отступов, LF для переводов строк и до 100 символов в строке GDScript. Общие настройки находятся в [.editorconfig](.editorconfig).

[GitHub Actions](.github/workflows/ci.yml) запускает проверки при push и создании или обновлении pull request. [Игровые тесты](tests/metro.gd) моделируют час движения на каждой станции, проверяют ширину колеи и стыки, проезд по мосту и укрытие на повороте, двери, посадку, переходы, эскалаторы, посадку с обеих сторон скамейки, тоннели, служебные комнаты и восстановление коллекции. Они используют отдельное сохранение. Проверка PCK проходит без графического окна и не оценивает качество изображения и звука.
