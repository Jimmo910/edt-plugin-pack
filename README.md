# Набор плагинов 1C:EDT

[![Build, Verify & Release](https://github.com/Jimmo910/edt-plugin-pack/actions/workflows/build-release.yml/badge.svg)](https://github.com/Jimmo910/edt-plugin-pack/actions/workflows/build-release.yml)
[![Auto-update plugins](https://github.com/Jimmo910/edt-plugin-pack/actions/workflows/auto-update.yml/badge.svg)](https://github.com/Jimmo910/edt-plugin-pack/actions/workflows/auto-update.yml)
[![Последний релиз](https://img.shields.io/github/v/release/Jimmo910/edt-plugin-pack)](https://github.com/Jimmo910/edt-plugin-pack/releases/latest)
[![1C:EDT](https://img.shields.io/badge/1C%3AEDT-2026.2-blue)](https://edt.1c.ru/)

Набор полезных **сторонних** плагинов 1C:EDT — ставится галочкой на одной категории:
**по ссылке** (update site, с обновлениями) или **офлайн-архивом**. Поддерживается версия EDT
**2026.2** (набор проверяется установкой на реальную EDT).

> **1C:EDT 2026.1 снята с поддержки.** Последняя сборка под неё — в релизе
> [v2.2.8](https://github.com/Jimmo910/edt-plugin-pack/releases/tag/v2.2.8)
> (`EDT-Plugin-Pack-2026.1-2.2.8.zip`), она остаётся доступной, но больше не обновляется;
> update site по адресу `…/2026.1/` больше не публикуется. Причина — новые версии плагинов
> перестали ставиться на 2026.1: EDT MCP 2.27.2 требует пакет `com._1c.g5.v8.dt.bsl.resource [15.4.1,16.0.0)`,
> которого в 2026.1 нет (авто-обновление не прошло verify, issue #10).
>
> **1C:EDT 2025.2** снята с поддержки раньше: последняя сборка — в релизе
> [v1.1.4](https://github.com/Jimmo910/edt-plugin-pack/releases/tag/v1.1.4).

## Что входит в набор

| Плагин | Версия | Лицензия | Что делает |
|--------|--------|----------|------------|
| [EDT Extension Tweaks](https://github.com/Xelgo/edt-extension-tweaks) | 1.1.36 | EPL-2.0 | общий BSL-контекст, конструктор запросов, цепочки обновления |
| [Disable Editing Plugin](https://gitlab.com/marmyshev/edt-editing) | 0.7.0 | EPL-2.0 | объекты «только для чтения» по правилам |
| [EDT Test Runner](https://github.com/bia-technologies/edt-test-runner) | 25.01 | Apache-2.0 | запуск/отладка юнит-тестов (YAXUnit) |
| [Configuration Repository (PluginEDT)](https://github.com/ZigRinat85/PluginEDT) | 2026.2.1 | EPL-2.0 | работа с хранилищем конфигурации 1С |
| [AnyEdit Tools](https://github.com/iloveeclipse/anyedittools) | 2.7.3 | EPL-2.0 | сравнение, буфер обмена, автоформат |
| [IndentGuide](https://github.com/marmyshev/indent-guide) | 2.2.5 | MIT | направляющие отступов в редакторе |
| [EDT Fast Button](https://github.com/Jimmo910/edt-fast-button) | 0.1.5 | EPL-2.0 | быстрые кнопки безопасных Git-операций |
| [EDT Comfort](https://github.com/tormozit/EDT.Comfort) | 1.0.16 | MIT | навигация, наборы объектов, редактор BSL, отладка, сравнение; интеграция с ИР |
| [Git Flow](https://github.com/Oxotka/git-flow-edt) | 0.20.1 | MIT | подготовка файлов, коммиты, синхронизация, ветки и граф истории |
| [EDT MCP Server](https://github.com/DitriXNew/EDT-MCP) | 2.27.2 | **AGPL-3.0** | MCP-сервер для AI-ассистентов _(отдельная категория)_ |
| [YAXUnit](https://github.com/bia-technologies/yaxunit) | 25.12 | Apache-2.0 | движок тестов — расширение 1С `.cfe` (не плагин EDT, ставится в ИБ) |

Что менялось от релиза к релизу — в [CHANGELOG.md](CHANGELOG.md) (собирается автоматически) и в
описании каждого релиза на странице [Releases](https://github.com/Jimmo910/edt-plugin-pack/releases).

## Требования
- Установленная **1C:EDT 2026.2** — больше для установки ничего не нужно.
  (Java отдельно не нужна: EDT берёт её из своего состава.)
- (Только для сборки из исходников: PowerShell 7+ и Java 17.)

## Установка

### Вариант 1 — по ссылке (рекомендуется)
На update site всегда лежит последний прошедший проверку релиз; установленные так плагины
обновляются штатно (**Справка → Проверить обновления**).

1. В 1C:EDT: **Справка → Установить новое ПО…** (Install New Software) → **Add…** → вставить URL под свою версию EDT:

   | Ваша 1C:EDT | URL update site |
   |-------------|-----------------|
   | **2026.2**  | `https://jimmo910.github.io/edt-plugin-pack/2026.2/` |

2. Отметить категорию **«Набор плагинов 1C:EDT»** — поставит все плагины разом
   (категория **«EDT MCP (AGPL-3.0)»** — опционально).
3. Внизу **снять** галку «Обращаться ко всем сайтам обновления…».
4. Далее → принять лицензии → «Install anyway» на предупреждении о подписи → перезапустить EDT.

### Вариант 2 — офлайн-архив (для машин без интернета)
На странице [Releases](https://github.com/Jimmo910/edt-plugin-pack/releases) — последний релиз `vX.Y.Z`
— архив под вашу версию EDT:

| Ваша 1C:EDT | Файл |
|-------------|------|
| **2026.2**  | `EDT-Plugin-Pack-2026.2-X.Y.Z.zip` |

Установка та же, только на шаге 1: **Add… → Archive…** → выбрать скачанный архив.

### YAXUnit (для запуска тестов)
`YAXUnit` — это **расширение конфигурации 1С** (`.cfe`), а не плагин EDT. Из папки `yaxunit/` в архиве
загрузите `.cfe` в информационную базу (Конфигуратор → Расширения конфигурации). Нужен для `edt-test-runner`.

## FAQ
- **«Невозможно найти … .zip!/» при установке.** Указывайте архив через **Add → Archive**; архив самодостаточен
  (p2-репозиторий лежит в корне, папки `yaxunit/`/`licenses/` Eclipse игнорирует).
- **Просит «Install anyway» из-за подписи.** Это нормально — community-плагины не подписаны.
- **Зачем снимать «обращаться ко всем сайтам».** Чтобы p2 не опрашивал посторонние (возможно мёртвые)
  сайты из вашего списка и ставил только из этого архива.
- **Плагин не нужен / мешает.** Снять можно через Справка → О программе → Сведения об установке → Uninstall.
- **Не нашли нужный плагин / что-то не ставится.** Заведите [issue](https://github.com/Jimmo910/edt-plugin-pack/issues).

## Лицензии
Включаются только плагины, чьи лицензии допускают повторное распространение. Тексты — в `licenses/`,
сводка по дистрибутиву — `licenses/NOTICES.md`. EDT MCP (AGPL-3.0) включён неизменённым, отдельной
категорией, со ссылкой на исходники (AGPL §6). Сам инструментарий репозитория — под [MIT](LICENSE).

---

## Для сопровождающих

### Сборка из исходников
```powershell
pwsh -NoProfile -File scripts/build.ps1 -Target 2026.2
```
Результат — `build/dist/EDT-Plugin-Pack-<edtLine>-<версия>.zip`. Проверка установки на копии EDT:
`scripts/verify.ps1` (Windows) или `scripts/verify.sh` (Linux). Папка `build/` — рабочая, в git не попадает.
`p2/category.xml` генерируется при сборке (в git его нет).
`CHANGELOG.md` тоже генерируется — `scripts/changelog.sh [версия]` собирает его из тегов и коммитов,
оба релизных workflow обновляют файл сами; править руками бесполезно.

### Как добавить плагин или версию EDT
Добавить **плагин** — объект в `plugins[]` в каждый `manifests/<линия>.json` (сейчас один — `manifests/2026.2.json`):
`id`, `name`, `version`, `license`, `category` (`main`/`mcp`), `featureId` (точный id фичи →
IU `<featureId>.feature.group`), `repoUrl`, блок `source` (`zip` | `gitlab-package` | `p2-publish`) и
блок `update` для авто-обновления (`gh-release` | `gh-jars` | `gitlab-package`; `hold:true` — заморозить версию).
Правило: **без файла LICENSE в апстриме плагин не добавляем** (см. отложенный `edt.cf_builder`).
Проверьте локально `build.ps1 -Target … && verify.ps1`.

Добавить **версию EDT** (напр. 2027.1): создать `manifests/2027.1.json`, установить эту EDT на self-hosted
runner, добавить `'2027.1'` в матрицы `target` в обоих workflow. Остальное (описание релиза, таблица версий
в README, публикация на Pages) выводится из `manifests/*.json` и правок не требует.
Снятие линии — обратные действия: удалить манифест и убрать из матриц.

### CI / автоматизация
Матрица `target` (сейчас `[2026.2]`): **build** (облачный Windows + ванильный Eclipse, без 1C:EDT) → **verify**
(self-hosted runner с реальной 1C:EDT) → **release** (один релиз `vX.Y.Z` с архивом под каждую линию,
только при успешном verify). **Auto-update** (пн 06:00 UTC + кнопка) сверяет версии с upstream, собирает,
проверяет на реальной EDT и при успехе выпускает релиз; несовместимая версия release не проходит — заводится issue.

### Политика версий и `hold`
Версия пакета (`package.version`) единая для всех архивов, патч бампается авто-обновлением. Линии
обновляются независимо, поэтому перед сборкой версия выравнивается по всем манифестам
(`scripts/sync-version.ps1`, job `sync`) — имя архива содержит версию, разъехаться она не должна.
`update.hold:true` фиксирует версию плагина (например, если новая версия не ставится на одну из линий).
Сейчас зафиксированных плагинов нет.
