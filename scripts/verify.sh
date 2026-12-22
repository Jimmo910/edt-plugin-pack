#!/usr/bin/env bash
# scripts/verify.sh — проверка установки набора на 1C:EDT (Linux, self-hosted runner).
# Ставит фичи набора на КОПИЮ установленной EDT через штатный p2 director (launcher EDT
# сам поднимает director на своём JDK). Аналог Windows-verify.ps1, но без pwsh.
#
# ВАЖНО: launcher 1cedt может вернуть код 0, даже если director не смог разрешить
# зависимости. Поэтому гейт — ФАКТ установки: после установки проверяем, что КАЖДЫЙ
# запрошенный IU присутствует в -listInstalledRoots; если хоть один отсутствует — провал.
#
# Коды выхода: 0 — установлено, 2 — IU отсутствует, 1 — ошибка самой проверки.
# Использование:
#   verify.sh <EDT_HOME> <REPO_URI> <IUS>
#     EDT_HOME — каталог установленной EDT (например /opt/1C/1CE/components/1c-edt-2026.2.1+3-x86_64)
#     REPO_URI — p2-репозиторий: "jar:file:/path/pack.zip!/" (zip) или "file:/path/site" (каталог)
#     IUS      — список feature.group через запятую
#   Песочницу можно переопределить переменной VERIFY_SANDBOX.
set -euo pipefail

EDT_HOME="${1:?EDT_HOME required}"
REPO="${2:?repository URI required}"
IUS="${3:?IU list required}"
IUS="${IUS//$'\r'/}"   # ius.txt мог прийти с Windows (CRLF) — убираем \r из id фич
SANDBOX="${VERIFY_SANDBOX:-/tmp/edt-verify-sandbox}"

[ -x "$EDT_HOME/1cedt" ] || { echo "Не найден launcher $EDT_HOME/1cedt"; exit 1; }

# Выбор JVM — ЯВНО, через -vm.
# Лаунчер 1cedt ищет JDK-компонент относительно своего расположения
# (…/components/1c-edt-*/../axiom-jdk-full-*). Песочница — копия в /tmp, соседнего JDK там нет,
# и лаунчер уходит на системную java. Для линии 2026.1 это СЛУЧАЙНО совпадало (в контейнере
# openjdk-17, а EDT требует ровно 17), поэтому verify годами шёл на системной JVM незаметно.
# EDT 2026.2 требует 25 — совпадение кончилось: «Provided Java does not match the required
# version 25: /bin/java», director rc=1 и все фичи «не установились».
# JAVA_HOME лаунчер игнорирует (проверено), PATH работает, но -vm не зависит от окружения.
#
# requiredJavaVersion — МИНИМУМ, а не точное совпадение: EDT 2026.1 (требует 17) штатно
# стартует на JDK 25 (проверено на раннере). Поэтому берём любую JVM не ниже требуемой,
# предпочитая точное совпадение. Строгое равенство сажало бы verify линии 2026.1 на один
# лишь системный пакет openjdk-17: установка 2026.2 подняла общий axiom-jdk-компонент до 25,
# и 17-го в составе EDT больше нет — снос пакета ронял бы verify обеих линий разом.
req=""
while IFS= read -r line || [[ -n $line ]]; do
  if [[ $line =~ -Dosgi\.requiredJavaVersion=([0-9]+) ]]; then req="${BASH_REMATCH[1]}"; break; fi
done < "$EDT_HOME/1cedt.ini"
[ -n "$req" ] || { echo "не удалось прочитать requiredJavaVersion из $EDT_HOME/1cedt.ini"; exit 1; }
JAVA_BIN=""; JAVA_VER=""
for cand in /opt/1C/1CE/components/axiom-jdk-full-*/bin/java /usr/lib/jvm/*/bin/java "$(command -v java || true)"; do
  [ -x "$cand" ] || continue
  # Кандидат может быть нерабочим (битый пакет, чужая архитектура): под set -e + pipefail
  # присваивание из падающего конвейера убило бы скрипт молча, до проверки ниже.
  vout=$("$cand" -version 2>&1) || continue
  # Берём ПЕРВУЮ подходящую строку, а не первую строку вывода: JVM может напечатать раньше
  # «Picked up JAVA_TOOL_OPTIONS: …» или предупреждение — тогда привязка к первой строке
  # отвергла бы вообще всех кандидатов и обрушила verify обеих линий.
  v=""
  while IFS= read -r line; do
    if [[ $line =~ version\ \"([0-9]+) ]]; then v="${BASH_REMATCH[1]}"; break; fi
  done <<< "$vout"
  [ -n "$v" ] || continue
  [ "$v" -ge "$req" ] 2>/dev/null || continue
  [ -n "$JAVA_BIN" ] || { JAVA_BIN="$cand"; JAVA_VER="$v"; }          # первая подходящая — запасной вариант
  [ "$v" = "$req" ] && { JAVA_BIN="$cand"; JAVA_VER="$v"; break; }    # точное совпадение лучше
done
[ -n "$JAVA_BIN" ] || { echo "не найдена Java >= $req, нужная для $EDT_HOME (искали axiom-jdk-компоненты, /usr/lib/jvm, PATH)"; exit 1; }

echo ">> verify: EDT_HOME=$EDT_HOME"
echo ">> repo   =$REPO"
echo ">> IUs    =$IUS"
echo ">> java   =$JAVA_BIN (Java $JAVA_VER, EDT требует >= $req)"

# Песочница занимает место на диске, и её имя уникально на прогон (VERIFY_SANDBOX с RUN_ID).
# Поэтому оборванный job (отмена, 24ч-таймаут очереди, ошибка cp) раньше оставлял её навсегда:
# несколько обрывов забили бы диск раннера, и умирали бы уже все прогоны. Чистим через trap,
# а заодно подметаем брошенные песочницы прошлых прогонов старше суток.
cleanup() { rm -rf "$SANDBOX"; }
trap cleanup EXIT INT TERM
# ВНИМАНИЕ: критерий возраста — ctime, а НЕ mtime: каталог, скопированный с сохранением атрибутов,
# наследует mtime эталона, и свежая песочница соседнего job'а выглядела бы старой.
case "$SANDBOX" in
  /tmp/*) find /tmp -maxdepth 1 -type d -name 'verify-*' ! -path "$SANDBOX" -ctime +0 -exec rm -rf {} + 2>/dev/null || true ;;
esac

# Ставим в изолированную песочницу, чтобы не портить эталонную установку.
# plugins и features - это почти все 7 ГБ EDT, поэтому берём их жёсткими ссылками: полная копия на
# каждый прогон забивала диск хоста. p2 добавляет туда новые файлы и убирает старые, это меняет каталог
# песочницы, а не эталон (проверено установкой набора на 2027.1).
# Остальное (configuration, p2, 1cedt.ini, artifacts.xml) меняется на месте и копируется.
# Запись через ссылку испортила бы эталон, поэтому после установки сверяем его со снимком.
snapshot() {  # тип, права, владелец, размер, время изменения, путь; ctime не годится: его меняет сама ссылка
  (cd "$EDT_HOME" && find . -printf '%y %m %U:%G %s %T@ %p\n' | LC_ALL=C sort | sha256sum)
}
before=$(snapshot)
rm -rf "$SANDBOX"
mkdir -m 700 "$SANDBOX"
for item in "$EDT_HOME"/* "$EDT_HOME"/.[!.]*; do
  [ -e "$item" ] || [ -L "$item" ] || continue
  case "${item##*/}" in
    plugins|features)
      if ! cp -al "$item" "$SANDBOX/"; then
        echo "Не удалось создать жёсткие ссылки на $item: песочница должна быть на одной файловой системе с EDT"
        exit 1
      fi ;;
    *) cp -a "$item" "$SANDBOX/" ;;
  esac
done

dir_rc=0
log="$SANDBOX/director.log"
"$SANDBOX/1cedt" -vm "$JAVA_BIN" -clean -purgeHistory -application org.eclipse.equinox.p2.director \
  -noSplash -consoleLog -repository "$REPO" -installIUs "$IUS" >"$log" 2>&1 || dir_rc=$?
cat "$log"
echo ">> director rc=$dir_rc"
echo ">> записано в песочницу: $(find "$SANDBOX" -type f -links 1 -printf '%s\n' | awk '{s+=$1} END {printf "%.1f", s/1048576}') МБ"

# У рабочей EDT уже есть корневые IU. При сбое чтения профиля судить о совместимости нельзя.
if ! roots=$("$SANDBOX/1cedt" -vm "$JAVA_BIN" -application org.eclipse.equinox.p2.director -noSplash -consoleLog \
  -listInstalledRoots); then
  echo "$roots"
  echo "Не удалось прочитать список установленных IU"
  exit 1
fi
# director выводит id/версия. Сравниваем целиком, чтобы не принять за IU подстроку в журнале.
declare -A installed=()
while IFS= read -r line; do
  line=${line%$'\r'}
  if [[ $line =~ ^[[:space:]]*([a-zA-Z0-9_.-]+)([/=[:space:]][0-9][^[:space:]]*)?[[:space:]]*$ ]]; then
    installed["${BASH_REMATCH[1]}"]=1
  fi
done <<< "$roots"
if (( ${#installed[@]} == 0 )); then
  echo "director не вернул список корневых IU"
  echo "$roots"
  exit 1
fi
if [ "$(snapshot)" != "$before" ]; then
  echo "Исходная EDT $EDT_HOME изменилась во время проверки: переустановите её и не используйте жёсткие ссылки"
  exit 1
fi
missing=()
IFS=',' read -ra arr <<< "$IUS"
for iu in "${arr[@]}"; do
  [[ -n ${installed[$iu]:-} ]] || missing+=("$iu")
done

if [ "${#missing[@]}" -ne 0 ]; then
  # Недоступный репозиторий, сбой JVM или ошибка ввода-вывода должны остановить и probe.
  output=$(<"$log")
  infra='No repository found|Unable to read repository|Error reading|No space left|Permission denied|OutOfMemoryError|An error occurred while collecting items|Could not create the Java Virtual Machine|Unable to acquire application service'
  conflict='Missing requirement|Cannot satisfy dependency|Cannot complete the install|Only one of the following can be installed|Не уда[её]тся завершить установку|Отсутствует требование'
  if [[ $output =~ $infra || ( $dir_rc != 0 && ! $output =~ $conflict ) ]]; then
    echo "Ошибка запуска или работы director (код $dir_rc)"
    exit 1
  fi
  echo "Не установились на $EDT_HOME — ${missing[*]}"
  exit 2
fi
echo "VERIFY OK ($EDT_HOME): установлены все ${#arr[@]} фич"
