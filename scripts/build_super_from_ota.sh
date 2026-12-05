#!/bin/bash
set -e

if [ "$#" -lt 2 ]; then
  echo "Uso: $0 <TCL_128GB_UFS_OTA.zip> <carpeta_salida>"
  exit 1
fi

OTA_ZIP="$1"
OUT_DIR="$2"
IMGS="$OUT_DIR/imgs"
SUPER="$OUT_DIR/super_t671f.img"

mkdir -p "$IMGS"

echo "=== [1/3] Extrayendo payload.bin del OTA ==="
unzip -o "$OTA_ZIP" payload.bin -d "$OUT_DIR"

echo "=== [2/3] Extrayendo particiones con payload-dumper-go ==="
payload-dumper-go -o "$IMGS" "$OUT_DIR/payload.bin"

echo "=== [3/3] Construyendo super_t671f.img (10GB) con lpmake ==="
SZ_SYS=$(stat -c%s "$IMGS/system.img")
SZ_SEXT=$(stat -c%s "$IMGS/system_ext.img")
SZ_PROD=$(stat -c%s "$IMGS/product.img")
SZ_VEND=$(stat -c%s "$IMGS/vendor.img")
SZ_ODM=$(stat -c%s "$IMGS/odm.img")
SZ_OEM=$(stat -c%s "$IMGS/oem.img")
SZ_PRE=$(stat -c%s "$IMGS/preload.img")

lpmake \
  --metadata-size 65536 \
  --super-name super \
  --metadata-slots 3 \
  --device super:10737418240 \
  --group qti_dynamic_partitions_a:10733223936 \
  --group qti_dynamic_partitions_b:10733223936 \
  --partition system_a:readonly:$SZ_SYS:qti_dynamic_partitions_a --image system_a="$IMGS/system.img" \
  --partition system_b:readonly:0:qti_dynamic_partitions_b \
  --partition system_ext_a:readonly:$SZ_SEXT:qti_dynamic_partitions_a --image system_ext_a="$IMGS/system_ext.img" \
  --partition system_ext_b:readonly:0:qti_dynamic_partitions_b \
  --partition product_a:readonly:$SZ_PROD:qti_dynamic_partitions_a --image product_a="$IMGS/product.img" \
  --partition product_b:readonly:0:qti_dynamic_partitions_b \
  --partition vendor_a:readonly:$SZ_VEND:qti_dynamic_partitions_a --image vendor_a="$IMGS/vendor.img" \
  --partition vendor_b:readonly:0:qti_dynamic_partitions_b \
  --partition odm_a:readonly:$SZ_ODM:qti_dynamic_partitions_a --image odm_a="$IMGS/odm.img" \
  --partition odm_b:readonly:0:qti_dynamic_partitions_b \
  --partition oem_a:readonly:$SZ_OEM:qti_dynamic_partitions_a --image oem_a="$IMGS/oem.img" \
  --partition oem_b:readonly:0:qti_dynamic_partitions_b \
  --partition preload_a:readonly:$SZ_PRE:qti_dynamic_partitions_a --image preload_a="$IMGS/preload.img" \
  --partition preload_b:readonly:0:qti_dynamic_partitions_b \
  --output "$SUPER"

echo "=== super_t671f.img generado en $SUPER ==="
