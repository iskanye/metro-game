# Бережск • Вечерняя линия

Бережск и его метрополитен вымышлены. Архитектура пяти станций вдохновлена разными эпохами советского и российского метро.

[Логотип](art/logo.svg) создан для игры. [Скриншоты](README.md#скриншоты) сняты в Godot в сцене [Evening](world/Evening.tscn). Логотип и скриншоты используются на условиях проекта.

## Записи Московского метрополитена

Три полевые записи с [Freesound](https://freesound.org/) опубликованы под [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Для игры использованы фрагменты общедоступных стереоверсий. Применены монтаж, фильтрация, выравнивание громкости и преобразование в Ogg Vorbis, 24 кГц.

- [gladkiy — «Электрозаводская»](https://freesound.org/people/gladkiy/sounds/331521/). Подходящие и уходящие поезда, шаги и голоса на платформе. Пять разных монтажей в файлах `sound/hall0.ogg` – `sound/hall4.ogg`.
- [gladkiy — Калужско-Рижская линия](https://freesound.org/people/gladkiy/sounds/333943/). Интерьер поезда в движении, `sound/coach.ogg`.
- [stereostereo — moscow-metro-arriving](https://freesound.org/people/stereostereo/sounds/254646/). Прибытие состава, `sound/arrival.ogg`.

Объявления о пяти станциях и о служебном поезде записаны для игры с помощью синтезированного голоса Sound. При монтаже добавлены фильтр громкоговорителя и короткое эхо. Остальные звуковые эффекты созданы для игры.

## Текстуры

В каталоге `surfaces` лежат текстуры по лицензии [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Для стен, полов и оборудования служебных помещений использованы карты цвета, нормалей OpenGL и шероховатости в разрешении 1K. Масштаб, развёртка и тонировка заданы в Blender.

### [Poly Haven](https://polyhaven.com/license)

- [asphalt_02](https://polyhaven.com/a/asphalt_02) — Rob Tuytel
- [blue_floor_tiles_01](https://polyhaven.com/a/blue_floor_tiles_01) — Rob Tuytel
- [blue_metal_plate](https://polyhaven.com/a/blue_metal_plate) — Rob Tuytel
- [box_profile_metal_sheet](https://polyhaven.com/a/box_profile_metal_sheet) — Amal Kumar
- [brick_wall_02](https://polyhaven.com/a/brick_wall_02) — Dimitrios Savva
- [concrete_floor_painted](https://polyhaven.com/a/concrete_floor_painted) — Rob Tuytel
- [concrete_floor_worn_001](https://polyhaven.com/a/concrete_floor_worn_001) — Dimitrios Savva, Rico Cilliers
- [concrete_panels](https://polyhaven.com/a/concrete_panels) — Amal Kumar
- [concrete_tiles_02](https://polyhaven.com/a/concrete_tiles_02) — Charlotte Baglioni
- [dirty_carpet](https://polyhaven.com/a/dirty_carpet) — Rohit Seervi
- [factory_brick](https://polyhaven.com/a/factory_brick) — Rob Tuytel
- [green_metal_rust](https://polyhaven.com/a/green_metal_rust) — Rob Tuytel
- [grey_tiles](https://polyhaven.com/a/grey_tiles) — Amal Kumar
- [leather_red_02](https://polyhaven.com/a/leather_red_02) — Rob Tuytel
- [long_white_tiles](https://polyhaven.com/a/long_white_tiles) — Jenelle van Heerden, Sergej Majboroda
- [marble_01](https://polyhaven.com/a/marble_01) — Rob Tuytel
- [marble_rock_02](https://polyhaven.com/a/marble_rock_02) — Amal Kumar
- [marble_tiles](https://polyhaven.com/a/marble_tiles) — Charlotte Baglioni
- [metal_plate](https://polyhaven.com/a/metal_plate) — Rob Tuytel
- [metal_plate_02](https://polyhaven.com/a/metal_plate_02) — Rob Tuytel
- [plastered_wall_02](https://polyhaven.com/a/plastered_wall_02) — Charlotte Baglioni
- [plywood](https://polyhaven.com/a/plywood) — Rob Tuytel
- [quarry_wall](https://polyhaven.com/a/quarry_wall) — Dimitrios Savva
- [rusty_metal_04](https://polyhaven.com/a/rusty_metal_04) — Amal Kumar
- [rusty_painted_metal](https://polyhaven.com/a/rusty_painted_metal) — Amal Kumar
- [slate_floor_02](https://polyhaven.com/a/slate_floor_02) — Dimitrios Savva
- [square_tiled_wall](https://polyhaven.com/a/square_tiled_wall) — Charlotte Baglioni
- [terrazzo_tiles](https://polyhaven.com/a/terrazzo_tiles) — Amal Kumar
- [wood_floor_worn](https://polyhaven.com/a/wood_floor_worn) — Dimitrios Savva
- [wood_table_worn](https://polyhaven.com/a/wood_table_worn) — Dimitrios Savva, Rico Cilliers
- [wooden_panels](https://polyhaven.com/a/wooden_panels) — Dimitrios Savva

### ambientCG

Материалы Леннарта Демеса используются по [лицензии CC0](https://docs.ambientcg.com/license/).

- [Metal009](https://ambientcg.com/view?id=Metal009) — шлифованная сталь
- [Metal051B](https://ambientcg.com/view?id=Metal051B) — алюминий
- [Metal057B](https://ambientcg.com/view?id=Metal057B) — медь
- [MetalPlates001](https://ambientcg.com/view?id=MetalPlates001) — металлические панели с заклёпками
- [Rubber001](https://ambientcg.com/view?id=Rubber001) — чёрная резина транспортёра

## Модели и сцены

Главная сцена Godot — [world/Evening.tscn](world/Evening.tscn). Архитектура, платформы, переходы и служебные помещения собраны из редактируемых узлов в `stations`, линии и вагоны находятся в `rail`. Файлы `rail/rooms` содержат ответвления тоннелей, а `rail/stock` — вагоны и их детали. За движение по расписанию отвечает `rail/schedule.gd`.

Модели, иллюстрации и схема линии созданы для этой игры. Скрипт `models/enamel.gd` при импорте GLB включает использование цвета вершин. Городские виды и местные звуки находятся в `ambience`, экспонаты в `stations/details`, значки и стенд справочной в `collection`.

[Памятка для клавиатуры, геймпада и сенсорного экрана](collection/ControlsGuide.tscn) создана для игры на основе справочника пассажира и используется на условиях проекта.

Три [пассажирских состава](rail/stock), служебный поезд, [кабина](rail/stock/Cab.tscn) и [окраска старой кабины](shaders/archive_enamel.gdshader) созданы для игры и используются на условиях проекта. Кузова, крыши, салоны, сиденья, подвижные створки и гибкие ограждения межвагонных переходов смоделированы в [Fleet.blend](models/source/Fleet.blend).

[Исходники Blender](models/source), модели GLB и сетки в каталогах `meshes` созданы для игры по планировке и габаритам собственных сцен проекта. В их числе станции, тоннели, пути, мост, городская застройка, транспорт, растительность, оборудование и экспонаты. Все эти модели используются на условиях проекта. Для отделки сохранены текстуры из раздела выше.

Цельные арки, перекрытия переходов и вестибюлей, основание пути над лестницами, потолочные панели, карнизы навесов, профили колонн, светильники и кромки платформ в [Line.blend](models/source/Line.blend), а также своды «Заводской» и «Площади Мира» в [City.blend](models/source/City.blend) смоделированы для «Вечерней линии» и используются на условиях проекта.

Обрамления тоннелей, карнизы, водоотводы между путями, парапеты, опоры проводов и дальние планы города и берегов в [Line.blend](models/source/Line.blend) созданы для игры и используются на условиях проекта. На фасадах у моста использованы текстуры домов из `art`.

Эскалаторы, выходы, лестницы, верхние вестибюли, фермы и опоры, двусторонние скамейки, ограды, [круглые порталы](stations/models/RoundPortal.glb), служебные настилы, обрамления дверей, [мастерские на станциях](stations/service) и [машины в тоннелях](rail/rooms) смоделированы для игры в Blender 4.5. [Исходники](models/source/Stations.blend) и [модели GLB](stations/models) используются на условиях проекта. Из ранее экспортированных сеток в [stations/meshes](stations/meshes) в Godot удалены части старых залов и опор. Модель креплений и перемычек [RailBonds.glb](rail/RailBonds.glb) из `Stations.blend` видна в пределах 36 метров. Скриншоты в README сняты в игре.

[Здания, ограждения и деревья у эстакады](ambience/outskirts) созданы для игры в [Outskirts.blend](models/source/Outskirts.blend) и распространяются на условиях проекта. [Текстура ветки](ambience/outskirts/Spray.png) отрендерена в Blender из смоделированных для игры листьев и используется на тех же условиях. Для коры, ограждений и фасадов использованы текстуры `quarry_wall`, `concrete_panels` и `factory_brick` из раздела материалов.

Нижний вестибюль «Заречья», пост контролёра с билетным принтером, помещение дежурного с пультом под мониторами, кладовая с поломоечной машиной, служебные лестницы и грузовой лифт созданы для игры в [Stations.blend](models/source/Stations.blend). Для них использованы материалы из раздела выше и звуки из [ambience](ambience). Модели и шейдеры новых приборов используются на условиях проекта. При выборе помещений учтены назначения из раздела 5.4 и приложения со служебными помещениями [СП 120.13330.2022 «Метрополитены»](https://tiflocentre.ru/download/sp_120.13330.2022_metropoliteni.pdf). Планировки вымышлены.

[Приборы и оборудование](models/source/Instruments.blend) для 15 помещений, включая линзы светофоров, смоделированы в Blender 4.5. Модели GLB и шейдеры приборов в [станционных залах](stations/service) и [тоннельных мастерских](rail/rooms) созданы для «Вечерней линии» и используются на условиях проекта. Для корпусов использованы указанные выше материалы Metal009 от ambientCG и blue_metal_plate с Poly Haven (CC0).

[Дворы, дорожки, насыпи и берега](models/source/CityGround.blend) смоделированы в Blender для игры. Они и [шейдер покрытия](ambience/outskirts/yards.gdshader) распространяются на условиях проекта. Для отделки использованы текстуры `concrete_floor_worn_001`, `asphalt_02` и `concrete_tiles_02` из раздела материалов.

[Кнопки, перегородки и оборудование](rail/rooms/controls) 17 мастерских смоделированы в [Controls.blend](models/source/Controls.blend). Лючок, следы подошв, опавшие листья, водосток и ремонтные скобы на платформах сделаны в [Patina.blend](models/source/Patina.blend). Модели и шейдеры созданы для игры и используются на условиях проекта. Они используют материалы `Metal009`, `plywood`, `long_white_tiles`, `dirty_carpet`, `concrete_panels` и `concrete_floor_worn_001` из раздела выше.

Шейдеры облицовки, плитки, стальных панелей, обивки, пола вагона, плафонов и сигнальных линз созданы для игры и используются на условиях проекта. Они используют текстуры из раздела выше.

[Схема Вечерней линии](art/Berezhsk.svg) на стенде «Заречья» создана для игры и используется на условиях проекта. Подписи набраны шрифтом Arial и переведены в контуры. Для полос на платформах и в вагонах использован [общий макет](art/print_strips.gd) с названиями из игры.

[Мост через Бережку](rail/Bridge.tscn), его [арки](rail/BridgeArch.tscn), причал, паром и [шейдер воды](rail/river.gdshader) созданы для проекта и используются на его условиях. Вода отражает панораму вечернего неба из `art/dusk.jpg`.

[Полотно](rail/Track20.tscn), [обделка тоннелей с кабелями](rail/Tunnel20.tscn), [светильники](rail/TunnelLamp.tscn), [порталы](rail/Portal.tscn) и [камеры у ответвлений](rail/rooms/Chamber.tscn) созданы для игры и используются на условиях проекта. Для отделки использованы материалы из раздела выше и текстура `art/iron.png`.

Шейдеры [контактных теней](shaders/occlusion.gdshader) и [теней от колонн](shaders/column.gdshader) созданы для игры и используются на условиях проекта.

[Шейдер огней кабин](shaders/cab_lights.gdshader), общие сцены табло, подвесов, указателей, светильников и отсечения скрытой геометрии созданы для игры и используются на условиях проекта. Ориентирами послужили [навигация Московского метрополитена](https://www.mosmetro.ru/news/details/9597), [обозначение головы и хвоста поезда в Петербурге, пп. 4.75–4.76](https://peterburg-pravo.ru/postanovlenie/2020/09/29/n-775/) и [описание устройства пути на metro.ru](https://www.metro.ru/library/stroitelstvo_metropolitenov/524/).

## Первая поездка

Вы стоите на открытой станции «Заречье». Обернитесь и подойдите к освещённой справочной у западного перехода. На стенде есть схема, справочник пассажира и витрина. Подсказки к значкам находятся на обороте.

С первого пути поезда идут к «Площади Мира», со второго к «Заводской». На «Заречье» между боковыми платформами ведут два подземных перехода. Из западного перехода можно попасть в нижний вестибюль. На «Бассейне» поднимитесь по лестнице на переход над путями и спуститесь с противоположной стороны. На остальных станциях оба пути обслуживает одна островная платформа. Для обратной поездки перейдите к противоположному краю.

Поезда прибывают каждые 72 секунды. Стоянка длится 30 секунд, двери закрываются за несколько секунд до отправления. Каждый пятый состав служебный. Перед его прибытием услышите «Посадки нет». В пассажирском вагоне схема показывает следующую станцию и в пути подсказывает сторону выхода. Поездка по всей линии занимает около 12 минут.

Чтобы ускорить время в 10 раз, удерживайте пробел, RB / R1 на геймпаде или палец по центру у верхнего края экрана. Отпустите перед посадкой или выходом. На ускорении поезд стоит всего 3 секунды.

## Прогулка

- WASD и мышь управляют движением и взглядом. Удерживайте Shift, чтобы идти быстрее, или правую кнопку мыши, чтобы рассмотреть деталь.
- E подбирает значок, включает экспонат или нажимает кнопку с бирюзовой подсветкой. Кнопки встроены в оборудование всех 20 служебных помещений. Повторное нажатие останавливает механизм. F позволяет сесть на скамейку или в кресло киноархива и встать. L включает фонарь.
- На сенсорном экране ведите пальцем слева, чтобы идти, и справа, чтобы осмотреться. Удерживайте палец справа для приближения. Касание слева заменяет F, справа — E. В верхних углах касание слева переключает паузу, справа — фонарь.
- Когда путь свободен, в игре можно сойти на него с края платформы и подняться обратно без лестницы. Когда подходит поезд, игра отводит персонажа на площадку сбоку в тоннеле или поднимает на платформу у станции.
- На «Малахитовой» и «Площади Мира» к кассам ведёт эскалатор. Для подъёма или спуска выберите ленту под зелёной стрелкой. На остальных станциях к выходам ведут лестницы. Маршрут заканчивается у дверей на улицу.
- Пройдите по настилу вдоль первого пути до двери с жёлтым светильником. Настил на «Малахитовой» начинается в западном торце, на остальных четырёх станциях в восточном. На «Площади Мира» нажмите E в кабине грузового лифта. Внизу откроются двери со стороны киноархива.
- На каждой станции спрятано по три значка. Когда найдёте все 15, в витрине на «Заречье» появится золотой проездной. Это памятная награда. Игра автоматически сохраняет коллекцию в `user://berezhsk_album.cfg`.
- Esc ставит игру на паузу и возобновляет её. Q на паузе завершает игру. F11 переключает полноэкранный режим.
