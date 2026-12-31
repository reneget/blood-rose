# Blood Rose

<p align="center">
  <img src="./assets/banner.svg" alt="Blood Rose — анализатор потоков для Attack/Defence" width="100%" />
</p>

<p align="center">
  <a href="./README.md">English version</a> ·
  <a href="./docs/ARCHITECTURE.md">Архитектура</a> ·
  <a href="./docs/CONFIGURATION.md">Конфигурация</a> ·
  <a href="./docs/DEVELOPMENT.md">Разработка</a> ·
  <a href="./docs/PORTING.md">Портирование из Lotus</a> ·
  <a href="#security">Безопасность</a>
</p>

<p align="center">
  <a href="https://github.com/reneget/blood-rose/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/reneget/blood-rose/actions/workflows/ci.yml/badge.svg" /></a>
  <a href="https://github.com/reneget/blood-rose/releases"><img alt="Release" src="https://img.shields.io/github/v/release/reneget/blood-rose?color=795c11" /></a>
  <img alt="License: GPL-3.0" src="https://img.shields.io/badge/license-GPL--3.0-beb775" />
  <img alt="Language: Blood 0.0.28" src="https://img.shields.io/badge/language-Blood%200.0.28-e06c6c" />
  <img alt="Build: single binary" src="https://img.shields.io/badge/build-single%20binary-8eac50" />
  <img alt="API: HTTP · JSON" src="https://img.shields.io/badge/api-HTTP%20%C2%B7%20JSON-bccccb" />
</p>

**Blood Rose** — self-hosted анализатор трафика для Attack/Defence CTF,
форк [Lotus](https://github.com/reneget/lotus), полностью переписанный с нуля
на языке [Blood](https://bloodlang.org) (тулчейн `0.0.28`). Он превращает
пакеты, которые видят ваши сервисы, в искомый таймлайн потоков и
декодированных payload'ов, находит флаги там, где им место, и превращает
перехваченные запросы в готовые к запуску скрипты.

Проект сохраняет HTTP API Lotus и работает с теми же дампами, но поставляется
как **один нативный бинарник** со встроенным UI и JSON-файлом вместо
Go/Python-сервисов, PostgreSQL/TimescaleDB и Node-фронтенда.

Он наследует [Lotus](https://github.com/reneget/lotus),
[Tulip](https://github.com/OpenAttackDefenseTools/tulip) и
[flower](https://github.com/secgroup/flower); авторство сохранено в
[NOTICE](./NOTICE).

---

## Зачем Blood Rose

Во время раунда Attack/Defence нужен не ещё один дашборд, а быстрый ответ на
один вопрос: *что только что прилетело в мой сервис?* Blood Rose построен
вокруг этого цикла и вокруг простого развёртывания.

- **Один бинарник, без стека.** Чтение pcap, сборка потоков, поиск флагов,
  HTTP API и UI скомпилированы в один исполняемый файл Blood. Не нужны Docker
  Compose, база данных и сборка Node.
- **Ищем по декодированному payload, а не по pcap.** Регистронезависимый regex
  по собранным HTTP-запросам и ответам с фильтрами по тегам, сервисам, портам,
  флагам и времени.
- **Поток целиком.** У каждого потока сохраняются payload item'ы клиента и
  сервера: откройте его, чтобы посмотреть обмен, переключиться на hex, отметить
  звездой или скопировать скрипт для повтора.
- **Трафик → эксплойт.** Один клик даёт готовый `pwntools`-скрипт или
  `requests`-сниппет для нужного потока или item'а.
- **Форма раунда.** Счётчики overview, топ тегов и назначений, список флагов и
  таймлайн по тикам показывают, что и когда было атаковано.
- **Хранилище, которое можно скопировать.** Все потоки, item'ы, теги и флаги
  лежат в одном JSON-документе, который пишется атомарно; бэкап — копирование
  файла.

## Возможности

| Область | Что есть |
| --- | --- |
| **Трафик** | Чтение классического libpcap (Ethernet, Linux SLL, raw IP; LE/BE, µs/ns), IPv4/IPv6, TCP/UDP, VLAN; сборка TCP по sequence с учётом ретрансмиссий и UDP-псевдопотоки |
| **Анализ** | Извлечение HTTP-запросов/ответов, raw payload item'ы клиента/сервера, сводка потока, hex-просмотр |
| **Поиск** | Регистронезависимый regex, IPv4-адрес/CIDR, порт назначения, диапазон времени, сервис, include/exclude тегов в режимах AND/OR, фильтры по флагам и flag-id, лимит результатов |
| **Флаги** | Поиск по `FLAG_REGEX` в payload, теги `flag-in` / `flag-out` / `flagid-in` / `flagid-out`, список `/flags`, сохраняемая звезда потока |
| **Экспорт** | Скрипты `pwntools` и сниппеты `requests` для потока или одного item'а, опционально с `Session` |
| **Корреляция** | Статистика по тикам, таймлайн flows-per-tick, топ тегов, назначений и трафика по часам в `/overview` |
| **API** | Совместимые с Lotus маршруты: `/query`, `/flow/{id}`, `/stats`, `/tags`, `/services`, `/tick_info`, `/overview`, `/flags`, `/star`, `/to_python_request`, `/to_pwn`, `/download`, `/health` |
| **Эксплуатация** | Один нативный бинарник, конфигурация из окружения, атомарное JSON-хранилище, защищённая от traversal загрузка, CI и release-workflow |
| **Интерфейс** | Встроенный vanilla JS UI на `/ui` — тёмная/светлая темы, панель фильтров, модалка потока, вкладки overview, флагов и таймлайна, без внешних ассетов |

### Интерфейс

Интерфейс Blood Rose построен вокруг идей Lotus: **один акцент** (приглушённое
золото petrichor с кроваво-красным для флагов), **много тишины** (тонкие линии,
микро-подписи, спокойные панели) и **лёгкость работы** (всё — маршруты одного
бинарника).

<p align="center">
  <img src="./assets/banner.svg" alt="Палитра и айдентика Blood Rose" width="100%" />
</p>

<p align="center">
  <img src="./assets/screenshot-home.png" alt="Blood Rose home — список потоков, панель фильтров и теги" width="100%" />
</p>

<p align="center">
  <img src="./assets/screenshot-flow.png" alt="Blood Rose flow view — декодированный HTTP-запрос/ответ, теги, флаги и экспорт" width="100%" />
</p>

<p align="center">
  <img src="./assets/screenshot-overview.png" alt="Blood Rose overview — счётчики, топ тегов, назначения, трафик по часам и сервисы" width="100%" />
</p>

<p align="center">
  <img src="./assets/screenshot-flags.png" alt="Blood Rose flags — найденные флаги и flag id" width="100%" />
</p>

Палитра: `#e06c6c` · `#beb775` · `#795c11` · `#8eac50` · `#bccccb` · `#4a662f`.

## Быстрый старт

### Пакеты релиза

Каждый релиз публикует нативные пакеты для Debian/Ubuntu, Fedora и Arch Linux,
а также универсальный tarball для Linux x86-64 в разделе
[Releases](https://github.com/reneget/blood-rose/releases). Текущий релиз —
`v2.0.0`:

| Артефакт релиза | Платформа | Установка |
| --- | --- | --- |
| `blood-rose_2.0.0_amd64.deb` | Debian / Ubuntu (glibc 2.34+) | `sudo apt install ./blood-rose_2.0.0_amd64.deb` |
| `blood-rose-2.0.0-1.x86_64.rpm` | Fedora / RHEL | `sudo dnf install ./blood-rose-2.0.0-1.x86_64.rpm` |
| `blood-rose-2.0.0-1-x86_64.pkg.tar.zst` | Arch Linux | `sudo pacman -U ./blood-rose-2.0.0-1-x86_64.pkg.tar.zst` |
| `blood-rose-2.0.0-linux-x86_64.tar.gz` | любой Linux x86-64 | бинарник, доки, `packaging/` |
| `PKGBUILD` | Arch Linux | `makepkg -si` (собирает из tarball'а) |
| `SHA256SUMS` | | контрольные суммы всех артефактов |

```bash
base=https://github.com/reneget/blood-rose/releases/download/v2.0.0

# Debian / Ubuntu
curl -fsSLO "$base/blood-rose_2.0.0_amd64.deb"
sudo apt install ./blood-rose_2.0.0_amd64.deb

# Fedora / RHEL
curl -fsSLO "$base/blood-rose-2.0.0-1.x86_64.rpm"
sudo dnf install ./blood-rose-2.0.0-1.x86_64.rpm

# Arch Linux
curl -fsSLO "$base/blood-rose-2.0.0-1-x86_64.pkg.tar.zst"
sudo pacman -U ./blood-rose-2.0.0-1-x86_64.pkg.tar.zst
```

Пакеты ставят `/usr/bin/blood-rose`, systemd-юнит `blood-rose.service`,
man-страницу и документацию в `/usr/share/doc/blood-rose/`. Бинарник собран с
`BLOOD_CPU=generic` и требует только glibc 2.34 или новее.

Ручная установка из tarball'а:

```bash
curl -fsSLO "$base/blood-rose-2.0.0-linux-x86_64.tar.gz"
curl -fsSLO "$base/SHA256SUMS"
sha256sum --ignore-missing -c SHA256SUMS
tar xzf blood-rose-2.0.0-linux-x86_64.tar.gz
cd blood-rose-2.0.0
./blood-rose --version
```

### Из исходников

Нужен тулчейн **Blood `0.0.28`** в `PATH` (закреплён в `workspace.blood`),
Clang 16+ и glibc 2.34+ для собранного бинарника.

```bash
curl -fsSL https://blood-lang.org/install.sh | sh
export PATH="$HOME/.blood/bin:$PATH"

git clone https://github.com/reneget/blood-rose.git
cd blood-rose
make verify          # check + lint + тесты + сборка
```

Или по шагам из корня workspace:

```bash
blood check libs/rose-core
blood check apps/blood-rose
blood lint libs/rose-core
blood lint apps/blood-rose
blood test libs/rose-core
blood test apps/blood-rose
blood build blood_rose.main -o build/blood-rose
```

### Запуск

Импортируйте дампы из `testdata` в хранилище и запустите API с UI:

```bash
export ROSE_DB_PATH="$PWD/blood-rose.json"
export LOTUS_TRAFFIC_DIR="$PWD/testdata"
export SERVICES="10.10.3.126:8080=starcalc,10.10.3.1:80=web"
export VM_IP="10.10.3.1"
export FLAG_REGEX="[A-Z0-9]{31}="

./build/blood-rose testdata/starcalc.pcap testdata/tip-toe-flow.pcap testdata/dump-2018-06-27_13.25.31.pcap
./build/blood-rose --list          # посмотреть, что сохранено
./build/blood-rose --port 8080 --bind 127.0.0.1
```

Откройте <http://127.0.0.1:8080/ui>. У CLI четыре режима:

| Команда | Действие |
| --- | --- |
| `blood-rose <pcap...>` | импортировать дампы в `ROSE_DB_PATH` и выйти |
| `blood-rose --list` | показать сохранённые потоки и выйти |
| `blood-rose [--port P] [--bind ADDR]` | запустить API и встроенный UI (по умолчанию `127.0.0.1:8080`) |
| `blood-rose --help` / `--version` | справка / версия (`2.0.0`) |

Пакеты также содержат systemd-юнит `blood-rose.service`, который хранит
хранилище в `/var/lib/blood-rose/`:

```bash
sudo install -d /etc/blood-rose
sudo cp /usr/share/doc/blood-rose/.env.example /etc/blood-rose/blood-rose.env
sudo systemctl enable --now blood-rose
```

## Конфигурация

Всё настраивается переменными окружения. Скопируйте
[`.env.example`](./.env.example) как основу; полный справочник — в
[docs/CONFIGURATION.md](./docs/CONFIGURATION.md).

| Переменная | По умолчанию | Назначение |
| --- | --- | --- |
| `ROSE_DB_PATH` | `blood-rose.json` | Путь к JSON-хранилищу |
| `LOTUS_TRAFFIC_DIR` | `/traffic` | Каталог, разрешённый для `/download` |
| `DUMP_PCAPS` | `LOTUS_TRAFFIC_DIR` | Второй каталог, разрешённый для `/download` |
| `SERVICES` | *(пусто)* | Карта `ip:port=name,…` для подписи назначений |
| `VM_IP` | *(пусто)* | Catch-all сервис `other` (wildcard-порт `-1` в `/services`) |
| `TICK_START` | `2018-06-27T13:00:00+02:00` | Начало тика 0 (RFC 3339) |
| `TICK_LENGTH` | `120000` | Длина тика в миллисекундах |
| `FLAG_LIFETIME` | `5` | Время жизни флага в тиках |
| `FLAG_REGEX` | `[A-Z0-9]{31}=` | Regex для поиска флагов |
| `ROSE_MAX_ITEM_BYTES` | `4194304` | Максимум сохраняемых байт payload на item |

Пример карты сервисов:

```dotenv
SERVICES="10.10.3.1:5000=starcalc,10.10.3.1:8080=shop,10.10.3.1:9090=api"
VM_IP="10.10.3.1"
```

## HTTP API

Сервер реализует маршруты Lotus с теми же путями, методами и формами ответов
(подробнее в [docs/ARCHITECTURE.md](./docs/ARCHITECTURE.md)):

| Метод | Путь | Описание |
| --- | --- | --- |
| `GET` | `/` | Индекс API и список маршрутов |
| `GET` | `/health` | Живость, версия, доступность хранилища |
| `GET` | `/version` | Имя и версия |
| `GET` | `/overview` | Счётчики, топ тегов, назначения, трафик по часам, сервисы |
| `GET` | `/flags` | Найденные флаги и flag id |
| `POST` | `/query` | Поиск потоков (regex, адреса, порты, время, теги, флаги, flag id, сервис) |
| `GET` | `/flow/{id}` | Детали потока с payload item'ами |
| `GET` | `/stats` | Счётчики по тикам (`service`, `tick_from`, `tick_to`) |
| `GET` | `/tags` | Реестр тегов |
| `GET` | `/services` | Настроенные сервисы |
| `GET` | `/tick_info` | Начало раунда, длина тика, время жизни флага |
| `GET` | `/flag_regex` | Настроенный regex флагов |
| `GET` | `/under_attack` | Заглушка `{}` (резерв под visualizer proxy) |
| `POST` | `/star` | Переключить тег `starred` у потока и сохранить |
| `POST` | `/to_single_python_request` | `requests`-сниппет для item'а (`id`, `index`, `tokenize`, `use_requests_session`) |
| `GET` | `/to_python_request/{id}` | `requests`-сниппет для потока |
| `GET` | `/to_pwn/{id}` | `pwntools`-скрипт для потока |
| `GET` | `/download?file=…` | Скачать файл из разрешённого каталога (защита от traversal) |
| `GET` | `/ui` | Встроенный одностраничный UI |

Тело запроса `/query`:

```json
{
  "regex_insensitive": "GET /admin",
  "ip_dst": "10.10.3.1",
  "port_dst": 8080,
  "time_from": "2024-11-30T13:00:00Z",
  "time_to": "2024-11-30T13:05:00Z",
  "tags_include": ["http"],
  "tags_exclude": ["blocked"],
  "tag_intersection_mode": "AND",
  "flags": ["FLAG{…}"],
  "flagids": ["abc123"],
  "service": "shop",
  "limit": 100
}
```

## Структура проекта

```
workspace.blood               # корень workspace, закрепляет Blood 0.0.28
package.lock                  # залоченные зависимости Blood-пакетов
Makefile                      # build / check / lint / test / package
packaging/                    # systemd-юнит, man-страница, шаблон PKGBUILD
scripts/package.sh            # собирает tarball, .deb, .rpm, пакет Arch, суммы
apps/blood-rose/              # CLI, HTTP-сервер, встроенный UI (пакет blood_rose)
  main.blood                  # разбор аргументов, ingest / list / serve
  server.blood                # Rose.App (http.App), маршруты, JSON DTO, loopback-тест
  ui.blood                    # встроенный HTML/CSS/JS UI
libs/rose-core/               # ядро анализатора (пакет rose_core)
  model.blood                 # типы потоков, item'ов, сервисов, конфига
  pcap.blood                  # чтение libpcap
  net.blood                   # разбор Ethernet/SLL/VLAN/IP/TCP/UDP
  flow.blood                  # сборка потоков, HTTP, поиск флагов
  config.blood                # конфигурация из окружения
  timefmt.blood               # форматирование/разбор RFC 3339
  store.blood                 # JSON-хранилище, DTO, ingest, теги
  query.blood                 # запросы, детали, обзор, статистика, флаги
  export.blood                # экспорт в python-requests / pwntools
testdata/                     # образцы дампов и фикстуры
assets/                       # баннер и скриншоты UI
docs/                         # архитектура, конфигурация, разработка, портирование
.github/workflows/            # CI и Release
```

### CI и релизы

- **CI** ([`.github/workflows/ci.yml`](./.github/workflows/ci.yml)) запускает
  `blood check`, `blood lint` и `blood test` для обоих пакетов, собирает
  `blood-rose` и загружает бинарник как артефакт workflow.
- **Release** ([`.github/workflows/release.yml`](./.github/workflows/release.yml))
  запускается на теги `v*.*.*`: проверяет код, собирает бинарник с
  `BLOOD_CPU=generic`, собирает Linux-tarball и пакеты Debian `.deb`, Fedora
  `.rpm` и Arch `.pkg.tar.zst`, а также публикует GitHub Release с `PKGBUILD`
  и `SHA256SUMS`.

Локальный цикл разработки описан в [docs/DEVELOPMENT.md](./docs/DEVELOPMENT.md),
отличия от Lotus — в [docs/PORTING.md](./docs/PORTING.md).

<a id="security"></a>
## Безопасность

Экземпляр Blood Rose обычно хранит чувствительные данные — захваченные флаги,
учётные данные, cookie сессий. Он отдаёт API и хранилище без аутентификации.
**Не выставляйте его в публичный интернет.** Запускайте во внутренней сети или
за VPN, оставляйте bind-адрес на loopback без необходимости доступа из LAN и
ставьте аутентификацию впереди, если доступ есть не только у вашей команды.
Подробнее — в [SECURITY.md](./SECURITY.md).

## Благодарности и лицензия

Blood Rose — форк [Lotus](https://github.com/reneget/lotus) от reneget, который
является форком [Tulip](https://github.com/OpenAttackDefenseTools/tulip) от
Team Europe и, в свою очередь, развивает
[flower](https://github.com/secgroup/flower). Авторы и контрибьюторы
перечислены в [NOTICE](./NOTICE). Лицензия — GNU General Public License v3.0,
см. [LICENSE](./LICENSE).

Если вы строите что-то на Blood Rose, сохраняйте цепочку авторства.
