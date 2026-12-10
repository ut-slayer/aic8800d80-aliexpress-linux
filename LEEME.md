# Adaptador USB KEBIDUMEI AX900 (AIC8800D80) WiFi 6 + Bluetooth 5.4 en Linux

*[English version](README.md)*

Esto es para el adaptador USB **KEBIDUMEI AX900** que se vende en AliExpress como "WiFi 6 +
Bluetooth 5.4, AX900, Driver Free" (artículo [1005013059753530](https://es.aliexpress.com/item/1005013059753530.html),
variante "900Mbps y BT5.4"). Es un pincho negro pequeño con el logo verde "WiFi 6 / Driver Free"
y el texto "BT+AX900 USB Adapter".

<img src="images/kebidumei-ax900.jpg" alt="Adaptador USB KEBIDUMEI AX900" width="300">

**El anuncio dice que el chip es un Realtek RTL8851BU, pero el que llegó es un AICSemi
AIC8800D80**, que necesita un driver completamente distinto. Las propias fotos de instalación del
anuncio lo delatan: el instalador de Windows que enseñan es `aic8800d80 windows wifi driver install.exe`.

<img src="images/listing-step2-aic8800d80-installer.jpg" alt="Paso de instalación del anuncio con el instalador aic8800d80" width="500">

 Es de doble banda (2,4 y 5 GHz),
WiFi 6 y trae Bluetooth. Linux no trae driver para él. Este repositorio lo hace funcionar con el
[driver aic8800 de Radxa](https://github.com/radxa-pkg/aic8800) y una regla udev.

Es probable que otros adaptadores con el mismo chip también funcionen: comprueba los IDs USB de
abajo. Las variantes de 150 Mbps del anuncio no se han probado y seguramente llevan otro chip.

Probado en Ubuntu 26.04 (kernel 7.0) y Ubuntu 26.10 (kernel 7.3), x86_64.

## ¿Es mi adaptador?

Enchúfalo y ejecuta `lsusb`. Cambia de identidad USB tres veces:

| Fase | ID USB | Qué es | Quién lo pasa a la siguiente |
|---|---|---|---|
| 1 | `a69c:5721` | CD virtual falso con el instalador de Windows | la regla udev (`usb_modeswitch -K`) |
| 2 | `a69c:8d80` | chip esperando el firmware | el módulo `aic_load_fw` |
| 3 | `368b:8d81` | WiFi + Bluetooth listos | `aic8800_fdrv` (WiFi), `btusb` (Bluetooth) |

Si antes de instalar nada te sale `a69c:5721`, esto es para ti. Si en cambio te sale un ID de
Realtek (`0bda:…`), te ha llegado un RTL8851BU y necesitas otro driver.
Si se queda en la fase 1 o 2, no aparece la interfaz WiFi.

## Instalación

```bash
git clone https://github.com/ut-slayer/aic8800d80-aliexpress-linux.git
cd aic8800d80-aliexpress-linux
./install.sh
```

Después, desenchufa el adaptador y vuelve a enchufarlo. Aparece una interfaz `wlx…` nueva en
NetworkManager.

`install.sh` descarga la versión `5.0+git20260123.5f7be68d-11` del driver de Radxa (la probada
aquí), comprueba su SHA-256, la instala con DKMS (se recompila sola con cada kernel nuevo) y
copia la regla udev a `/etc/udev/rules.d/`.

**¿No tienes otra conexión?** Desde otro ordenador, descarga estos dos archivos de la
[página de la versión en Radxa](https://github.com/radxa-pkg/aic8800/releases/tag/5.0%2Bgit20260123.5f7be68d-11),
ponlos en una carpeta junto a este repositorio y ejecuta `./install.sh esa-carpeta`:

- `aic8800-firmware_5.0+git20260123.5f7be68d-11_all.deb`
- `aic8800-usb-dkms_5.0+git20260123.5f7be68d-11_all.deb`

También hacen falta `usb-modeswitch`, `dkms` y las cabeceras del kernel, que la mayoría de
instalaciones de escritorio ya tienen.

## Qué hace la regla udev

[`70-aic8800d80-aliexpress.rules`](70-aic8800d80-aliexpress.rules) hace tres cosas:

1. **Expulsa el CD falso** (`a69c:5721`) para que pase a modo WiFi. La base de datos de
   `usb-modeswitch` no conoce este aparato.
2. **Le enseña al driver el ID `368b:8d81`**, que la versión actual de Radxa no trae. Ya está
   añadido en el código de Radxa ([radxa-pkg/aic8800#118](https://github.com/radxa-pkg/aic8800/pull/118),
   diciembre de 2026); cuando salga una versión que lo incluya, esta parte sobra.
3. **Oculta el Bluetooth**, ver más abajo.

## Bluetooth

El adaptador tiene Bluetooth, pero **solo funciona con el firmware que carga Windows**.
Esta revisión del chip es `chip_id=7, chip_mcu_id=1`:

- **Con el firmware de Radxa, el Bluetooth no responde** (`HCI reset -110` en `dmesg`), así que
  la regla udev lo oculta.
- **Con el firmware que carga Windows, sí funciona** con el driver `btusb` normal. Si tienes
  arranque dual y reinicias de Windows a Linux sin desenchufar el adaptador ni apagar del todo,
  conserva ese firmware y puedes activar el Bluetooth con:

  ```bash
  ./enable-bluetooth.sh
  ```

  El WiFi sigue funcionando. Si lo desenchufas o apagas del todo, el Bluetooth vuelve a dejar de
  ir hasta que pases otra vez por Windows.

En Windows no necesita driver: lo maneja el controlador Bluetooth genérico de Microsoft.

**Posible arreglo permanente (no probado aquí):** la rama `legacy-mcu1` de
[shenmintao/aic8800d80](https://github.com/shenmintao/aic8800d80/tree/legacy-mcu1) está hecha para
esta revisión del chip. Para probarla, quita antes el driver de Radxa y la regla 3.

**Dispositivos Bluetooth y arranque dual:** como Windows y Linux usan el mismo adaptador, un
dispositivo emparejado en uno puede conectarse en el otro sin mandar pulsaciones. Olvídalo y
emparéjalo de nuevo.

## Si no funciona

1. `lsusb | grep -iE 'a69c|368b'`: ¿en qué fase está? (tabla de arriba).
2. `dkms status | grep aic`: tiene que decir `installed` para tu kernel (`uname -r`).
   Si no, ejecuta `sudo dkms autoinstall` y mira `/var/lib/dkms/aic8800-usb/*/build/make.log`.
3. `journalctl -k -b | grep -iE 'aic|8d81'`: errores del driver.
4. Desenchufar y volver a enchufar suele bastar.

El aviso de `trace_printk` / "DEBUG kernel" en `dmesg` lo provoca el driver y es inofensivo.

## Rendimiento

En una red de 5 GHz, canal 36, 80 MHz, WiFi 6: enlace de 324–432 Mbps de bajada y 216–360 Mbps de
subida, con −54 a −59 dBm. Las descargas reales las limitaba la conexión a internet, no el adaptador.

## Créditos

El driver y el firmware son el [empaquetado de Radxa](https://github.com/radxa-pkg/aic8800) del
código de AICSemi. El código del driver es GPL-2.0 y el empaquetado de Radxa, GPL-3.0 o posterior. Este repositorio solo añade la regla udev, los scripts y las notas. Las dos imágenes son del
anuncio del vendedor en AliExpress y están solo para identificar el producto.

Todo lo demás de este repositorio tiene [licencia MIT](LICENSE).
