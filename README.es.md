# Interruptor de región para Deadlock

Otro idioma: [English](README.md)

Herramienta pequeña para elegir en qué región jugar **Deadlock** (Valve, app 1422450).
Bloquea las IPs de los *relays* de Steam Datagram Relay (SDR) en el firewall del
sistema. No modifica el juego, Steam ni los archivos de configuración.

> Aviso: no está afiliado con Valve. Bloquear relays **inclina** el
> emparejamiento, no lo garantiza: SDR puede seguir enrutando una partida por un
> relay que quedó abierto. Úsalo bajo tu responsabilidad.

## Modos

| Comando | Cuándo | Qué bloquea | Qué queda disponible |
|---|---|---|---|
| `na` | Juego en solitario / se quiere Norteamérica | Toda Latinoamérica: Buenos Aires (`eze`), São Paulo (`gru`), Lima (`lim`), Santiago (`scl`) | Norteamérica y el resto del mundo |
| `sa` | Duo con alguien de Latinoamérica | Solo Brazil: São Paulo (`gru`) | Argentina, Perú, Chile, Norteamérica y el resto |
| `status` | En cualquier momento | — | Muestra el modo aplicado |

## Linux (script `tl`)

Requisitos: no hace falta Python; sí `regionlock`, `nftables`, `systemd`,
`polkit` e `iputils`.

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
install -m755 tl ~/.local/bin/tl     # ~/.local/bin debe estar en el PATH
```

Uso:

```bash
tl na        # bloquea toda Latinoamérica
tl sa        # bloquea solo Brazil
tl status    # estado actual
```

Al iniciar la PC, `regionlock.service` vuelve a aplicar el modo `na` por defecto.
No actives `regionlock-refresh.timer`: podría reaplicar el bloqueo mientras
alguien está jugando en Latinoamérica.

Para desinstalar:

```bash
regionlock teardown
sudo pacman -Rns regionlock
rm ~/.local/bin/tl
```

## Windows 10/11 (script `tl.ps1`)

Requisitos: PowerShell 5.1 o superior, permisos de administrador (el script se
eleva solo mediante UAC) y acceso a internet para descargar la lista de Valve.

1. Descarga `tl.ps1` de este repo.
2. Abre PowerShell en la carpeta donde se guardó.
3. Ejecuta:

```powershell
.\tl.ps1 na        # bloquea toda Latinoamérica
.\tl.ps1 sa        # bloquea solo Brazil
.\tl.ps1 status    # estado actual
```

Si la política de ejecución bloquea el script, usa:

```powershell
powershell -ExecutionPolicy Bypass -File .\tl.ps1 na
```

Las reglas se crean en el grupo `TL-Deadlock` de Windows Defender Firewall y
**persisten tras reiniciar**: el último modo elegido sigue activo. Si se lanza
sin permisos de administrador, el script se relanza solo y muestra el aviso de UAC.

Para quitar las reglas (como administrador):

```powershell
Get-NetFirewallRule -Group 'TL-Deadlock' | Remove-NetFirewallRule
```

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
