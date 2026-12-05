# TCL 20 SE (UFS 128 GB / 256 GB — T671E / T671F / T671H) Unbrick Guide on Linux

> **Guía completa y probada (5/5 equipos revividos) para recuperar TCL 20 SE con memoria UFS trabados en Fastboot (`slot-unbootable:a: yes`, `Load Error` / `Device Error`) y bootloader bloqueado (`unlocked: no`), 100% desde Linux sin cajas pagas.**

---

## 1. El Problema Real (Por qué fallan casi todos los tutoriales)

Muchos **TCL 20 SE** vendidos bajo el modelo `T671H` / `T671E` / `T671F` (Qualcomm Snapdragon 460 / `SM4250` / `bengal` / `kamorta`) llegan trabados en la pantalla verde de Fastboot (`START`, `DEVICE STATE - locked`) con:
- `slot-unbootable:a: yes`
- `fastboot continue` ➔ `FAILED (remote: 'Failed to load image from partition: Load Error')`

**La trampa de hardware (eMMC vs UFS):**
Existen **3 variantes de memoria distintas** en el TCL 20 SE:
1. **64 GB eMMC** (`T671H` eMMC, sectores de `512 bytes`, `dtbo` de 8 MB) — las ROMs QFIL públicas (`rawprogram0.xml` único) son **solo para esta variante**. Flashearlas en un UFS da `Device Error` o brickea el GPT.
2. **256 GB UFS 2.1 + 6 GB RAM** (chip Samsung `KM2B8001CM-BB01`, sectores de `4096 bytes`, 7 LUNs) ➔ se revive con el backup UFS **`T671E`**.
3. **128 GB UFS 2.1 + 4 GB RAM** (chip Samsung `KM5V8001DM-B622`, sectores de `4096 bytes`, 7 LUNs) ➔ se revive con la **OTA oficial Android 12 `T671F`** convertida a `super.img` con `payload-dumper-go` + `lpmake`.

---

## 2. Requisitos Previos (Linux)

- `git`, `python3`, `pip`, `adb`, `fastboot`, `lpmake` (`android-tools`), `curl`, `unzip`
- [`bkerler/edl`](https://github.com/bkerler/edl) clonado y **parcheado** con `patches/bkerler_edl_tcl_sm4250.patch`
- [`payload-dumper-go`](https://github.com/ssut/payload-dumper-go/releases) (solo para la variante 128 GB `T671F`)
- **Firehose Loader firmado por TCL**: `Firehose_TCL_SM4250.elf` *(HWID `0x001360e10042005d`, PK_HASH `0x0c812bdbac88bf20...` — incluido en paquetes QFIL de TCL 20 SE; no se redistribuye en este repositorio por derechos de autor).*

### Descargar firmware según tu chip UFS
- **Si tu chip es `KM2B8001CM-BB01` (256 GB UFS):**
  - Busca el backup **TCL 20 SE `T671E` Full Backup UFS** (7 LUNs, `gpt_main0.bin`..`gpt_main6.bin`, `super.bin` 10 GB) en Needrom.
- **Si tu chip es `KM5V8001DM-B622` (128 GB UFS):**
  - Descarga la **OTA oficial Android 12 `T671F`** directo del servidor de TCL:
    ```bash
    curl -L "https://g2slave-ap-south-01.tclcom.com/d935b4b1127fbcb17d4f07672088ae1d4fb3b09a/38/846938" -o TCL_128GB_UFS_OTA.zip
    ```
  - Luego ejecuta `scripts/build_super_from_ota.sh` para extraer `payload.bin` y construir `super_t671f.img` (10 GB) con `lpmake`.

---

## 3. Instalar y Parchear `bkerler/edl`

El cargador `Firehose_TCL_SM4250.elf` tiene dos particularidades que hacen fallar a `bkerler/edl` sin parchear:
1. Solo acepta `MaxPayloadSizeToTargetInBytes = 16384` (rechaza `1048576`).
2. Responde a `<read>` enviando los bytes directos sin `<response rawmode="true"/>` previo.

Aplica el parche incluido en este repositorio:
```bash
git clone --depth 1 https://github.com/bkerler/edl.git
cd edl
git apply /ruta/a/patches/bkerler_edl_tcl_sm4250.patch
pip install -r requirements.txt
sudo modprobe -r qcserial  # Evita conflictos con USB en Linux
```

---

## 4. Entrar en Modo EDL 9008 (Sin desarmar)

1. Con el teléfono desconectado, mantén presionados **Volumen Arriba (+) + Volumen Abajo (-) + Power**.
2. Cuando aparezca el menú especial de EDL, suelta todo y presiona **Volumen Arriba (+)** (la pantalla se apaga).
3. Conecta el cable USB a la PC y verifica:
   ```bash
   lsusb | grep 05c6
   # Debe mostrar: ID 05c6:9008 Qualcomm, Inc. Gobi Wireless Modem (QDL mode)
   ```
   *(Nota: Si aparece `Device is in Sahara error state`, desconecta el USB, mantén **Power 15s** para reiniciar y vuelve a entrar a EDL fresco).*

---

## 5. Flashear y Revivir (Sin tocar IMEI / EFS)

> **Truco crítico del Slot A (`0x0087` ➔ `0x006f`):** Si el teléfono vino de fábrica con `slot-unbootable:a: yes`, ejecutar solo `setactiveslot a` NO borra el bit `0x80` (`unbootable`). Los scripts incluidos hacen automáticamente el toggle **`setactiveslot b` ➔ `setactiveslot a`** para limpiar el flag a `0x006f` y alinean **Boot LUN 1** (`setbootablestoragedrive 1`).

### Para TCL 20 SE 256 GB UFS (`KM2B8001CM-BB01`):
```bash
./scripts/unbrick_t671e_256gb_ufs.sh /ruta/edl /ruta/Firehose_TCL_SM4250.elf /ruta/carpeta_T671E_UFS
```

### Para TCL 20 SE 128 GB UFS (`KM5V8001DM-B622`):
```bash
# 1) Construir particiones + super_t671f.img desde el OTA oficial
./scripts/build_super_from_ota.sh TCL_128GB_UFS_OTA.zip ./T671F_OUT

# 2) Flashear en EDL 9008
./scripts/unbrick_t671f_128gb_ufs.sh /ruta/edl /ruta/Firehose_TCL_SM4250.elf ./T671F_OUT
```

Ninguno de los scripts toca `modemst1`, `modemst2`, `fsg`, `fsc`, `persist`, `efsbak`, `simlock` ni `traceability`, por lo que el **IMEI y la señal original se conservan intactos**.

---

## 6. Advertencia de Batería
Si el equipo estuvo guardado mucho tiempo y se reinicia en bucle en el logo de TCL tras flashear, mide la batería: por debajo de **3.6 V** el equipo cae por voltaje al arrancar Android. Reactívala con fuente regulada (**4.15 V – 4.20 V**, límite **0.5 A – 1 A**) en los pines `P+` / `P-` hasta alcanzar **~3.8 V**.

---

## Licencia
MIT License — Uso educativo y de reparación técnica. No incluye ni redistribuye binarios propietarios de TCL ni Qualcomm.
