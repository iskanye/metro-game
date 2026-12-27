# Бережск • Вечерняя линия

[![CI](https://github.com/iskanye/metro-game/actions/workflows/ci.yml/badge.svg)](https://github.com/iskanye/metro-game/actions/workflows/ci.yml)

Вечерняя прогулка по метро вымышленного российского города. На «Заречье» уходит за горизонт солнце. Можно сесть у окна, доехать до конечной или пропустить поезд и отправиться искать киноархив.

![Открытая станция «Заречье» на закате](.github/zarechye.png)

На линии пять станций. «Заводская», «Малахитовая» и «Площадь Мира» построены вокруг центрального зала. На «Заречье» и «Бассейне» две боковые платформы соединены подземными переходами. Поезда идут в обе стороны по расписанию. Поездка по всей линии занимает около 12 минут.

## Запуск

1. Установите [Godot 4.7.2 Standard](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable).
2. Склонируйте репозиторий командой `git clone https://github.com/iskanye/metro-game.git`.
3. Импортируйте `metro-game/project.godot` в Godot, дождитесь импорта ресурсов и нажмите F5.

Начальная станция — «Заречье». Обернитесь у перехода, чтобы найти схему, справочник и витрину для коллекции. Соберите 15 значков, чтобы получить золотой проездной. Подсказки есть на обороте стенда.

| Действие | Управление |
| --- | --- |
| Ходить и осматриваться | WASD и мышь |
| Ускорить шаг | Shift |
| Приблизить | Правая кнопка мыши |
| Подобрать значок или включить экспонат | E |
| Сесть или встать | F |
| Фонарь | L |
| Пауза или продолжение | Esc |
| Выйти из игры | Q на паузе |

[Подробнее о поездках, источниках звука и текстурах](CREDITS.md)

## Разработка

Откройте [world/Evening.tscn](world/Evening.tscn) в Godot, чтобы увидеть всю линию и связи сигналов. Сцены и скрипты сгруппированы по назначению. [AGENTS.md](AGENTS.md) описывает порядок работы и договорённости по игре.

| Что меняем | Где искать |
| --- | --- |
| Игровое время, пауза, порядок обновления мира | [world/metro.gd](world/metro.gd) |
| Управление, камера, посадка, лестницы и ходьба по путям | [player/walker.gd](player/walker.gd) |
| Расположение станций и путей, расписание, двери и табло | [rail/line.gd](rail/line.gd) и [rail/schedule.gd](rail/schedule.gd) |
| Составы, тоннели и ответвления | [rail/Train.tscn](rail/Train.tscn), [rail/stock](rail/stock), [rail/rooms](rail/rooms) |
| Вестибюли, платформы, экспонаты и служебные комнаты | [stations](stations), [stations/details](stations/details), [stations/service](stations/service) |
| Значки, стенд, золотой проездной и сохранение | [collection/Tour.tscn](collection/Tour.tscn) и [collection/album.gd](collection/album.gd) |
| Виды города, движение машин, звуки и объявления | [ambience](ambience) и [sound/soundscape.gd](sound/soundscape.gd) |
| Модели, материалы, схемы и общие шейдеры | [models](models), [surfaces](surfaces), [art](art), [shaders](shaders) |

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

[GitHub Actions](.github/workflows/ci.yml) запускает проверки при push и создании или обновлении pull request. [Игровые тесты](tests/metro.gd) моделируют час движения на каждой станции, проверяют двери, посадку, переходы, тоннели, служебные комнаты и восстановление коллекции. Они используют отдельное сохранение. Проверка PCK проходит без графического окна и не оценивает качество изображения и звука.
