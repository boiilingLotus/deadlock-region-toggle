# Deadlock Region Toggle

Other language: [Español](README.es.md)

Small tool to choose which region you play **Deadlock** in (Valve, app 1422450).
It blocks Steam Datagram Relay (SDR) relay IPs in the system firewall. It does not
modify the game, Steam, or your config files.

> Notice: not affiliated with Valve. Blocking relays is a **strong nudge**, not a
> guarantee — SDR may still route a match through a relay you left open. Restart
> Deadlock (or Steam) after changing modes if the old region persists. Use at
> your own risk.

> Status: the Linux GUI and CLI are ready. A standalone Windows `.exe` GUI is
> **in progress**; the Windows CLI (`tl.ps1`) is already available below.

## Commands

| Command | What it does |
|---|---|
| `na` | Preset: block all Latin America (`eze`, `gru`, `lim`, `scl`, `msp1`) |
| `sa` | Preset: block only Brazil (`gru`) |
| `off` | Turn everything off: remove rules and disable boot persistence |
| `on` | Turn back on with the saved selection and re-enable boot persistence |
| `status` | Show current state |
| `list` | List relays with city/country, region and blocked state |
| `block <pop\|region> ...` | Block specific relays or a whole region and apply |
| `unblock <pop\|region> ...` | Unblock specific relays or a region and apply |
| `allow <pop\|region> ...` | Block everything except the given relays or region |
| `reset` | Remove all blocks (all regions available) |
| `gui` | Open the Linux graphical interface |

Examples: `tl block gru scl`, `tl unblock sa`, `tl allow na`.
Region aliases: `na`, `nae`, `naw`, `sa`, `eu`, `euw`, `eue`, `asia`, `apac`,
`india`, `jp`, `kr`, `oce`, `me`, `af`.

## Linux (`tl` + `gui.py`)

Requirements: `regionlock`, `nftables`, `systemd`, `polkit`, `iputils`. For the
GUI: Python 3 with `PyGObject` (GTK 3).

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
install -m755 tl gui.py ~/.local/bin/     # ~/.local/bin must be in your PATH
```

GUI (Linux only):

```bash
tl gui
```

The window has two sections, `[activado]` (relays you can play on) and
`[desactivado]` (blocked relays), in that order. Each row shows a ✓/✗ state
mark, a selection checkbox and `<flag> | City (Country)`. Select any number of
rows and use the four buttons: **activar todo** (activate all),
**activar seleccionados** (activate selected), **desactivar todo** (deactivate
all, with a confirmation warning) and **desactivar seleccionados** (deactivate
selected). Privileged changes go through polkit's graphical prompt, with no
second password request in the terminal.

At boot, `regionlock.service` restores the saved selection by default; `tl off`
disables that. Do **not** enable `regionlock-refresh.timer`: it could reapply the
block while someone is playing in Latin America.

Uninstall:

```bash
tl off
sudo pacman -Rns regionlock
rm ~/.local/bin/tl ~/.local/bin/gui.py
```

## Windows 10/11 (`tl.ps1` script)

Requirements: PowerShell 5.1+, administrator rights (the script self-elevates
through UAC), and internet access to fetch Valve's relay list.

1. Download `tl.ps1` from this repo.
2. Open PowerShell in the folder where you saved it.
3. Run any of the commands above, e.g.:

```powershell
.\tl.ps1 na          # block all Latin America
.\tl.ps1 off         # remove all rules
.\tl.ps1 block gru   # block only Sao Paulo
.\tl.ps1 list        # show relay codes, descriptions and regions
.\tl.ps1 status      # current state
```

If the execution policy blocks the script, use:

```powershell
powershell -ExecutionPolicy Bypass -File .\tl.ps1 na
```

Rules are created in the `TL-Deadlock` group of Windows Defender Firewall and
**survive a reboot**. If launched without admin rights, the script relaunches
itself and shows a UAC prompt. `tl.ps1 off` removes the rules and its saved
state.

> Note: the Windows backend was not tested on a real Windows PC by the author.
> Run `.\tl.ps1 status` and check the `TL-Deadlock` group in the firewall before
> trusting it.

## Limitations

- Also affects CS2 and Dota 2; they use the same relays.
- ExitLag, NoPing and VPNs may bypass firewall rules.
- Valve changes relay IPs: re-run the command from time to time.
- Leaving too few regions open can increase queue times.

## License

GPL-3.0. See `LICENSE`.
