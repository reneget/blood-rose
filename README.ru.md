# Blood Rose

**Blood Rose** — форк [Lotus](https://github.com/reneget/lotus), self-hosted
анализатора трафика для Attack/Defence CTF, полностью переписанный на языке
[Blood](https://bloodlang.org) (тулчейн `0.0.28`).

Проект сохраняет HTTP API Lotus и работает с теми же дампами трафика (примеры в
`testdata/`), но собирается в один нативный бинарник со встроенным UI и хранит
данные в одном JSON-файле — без Go/Python-сервисов, PostgreSQL и Node-фронтенда.

## Возможности

- Чтение классических Libpcap-дампов (Ethernet, Linux SLL, raw IP; IPv4/IPv6; TCP/UDP).
- Сборка двунаправленных TCP-потоков (с учётом sequence и ретрансмиссий) и
  UDP-псевдопотоков, извлечение HTTP, поиск флагов по regex и flag-id.
- Теги потоков: `tcp`, `udp`, `http`, `flag-in`, `flag-out`, `flagid-in`,
  `flagid-out`, `blocked`, `suricata`, `starred`.
- HTTP API, совместимое с Lotus, и встроенный UI (тёмная/светлая тема, золотой
  акцент `#beb775`): поиск по потокам, обзор, список флагов, таймлайн по тикам.
- Экспорт запросов в скрипты `python-requests` и `pwntools`.

## Сборка и запуск

Нужен тулчейн `blood` (`0.0.28`) в `PATH`. Все команды выполняются из корня
workspace (этой папки).

```bash
blood check libs/rose-core
blood check apps/blood-rose
blood lint libs/rose-core
blood lint apps/blood-rose
blood build blood_rose.main -o build/blood-rose
```

Или через `make`: `make build`, `make check`, `make lint`, `make test`, `make verify`.

### CLI

```bash
# Запуск API и UI (по умолчанию http://127.0.0.1:8080)
ROSE_DB_PATH=blood-rose.json ./build/blood-rose --port 8080 --bind 127.0.0.1

# Импорт одного или нескольких дампов в хранилище и выход
ROSE_DB_PATH=blood-rose.json ./build/blood-rose testdata/starcalc.pcap testdata/tip-toe-flow.pcap

# Показать содержимое хранилища
./build/blood-rose --list
```

UI доступен по адресу <http://127.0.0.1:8080/ui>.

## Настройки (переменные окружения)

| Переменная | По умолчанию | Назначение |
|---|---|---|
| `ROSE_DB_PATH` | `blood-rose.json` | Путь к JSON-хранилищу |
| `LOTUS_TRAFFIC_DIR` | `/traffic` | Каталог, разрешённый для `/download` |
| `DUMP_PCAPS` | значение `LOTUS_TRAFFIC_DIR` | Второй каталог, разрешённый для `/download` |
| `FLAG_REGEX` | `[A-Z0-9]{31}=` | Regex для извлечения флагов |
| `TICK_LENGTH` | `120000` | Длина тика в миллисекундах |
| `FLAG_LIFETIME` | `5` | Время жизни флага в тиках |
| `TICK_START` | `2018-06-27T13:00:00+02:00` | RFC 3339 начало тика 0 |
| `SERVICES` | пусто | Карта сервисов `ip:port=name,ip:port=name` |
| `VM_IP` | пусто | Catch-all сервис `"other"` (в `/services` порт `-1`) |
| `ROSE_MAX_ITEM_BYTES` | `4194304` | Максимальный размер сохраняемых данных одного item |

## HTTP API

| Метод | Путь | Описание |
|---|---|---|
| GET | `/` | Индекс API |
| GET | `/health` | `{"status":"ok","version":"2.0.0","database":"reachable"}` |
| GET | `/version` | Имя и версия |
| GET | `/overview` | Сводка: счётчики, топ тегов, назначения, трафик по часам |
| GET | `/flags` | Найденные флаги и flag-id |
| POST | `/query` | Поиск потоков (regex, CIDR, порты, время, теги, флаги, сервис) |
| GET | `/flow/{id}` | Детали потока с payload item-ами |
| GET | `/stats` | Статистика по тикам (`service`, `tick_from`, `tick_to`) |
| GET | `/tags` | Зарегистрированные теги |
| GET | `/services` | Настроенные сервисы |
| GET | `/tick_info` | Параметры тиков |
| GET | `/flag_regex` | Настроенный regex флагов |
| GET | `/under_attack` | Заглушка `{}` |
| POST | `/star` | Переключить тег `starred` у потока и сохранить |
| POST | `/to_single_python_request` | Конвертировать item (`id`, `index`, `tokenize`, `use_requests_session`) |
| GET | `/to_python_request/{id}` | Все запросы потока в код `requests` |
| GET | `/to_pwn/{id}` | Поток в скрипт pwntools |
| GET | `/download?file=…` | Скачать файл из `LOTUS_TRAFFIC_DIR` или `DUMP_PCAPS` |
| GET | `/ui` | Встроенный одностраничный UI |

Ошибки повторяют поведение Lotus: JSON `{"error": "..."}` со статусами 400/404
для `/query`, `/flow/{id}`, `/star`; текстовые блоки
`There was an error while converting...` и `There was an error while downloading...`
для конвертации и скачивания.

## Структура проекта

```
workspace.blood
apps/blood-rose/        CLI, HTTP-слой, обработчики API, встроенный UI
  main.blood            разбор аргументов, ingest/list/serve
  server.blood          Rose.App (http.App), маршруты, JSON DTO, тесты
  ui.blood              встроенные HTML/CSS/JS
libs/rose-core/         ядро (пакет rose_core)
  model.blood           базовые типы и модель конфигурации
  pcap.blood            чтение libpcap
  net.blood             разбор Ethernet/SLL/IP/TCP/UDP
  flow.blood            сборка потоков, HTTP и поиск флагов
  config.blood          конфигурация из окружения
  timefmt.blood         форматирование/разбор RFC 3339
  store.blood           JSON-хранилище, DTO, ingest, теги
  query.blood           запросы, детали, обзор, статистика, флаги
  export.blood          экспорт в python-requests / pwntools
testdata/               тестовые PCAP и фикстуры
```

Отличия от Lotus описаны в `docs/PORTING.md`.

## Лицензия

GPL-3.0-or-later, как у Lotus и его предшественников. См. `LICENSE` и `NOTICE`.
