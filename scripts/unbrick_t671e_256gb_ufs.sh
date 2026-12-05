#!/bin/bash
set -e

if [ "$#" -lt 3 ]; then
  echo "Uso: $0 <ruta_edl_dir> <ruta_Firehose_TCL_SM4250.elf> <ruta_carpeta_T671E_UFS>"
  exit 1
fi

EDL_DIR="$1"
LOADER="$2"
FW="$3"
EDL="sudo python3 $EDL_DIR/edl.py"

echo "=== [1/5] Activando Slot A (toggle b -> a para limpiar bit unbootable 0x80) ==="
$EDL setactiveslot b --loader="$LOADER" || true
$EDL setactiveslot a --loader="$LOADER" || true

echo "=== [2/5] Flasheando 24 particiones UFS de T671E en Slot A ==="
for PART in \
  xbl_a xbl_config_a abl_a tz_a rpm_a hyp_a keymaster_a \
  cmnlib_a cmnlib64_a devcfg_a qupfw_a dsp_a modem_a bluetooth_a \
  imagefv_a uefisecapp_a featenabler_a mdtp_a mdtpsecapp_a \
  boot_a vbmeta_a vbmeta_system_a dtbo_a recovery_a; do
  if [ -f "$FW/${PART}.bin" ]; then
    echo ">>> Flashing $PART (${PART}.bin)..."
    $EDL w "$PART" "$FW/${PART}.bin" --memory=ufs --loader="$LOADER"
  fi
done

echo "=== [3/5] Alineando Boot LUN 1 y limpiando misc/metadata/userdata ==="
$EDL setbootablestoragedrive 1 --loader="$LOADER"
$EDL e misc --memory=ufs --loader="$LOADER"
$EDL e metadata --memory=ufs --loader="$LOADER"
$EDL e userdata --memory=ufs --loader="$LOADER"

echo "=== [4/5] Flasheando super.bin (10GB UFS) ==="
$EDL w super "$FW/super.bin" --memory=ufs --loader="$LOADER"

echo "=== [5/5] Reiniciando dispositivo ==="
$EDL reset --loader="$LOADER" || true
echo "=== COMPLETADO CON EXITO ==="
