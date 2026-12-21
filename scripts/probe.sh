#!/usr/bin/env bash
# Отдельная копия EDT на каждый IU. В sync передаём результат для каждой строки plugins.tsv.
set -euo pipefail
line="${1:?Укажите линию EDT}"
list=probe/plugins.tsv
results=results.tsv
[[ -f $list ]] || { echo "Не найден $list"; exit 1; }
: > "$results"
if [[ ! -s $list ]]; then
  echo "Для EDT $line нет отложенных плагинов"
  exit 0
fi

edt=$(ls -d /opt/1C/1CE/components/1c-edt-"$line".* 2>/dev/null | sort -V | tail -1 || true)
[[ -n $edt ]] || { echo "EDT $line не установлена на раннере"; exit 1; }
while IFS=$'\t' read -r id iu; do
  [[ $id =~ ^[a-zA-Z0-9_][a-zA-Z0-9_.-]*$ && $iu =~ ^[a-zA-Z0-9_.-]+\.feature\.group$ ]] || exit 1
  repo=$(realpath -e "probe/sources/$id")
  export VERIFY_SANDBOX="/tmp/verify-$line-$GITHUB_RUN_ID-$GITHUB_RUN_ATTEMPT-$id"
  rc=0
  bash scripts/verify.sh "$edt" "file:$repo" "$iu" </dev/null >verify.log 2>&1 || rc=$?
  cat verify.log
  case "$rc" in
    0) echo "- $id установлен на EDT $line" >> "$GITHUB_STEP_SUMMARY" ;;
    2)
      {
        echo "### $id пока не устанавливается на EDT $line"
        echo
        # Выводим причины даже в начале длинного журнала. Для неизвестного формата оставляем конец лога.
        found=false
        while IFS= read -r msg; do
          if [[ $msg =~ [Rr]equirement|[Dd]ependency|Cannot|Software\ being|Only\ one|From:|To:|[Тт]ребу|[Тт]ребован|[Зз]ависим|[Нн]е\ уда ]]; then
            printf '    %s\n' "$msg"
            found=true
          fi
        done < verify.log
        if [[ $found == false ]]; then
          while IFS= read -r msg; do printf '    %s\n' "$msg"; done < <(tail -n 40 verify.log)
        fi
        echo
      } >> "$GITHUB_STEP_SUMMARY"
      ;;
    *) echo "Не удалось проверить $id на EDT $line"; exit 1 ;;
  esac
  printf '%s\t%s\t%s\n' "$id" "$iu" "$rc" >> "$results"
done < "$list"
