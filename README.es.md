# Interruptor de región para Deadlock

Otro idioma: [English](README.md)

Herramienta pequeña para elegir en qué región jugar **Deadlock** (Valve, app 1422450).
Bloquea las IPs de los *relays* de Steam Datagram Relay (SDR) en el firewall del
sistema. No modifica el juego, Steam ni los archivos de configuración.

> Aviso: no está afiliado con Valve. Bloquear relays **inclina** el
> emparejamiento, no lo garantiza: SDR puede seguir enrutando una partida por un
> relay que quedó abierto. Si el cambio no se nota, reinicia Deadlock (o Steam).
> Úsalo bajo tu responsabilidad.

> Estado: la GUI y la CLI de Linux están listas. La versión de Windows con
> ventana `.exe` está **en desarrollo**; la CLI de Windows (`tl.ps1`) ya está
> disponible más abajo.

## Comandos

| Comando | Qué hace |
|---|---|
| `na` | Preajusto: bloquea toda Latinoamérica (`eze`, `gru`, `lim`, `scl`, `msp1`) |
| `sa` | Preajusto: bloquea solo Brazil (`gru`) |
| `off` | Apaga del todo: quita reglas y desactiva el arranque automático |
| `on` | Enciende con la selección guardada y reactiva el arranque |
| `status` | Muestra si está encendido, el modo y los PoP bloqueados |
| `list` | Lista relays con ciudad/país, región y estado |
| `block <pop\|región> ...` | Bloquea relays o regiones concretas y aplica |
| `unblock <pop\|región> ...` | Desbloquea relays o regiones y aplica |
| `allow <pop\|región> ...` | Bloquea todo salvo lo indicado |
| `reset` | Quita todos los bloqueos (todas las regiones disponibles) |
| `gui` | Abre la interfaz gráfica (por ahora solo Linux) |

Ejemplos: `tl block gru scl`, `tl unblock sa`, `tl allow na`.
Alias de región: `na`, `nae`, `naw`, `sa`, `eu`, `euw`, `eue`, `asia`, `apac`,
`india`, `jp`, `kr`, `oce`, `me`, `af`.

## Linux (`tl` + `gui.py`)

Requisitos: `regionlock`, `nftables`, `systemd`, `polkit`, `iputils`. Para la
GUI: Python 3 con `PyGObject` (GTK 3).

Instalar `regionlock` desde AUR:

```bash
paru -S regionlock      # o: yay -S regionlock
```

Desde el código fuente:

```bash
git clone https://github.com/gegnep/regionlock.git
cd regionlock
make
sudo make install PREFIX=/usr
sudo systemctl daemon-reload
```

Instalar este interruptor:

```bash
git clone https://github.com/boiilingLotus/deadlock-region-toggle.git
cd deadlock-region-toggle
install -m755 tl gui.py ~/.local/bin/     # ~/.local/bin debe estar en el PATH
```

GUI (solo Linux):

```bash
tl gui
```

La ventana tiene dos secciones, **[activado]** (servidores donde se puede jugar)
y **[desactivado]** (bloqueados), en ese orden. Cada fila muestra `✓`/`✗`, una
casilla de selección y `<bandera> | Ciudad (País)`. Se pueden marcar varias
filas y usar los cuatro botones: **activar todo**, **activar seleccionados**,
**desactivar todo** (con aviso de confirmación) y **desactivar seleccionados**.
Los cambios se aplican mediante el cuadro gráfico de polkit, sin pedir la
contraseña también en la terminal.

Al arrancar, `regionlock.service` recupera la selección guardada; `tl off`
desactiva eso. No actives `regionlock-refresh.timer`: podría reaplicar el bloqueo
mientras alguien juega en Latinoamérica.

Para desinstalar:

```bash
tl off
sudo pacman -Rns regionlock
rm ~/.local/bin/tl ~/.local/bin/gui.py
```

## Windows 10/11 (script `tl.ps1`)

Requisitos: PowerShell 5.1 o superior, permisos de administrador (el script se
eleva solo mediante UAC) y acceso a internet para descargar la lista de Valve.

1. Descarga `tl.ps1` de este repo.
2. Abre PowerShell en la carpeta donde se guardó.
3. Ejecuta cualquiera de los comandos, por ejemplo:

```powershell
.\tl.ps1 na          # bloquea toda Latinoamérica
.\tl.ps1 off         # quita todas las reglas
.\tl.ps1 block gru   # bloquea solo São Paulo
.\tl.ps1 list        # muestra códigos, descripciones y regiones
.\tl.ps1 status      # estado actual
```

Si la política de ejecución bloquea el script, usa:

```powershell
powershell -ExecutionPolicy Bypass -File .\tl.ps1 na
```

Las reglas se crean en el grupo `TL-Deadlock` de Windows Defender Firewall y
**persisten tras reiniciar**. Si se lanza sin permisos de administrador, el script
se relanza solo y muestra el aviso de UAC. `tl.ps1 off` quita las reglas y su
estado guardado.

> Nota: el backend de Windows no fue probado en una PC real con Windows por
> quien escribió estas líneas. Ejecuta `.\tl.ps1 status` y revisa el grupo
> `TL-Deadlock` en el firewall antes de confiar en él.

## Limitaciones

- Afecta también a CS2 y Dota 2: usan los mismos relays.
- ExitLag, NoPing y las VPN pueden sortear las reglas del firewall.
- Valve cambia las IPs: vuelve a ejecutar el comando cada cierto tiempo.
- Dejar muy pocas regiones abiertas puede alargar la cola.

## Licencia

GPL-3.0. Véase `LICENSE`.
