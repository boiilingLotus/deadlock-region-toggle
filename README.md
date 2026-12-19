# Deadlock Region Toggle

Other language: [Español](README.es.md)

Small tool to choose which region you play **Deadlock** in (Valve, app 1422450).
It blocks Steam Datagram Relay (SDR) relay IPs in the system firewall. It does not
modify the game, Steam, or your config files.

> Notice: not affiliated with Valve. Blocking relays is a **strong nudge**, not a
> guarantee — SDR may still route a match through a relay you left open. Use at
> your own risk.

## Modes

| Command | When | What it blocks | What stays available |
|---|---|---|---|
| `na` | Playing solo / want North America | All Latin America: Buenos Aires (`eze`), São Paulo (`gru`), Lima (`lim`), Santiago (`scl`) | North America and the rest of the world |
| `sa` | Duo with someone in Latin America | Only Brazil: São Paulo (`gru`) | Argentina, Peru, Chile, North America and the rest |
| `status` | Any time | — | Shows the applied mode |

## Linux (`tl` script)

Requirements: no Python needed; `regionlock`, `nftables`, `systemd`, `polkit`
and `iputils` are needed.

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
tl na        # block all Latin America
tl sa        # block only Brazil
tl status    # current state
```

At boot, `regionlock.service` restores mode `na` by default. Do **not** enable
`regionlock-refresh.timer`: it could reapply the block while someone is playing
in Latin America.

Uninstall:

```bash
regionlock teardown
sudo pacman -Rns regionlock
rm ~/.local/bin/tl
```

## Windows 10/11 (`tl.ps1` script)

Requirements: PowerShell 5.1+, administrator rights (the script self-elevates
through UAC), and internet access to fetch Valve's relay list.

1. Download `tl.ps1` from this repo.
2. Open PowerShell in the folder where you saved it.
3. Run:

```powershell
.\tl.ps1 na        # block all Latin America
.\tl.ps1 sa        # block only Brazil
.\tl.ps1 status    # current state
```

If the execution policy blocks the script, use:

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
