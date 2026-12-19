# Deadlock Region Toggle / Interruptor de región para Deadlock

Herramienta pequeña para elegir en qué región juegas **Deadlock** (Valve, app 1422450).
Funciona bloqueando las IPs de los *relays* de Steam Datagram Relay (SDR) en el
firewall del sistema. No modifica el juego, Steam ni tus archivos de configuración.

Small tool to choose which region you play **Deadlock** in (Valve, app 1422450).
It works by blocking Steam Datagram Relay (SDR) relay IPs in the system firewall.
It does not modify the game, Steam, or your config files.

> Aviso / Notice: no está afiliado con Valve. Bloquear relays **inclina** el
> emparejamiento, no lo garantiza. SDR puede enrutarte por otro relay. Úsalo bajo
> tu responsabilidad. / Not affiliated with Valve. Blocking relays is a **strong
> nudge**, not a guarantee; SDR may still route you through another relay. Use at
> your own risk.

---

## Español

### Modos

| Comando | Cuándo |Qué bloquea | Qué queda disponible |
|---|---|---|---|
| `na` | Juegas sola / quieres Norteamérica | Toda Latinoamérica: Buenos Aires (`eze`), São Paulo (`gru`), Lima (`lim`), Santiago (`scl`) | Norteamérica y el resto del mundo |
| `sa` | Juegas en duo con alguien de LatAm | Solo Brazil: São Paulo (`gru`) | Argentina, Perú, Chile, Norteamérica y el resto |
| `status` | En cualquier momento | — | Muestra el modo aplicado |

### Linux (script `tl`)

Requisitos: Python no hace falta; sí `regionlock`, `nftables`, `systemd`, `polkit` e `iputils`.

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

Instalar este toggle:

```bash
git clone https://github.com/boiilingLotus/deadlock-region-toggle.git
cd deadlock-region-toggle
install -m755 tl ~/.local/bin/tl     # ~/.local/bin debe estar en tu PATH
```

Uso:

```bash
tl na        # bloquea toda LatAm
tl sa        # bloquea solo Brazil
tl status    # estado actual
```

Al iniciar la PC, `regionlock.service` vuelve a aplicar el modo `na` por defecto.
No actives `regionlock-refresh.timer`: podría reaplicar el bloqueo mientras tu
amigo está jugando.

Para desinstalar:

```bash
regionlock teardown
sudo pacman -Rns regionlock
rm ~/.local/bin/tl
```

### Windows 10/11 (script `tl.ps1`)

Requisitos: PowerShell 5.1 o newer, permisos de administrador (el script eleva
solo con UAC) y acceso a internet para descargar la lista de Valve.

1. Descarga `tl.ps1` de este repo.
2. Abre PowerShell en la carpeta donde lo guardaste.
3. Ejecuta:

```powershell
.\tl.ps1 na        # bloquea toda LatAm
.\tl.ps1 sa        # bloquea solo Brazil
.\tl.ps1 status    # estado actual
```

Si tu política de ejecución bloquea el script, usa:

```powershell
powershell -ExecutionPolicy Bypass -File .\tl.ps1 na
```

Las reglas se crean en el grupo `TL-Deadlock` de Windows Defender Firewall y
**persisten después de reiniciar**: el último modo elegido sigue activo. Si el
script se lanza sin administrador, se relanza solo y aparece el aviso de UAC.

Para quitar las reglas (como administrador):

```powershell
Get-NetFirewallRule -Group 'TL-Deadlock' | Remove-NetFirewallRule
```

> Nota: el backend de Windows no fue probado en una PC real por quien escribe
> estas líneas. Ejecuta `.\tl.ps1 status` y revisa el grupo `TL-Deadlock` en el
> firewall antes de confiar en él.

### Limitaciones

- Afecta también a CS2 y Dota 2, que usan los mismos relays.
- ExitLag, NoPing y VPN pueden sortear las reglas del firewall.
- Valve cambia las IPs: vuelve a ejecutar el comando cada cierto tiempo.
- Dejar muy pocas regiones abiertas puede alargar la cola.

---

## English

### Modes

| Command | When | What it blocks | What stays available |
|---|---|---|---|
| `na` | Playing solo / want North America | All Latin America: Buenos Aires (`eze`), São Paulo (`gru`), Lima (`lim`), Santiago (`scl`) | North America and the rest of the world |
| `sa` | Duo with someone in LatAm | Only Brazil: São Paulo (`gru`) | Argentina, Peru, Chile, North America and the rest |
| `status` | Any time | — | Shows the applied mode |

### Linux (`tl` script)

Requirements: no Python needed; you do need `regionlock`, `nftables`, `systemd`,
`polkit` and `iputils`.

Install `regionlock` from the AUR:

```bash
paru -S regionlock      # or: yay -S regionlock
```

Or from source:

```bash
git clone https://github.com/gegnep/regionlock.git
cd regionlock
make
sudo make install PREFIX=/usr
sudo systemctl daemon-reload
```

Install this toggle:

```bash
git clone https://github.com/boiilingLotus/deadlock-region-toggle.git
cd deadlock-region-toggle
install -m755 tl ~/.local/bin/tl     # ~/.local/bin must be in your PATH
```

Usage:

```bash
tl na        # block all LatAm
tl sa        # block only Brazil
tl status    # current state
```

On boot, `regionlock.service` restores mode `na` by default. Do **not** enable
`regionlock-refresh.timer`: it could reapply the block while your friend is playing.

Uninstall:

```bash
regionlock teardown
sudo pacman -Rns regionlock
rm ~/.local/bin/tl
```

### Windows 10/11 (`tl.ps1` script)

Requirements: PowerShell 5.1+, administrator rights (the script self-elevates via
UAC), and internet access to fetch Valve's relay list.

1. Download `tl.ps1` from this repo.
2. Open PowerShell in the folder where you saved it.
3. Run:

```powershell
.\tl.ps1 na        # block all LatAm
.\tl.ps1 sa        # block only Brazil
.\tl.ps1 status    # current state
```

If your execution policy blocks the script, use:

```powershell
powershell -ExecutionPolicy Bypass -File .\tl.ps1 na
```

Rules are created in the `TL-Deadlock` group of Windows Defender Firewall and
**survive a reboot**: the last mode stays active. If launched without admin
rights, the script relaunches itself and shows a UAC prompt.

To remove the rules (as administrator):

```powershell
Get-NetFirewallRule -Group 'TL-Deadlock' | Remove-NetFirewallRule
```

> Note: the Windows backend was not tested on a real PC by the author. Run
> `.\tl.ps1 status` and check the `TL-Deadlock` group in the firewall before
> trusting it.

### Limitations

- Also affects CS2 and Dota 2; they use the same relays.
- ExitLag, NoPing and VPNs may bypass firewall rules.
- Valve changes relay IPs: re-run the command from time to time.
- Leaving too few regions open can increase queue times.

---

## License / Licencia

GPL-3.0. See `LICENSE`. / GPL-3.0. Véase `LICENSE`.
