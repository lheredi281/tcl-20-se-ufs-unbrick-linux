#!/bin/bash
set -e

if [ "$#" -lt 3 ]; then
  echo "Uso: $0 <ruta_edl_dir> <ruta_Firehose_TCL_SM4250.elf> <ruta_carpeta_T671F_OUT>"
  exit 1
fi

EDL_DIR="$1"
LOADER="$2"
OUT_DIR="$3"
IMGS="$OUT_DIR/imgs"
SUPER="$OUT_DIR/super_t671f.img"
EDL="sudo python3 $EDL_DIR/edl.py"

echo "=== [1/5] Activando Slot A (toggle b -> a para limpiar bit unbootable 0x80) ==="
$EDL setactiveslot b --loader="$LOADER" || true
$EDL setactiveslot a --loader="$LOADER" || true

echo "=== [2/5] Flasheando particiones oficiales T671F Android 12 en Slot A ==="
for NAME in \
  xbl xbl_config abl tz rpm hyp keymaster \
  devcfg qupfw dsp modem bluetooth \
  imagefv uefisecapp featenabler \
  boot vbmeta vbmeta_system dtbo recovery; do
  if [ -f "$IMGS/${NAME}.img" ]; then
    echo ">>> Flashing ${NAME}_a (${NAME}.img)..."
    $EDL w "${NAME}_a" "$IMGS/${NAME}.img" --memory=ufs --loader="$LOADER"
  fi
done

echo "=== [3/5] Alineando Boot LUN 1 y limpiando misc/metadata/userdata ==="
$EDL setbootablestoragedrive 1 --loader="$LOADER"
$EDL e misc --memory=ufs --loader="$LOADER"
$EDL e metadata --memory=ufs --loader="$LOADER"
$EDL e userdata --memory=ufs --loader="$LOADER"

echo "=== [4/5] Flasheando super_t671f.img (10GB Android 12 T671F) ==="
$EDL w super "$SUPER" --memory=ufs --loader="$LOADER"

echo "=== [5/5] Reiniciando dispositivo ==="
$EDL reset --loader="$LOADER" || true
echo "=== T671F 128GB COMPLETADO CON EXITO ==="
