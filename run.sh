#!/usr/bin/env bash
# $1 = preset ИЛИ страны через запятую ИЛИ special: 'original'
# $2 = страны через запятую (опционально, перекрывает $1 если он был странами)

# Значения по умолчанию
PRESET="extended"
COUNTRIES=""
MODE="modified"  # modified|original

# Разбор аргументов
if [ "$#" -ge 1 ]; then
    case "$1" in
        full|extended|mini)
            # Явно указан пресет
            PRESET="$1"
            ;;
        original)
            # Специальный режим: НЕ модифицировать базу, а использовать оригинал
            MODE="original"
            ;;
        "" )
            # Пустая строка — оставляем extended
            ;;
        * )
            # Любое другое значение — считаем списком стран для пресета по умолчанию
            COUNTRIES="$1"
            ;;
    esac
fi

# Если указан второй аргумент — это всегда страны (перекрывает COUNTRIES из $1)
if [ "$#" -ge 2 ]; then
    COUNTRIES="$2"
fi

echo "Режим (Mode): $MODE"
if [ "$MODE" = "modified" ]; then
    echo "Пресет (Preset): $PRESET"
    if [ -n "$COUNTRIES" ]; then
        echo "Фильтр стран (Countries filter): $COUNTRIES"
    else
        echo "Фильтр стран (Countries filter): ALL"
    fi
else
    echo "Используется ОРИГИНАЛЬНАЯ база без модификаций (Using ORIGINAL regdb without modifications)"
fi

# Обновление db.txt.orig до последней версии wireless-regdb с kernel.org
echo "Обновление базы с kernel.org (Updating regdb from kernel.org)..."
bash update_regdb.sh

if [ "$MODE" = "modified" ]; then
    echo "Генерация модифицированной db.txt (Generating modified db.txt)..."
    python3 db_txt_modificator.py db.txt.orig db.txt "$PRESET" "$COUNTRIES"
else
    echo "Копирование оригинальной db.txt (Copying original db.txt)..."
    cp db.txt.orig db.txt
fi

echo "Сборка regulatory.db для OpenWrt (Building regulatory.db for OpenWrt)..."
python3 db2fw.py regulatory.db db.txt
echo "Готово (Done)."
