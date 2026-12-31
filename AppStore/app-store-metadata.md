# Glintwake — App Store metadata

## Общие поля

| Поле | Значение |
| --- | --- |
| Name | Glintwake |
| Version / Build | 0.2.0 / 7 в проекте. Точный номер загрузки выбирает CI |
| Bundle ID | `com.panandafog.glintwake`, один app target для iOS/iPadOS и native macOS |
| Primary language | English (U.S.) |
| Category | Games → Puzzle; дополнительную категорию можно не указывать |
| Copyright | 2026 Andrei Pantiukhin |
| Support URL | https://github.com/panandafog/Glintwake/blob/master/AppStore/support.md |
| Privacy Policy URL | https://github.com/panandafog/Glintwake/blob/master/AppStore/privacy-policy.md |
| Marketing URL | Необязательно; можно оставить пустым |
| App Privacy | Data Not Collected — для текущей реализации без аналитики и сторонних SDK |
| Export compliance | Нет собственной криптографии; `ITSAppUsesNonExemptEncryption = NO` |
| Sign-in required | No |
| App Review contact | Andrei Pantiukhin, panandafog@icloud.com |
| App Review phone | GitHub Secret `ASC_REVIEW_CONTACT_PHONE` |
| Price / Availability | Сохраняем текущие настройки App Store Connect |
| Age rating | Проверить актуальную анкету: полный набор ответов текущей игры находится в `AppStore/release.json` и заполняется workflow. Нет UGC, общения, ставок, рекламы, сцен насилия или встроенного браузера; абстрактные ловушки. Итоговый рейтинг рассчитывает Apple; Kids Category автоматически не выбирается |

Ссылки на поддержку и политику ведут в публичный `master`. Перед отправкой CI проверяет их без авторизации.
Тексты What's New лежат в `AppStore/release-notes/<версия>/`. Сцены захвата скриншотов доступны только в Debug.

## en-US

### Name

```text
Glintwake
```

### Subtitle

```text
Slide. Collect. Find your way.
```

### Promotional Text

```text
Every move matters. Collect every crystal, plan the order, and reach the exit in the fewest moves. Three difficulties, generated puzzles and a calm soundtrack.
```

### Description

```text
Find a route worth thinking through.

In Glintwake, one move sends you sliding until a wall or a stop ring catches you. Collect every crystal and reach the exit in the minimum number of moves. The nearest crystal is not always the best place to start.

PLAN YOUR ROUTE
Move in eight directions. Read the obstacles, choose the order of collection and make each stop count. Red hazards end an attempt, and running out of moves means it is time to rethink your path.

A NEW PUZZLE AFTER EVERY WIN
Choose Easy, Medium or Hard. Puzzles are generated on your device and checked for solvability. Each difficulty keeps its own solved count. Your current board and moves are saved so you can continue later.

ROOM TO THINK
Undo a move, restart the same board or ask for a hint. There is no timer and no limited supply of lives. Soft sound effects and a quiet background composition can be switched off independently.

MAKE THE BOARD YOURS
Try a moonlit pond, a glass mosaic or a grid of keys. Mix eight board styles with six palettes, switch between day and night, or follow your system settings. Place the arrows on the side that feels most comfortable.

Play offline on iPhone, iPad and Mac. Fold or unfold iPhone Duo and keep playing from the same move. Swipe or use the direction buttons. On Mac you can also play with the keyboard. English and Russian are included.

No account, advertising, tracking or in-app purchases. Progress stays on each device.
```

### Keywords

```text
sliding,puzzle,logic,crystal,route,path,brain,offline,relax,challenge,grid,maze
```

### App Review Notes

```text
Glintwake is an offline, single-player sliding puzzle. No account, login, server, subscription or purchase is required.

Collect all crystals and reach the exit within the displayed move limit. Swipe in eight directions or use the direction buttons. A hazard or an exhausted move budget ends the attempt. Restart resets the board and Undo cancels one move.

The difficulty button at the top opens Easy / Medium / Hard, solved counts, and Another puzzle. Next level generates a new puzzle after a win. Hint shows an optimal next step when a finish within the remaining budget is possible. On Mac, use Q W E / A D / Z X C or arrow keys.

In 0.2.0, open Appearance using the palette button beside Help. Try the eight board styles, six palettes, Auto / Day / Night modes and left or right arrow placement. Changing appearance preserves the current puzzle. On iPhone and iPad, Match icon to board applies the selected style and palette when the sheet closes. Turning it off restores the original icon. The system controls icon tint and transparency.

On iPhone Duo, fold or unfold during play to check the layout on both displays. Win or exhaust the move budget to see the animated result panel replace the controls without moving the board. Reduce Motion is supported. Input stays locked while sliding without flashing the buttons.

How to play includes About the game, version and build numbers, support and privacy. Progress, appearance and sound preferences stay on the device. There is no cloud sync or developer-operated backend.

The App Store screenshots use representative states of the real interface. Capture fixtures are development-only and absent from Release builds.
```

## ru-RU

### Name

```text
Glintwake
```

### Subtitle

```text
Скользи, собирай, продумывай
```

### Promotional Text

```text
Каждый ход имеет значение. Собери кристаллы и доберись до выхода за минимум ходов. Три сложности, новые поля и спокойная музыка — без таймера.
```

### Description

```text
Найди маршрут, который стоит продумать.

В Glintwake один ход отправляет тебя скользить до стены или кольца остановки. Собери все кристаллы и доберись до выхода за минимальное число ходов. Ближайший кристалл не всегда стоит брать первым.

ПРОДУМАЙ ПУТЬ
Двигайся в восьми направлениях. Учитывай препятствия, выбирай порядок сбора и используй остановки. Красные ловушки завершают попытку, а когда ходы заканчиваются, пора пересмотреть маршрут.

НОВОЕ ПОЛЕ ПОСЛЕ ПОБЕДЫ
Выбирай лёгкую, среднюю или сложную игру. Поля создаются на устройстве и проверяются на проходимость. У каждой сложности свой счётчик побед. Текущее поле и ходы сохраняются, чтобы можно было продолжить позже.

ЕСТЬ ВРЕМЯ ПОДУМАТЬ
Отмени ход, начни то же поле заново или воспользуйся подсказкой. Таймера и ограниченного запаса жизней нет. Мягкие звуковые эффекты и спокойную фоновую музыку можно отключать отдельно.

ВЫБЕРИ ОФОРМЛЕНИЕ
Попробуй пруд с кувшинками, стеклянную мозаику или поле из клавиш. Сочетай восемь стилей с шестью палитрами. Выбери дневной или ночной режим либо доверь выбор системе. Перенеси стрелки под удобную руку.

Играй офлайн на iPhone, iPad и Mac. Сложи или раскрой iPhone Duo и продолжай с того же хода. Управляй свайпами или стрелками на экране, а на Mac ещё и клавиатурой. Доступны русский и английский языки.

Без аккаунтов, рекламы, отслеживания и встроенных покупок. Прогресс хранится на устройстве и не синхронизируется между устройствами.
```

### Keywords

```text
головоломка,логика,кристаллы,маршрут,скольжение,офлайн,поле,задачи,планирование
```

### App Review Notes

```text
Для App Review использовать английский блок выше.
```
