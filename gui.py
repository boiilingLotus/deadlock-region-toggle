#!/usr/bin/env python3
"""GTK interface for regionlock (Deadlock region toggle), Linux only."""

import json
import re
import subprocess
import threading
import urllib.request

import gi

gi.require_version("Gtk", "3.0")
from gi.repository import GLib, Gtk

FEED_URL = "https://api.steampowered.com/ISteamApps/GetSDRConfig/v1/?appid=1422450"
APPLIER = "/usr/bin/regionlock-apply"

COUNTRY_FLAGS = {
    "Argentina": "AR", "Australia": "AU", "Austria": "AT", "Brazil": "BR",
    "California": "US", "Canada": "CA", "Chile": "CL", "Colombia": "CO",
    "Ecuador": "EC", "England": "GB", "Finland": "FI", "France": "FR",
    "Georgia": "US", "Germany": "DE", "Illinois": "US", "India": "IN",
    "Italy": "IT", "Japan": "JP", "Mexico": "MX", "Netherlands": "NL",
    "Peru": "PE", "Poland": "PL", "Portugal": "PT", "South Africa": "ZA",
    "South Korea": "KR", "Spain": "ES", "Sweden": "SE", "Texas": "US",
    "UAE": "AE", "United Arab Emirates": "AE", "United Kingdom": "GB",
    "United States": "US", "Uruguay": "UY", "Venezuela": "VE",
    "Virginia": "US", "Washington": "US",
}


def flag_for(country):
    code = COUNTRY_FLAGS.get(country)
    if not code or len(code) != 2:
        return ""
    return "".join(chr(0x1F1E6 + ord(char) - 65) for char in code.upper())


def label_for(desc):
    match = re.match(r"^(.*?)\s*\(([^()]+)\)\s*$", desc)
    if not match:
        return desc
    place, country = match.group(1).strip(), match.group(2).strip()
    flag = flag_for(country)
    return f"{flag} | {place} ({country})" if flag else f"{place} ({country})"


def regionlock(*args):
    return subprocess.run(
        ["regionlock", *args], capture_output=True, text=True, check=True
    )


def apply_via_pkexec(blocked_codes, revision):
    """Apply desired blocks through regionlock's privileged applier directly.

    Calling the applier with pkexec avoids regionlock's pkttyagent, so polkit
    shows only its graphical password prompt and never asks in a terminal.
    """
    with urllib.request.urlopen(FEED_URL, timeout=20) as response:
        feed = json.load(response)

    pops = {}
    for code in sorted(blocked_codes):
        node = feed.get("pops", {}).get(code)
        if not node:
            continue
        ips = sorted({r["ipv4"] for r in node.get("relays", []) if r.get("ipv4")})
        if ips:
            pops[code] = ips

    operation = {
        "op": "replace_ruleset",
        "ops_version": 1,
        "game": "deadlock",
        "revision": revision,
        "pops": pops,
    }
    result = subprocess.run(
        ["pkexec", APPLIER],
        input=json.dumps(operation),
        capture_output=True,
        text=True,
    )
    if result.returncode == 127:
        raise RuntimeError("Autorización cancelada o fallida.")
    if result.returncode != 0:
        raise RuntimeError(result.stderr.strip() or f"pkexec salió con {result.returncode}")
    for line in reversed(result.stdout.splitlines()):
        try:
            reply = json.loads(line)
        except ValueError:
            continue
        if reply.get("result") == "refused":
            raise RuntimeError(reply.get("reason", "operación rechazada"))
        break


def show_message(parent, text, message_type=Gtk.MessageType.ERROR, buttons=Gtk.ButtonsType.OK):
    dialog = Gtk.MessageDialog(
        transient_for=parent,
        modal=True,
        message_type=message_type,
        buttons=buttons,
        text=text,
    )
    response = dialog.run()
    dialog.destroy()
    return response


class RegionWindow(Gtk.Window):
    def __init__(self):
        super().__init__(title="Deadlock Region Toggle")
        self.set_default_size(560, 640)
        self.set_border_width(12)
        self.selected = {}
        self.blocked = set()
        self.buttons = []
        self.busy = False

        root = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        self.add(root)

        toolbar = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=6)
        root.pack_start(toolbar, False, False, 0)
        for label, handler in [
            ("activar todo", self.on_activate_all),
            ("activar seleccionados", self.on_activate_selected),
            ("desactivar todo", self.on_deactivate_all),
            ("desactivar seleccionados", self.on_deactivate_selected),
        ]:
            button = Gtk.Button(label=label)
            button.connect("clicked", handler)
            self.buttons.append(button)
            toolbar.pack_start(button, False, False, 0)

        self.progress = Gtk.Label(label="")
        self.progress.set_xalign(0)
        root.pack_start(self.progress, False, False, 0)

        scrolled = Gtk.ScrolledWindow()
        scrolled.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
        root.pack_start(scrolled, True, True, 0)

        self.content = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        scrolled.add(self.content)

        self.refresh()

    def clear_content(self):
        for child in self.content.get_children():
            self.content.remove(child)
        self.selected.clear()

    def refresh(self):
        try:
            pops = json.loads(regionlock("list", "--json").stdout)["pops"]
        except (OSError, subprocess.CalledProcessError, ValueError, KeyError) as exc:
            show_message(self, f"No se pudo leer regionlock:\n{exc}")
            return

        order = sorted(
            (p for p in pops if p.get("blockable")),
            key=lambda p: p["desc"],
        )
        self.blocked = {p["code"] for p in order if p.get("blocked")}

        self.clear_content()
        for title, items in [
            ("[activado]", [p for p in order if p["code"] not in self.blocked]),
            ("[desactivado]", [p for p in order if p["code"] in self.blocked]),
        ]:
            header = Gtk.Label()
            header.set_xalign(0)
            header.set_markup(f"<b>{title}</b>")
            self.content.pack_start(header, False, False, 4)

            for pop in items:
                row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=6)
                mark = Gtk.Label(label="✓" if title == "[activado]" else "✗")
                mark.set_size_request(20, -1)
                row.pack_start(mark, False, False, 0)
                check = Gtk.CheckButton(label=label_for(pop["desc"]))
                row.pack_start(check, False, False, 0)
                self.content.pack_start(row, False, False, 0)
                self.selected[pop["code"]] = check

        self.content.show_all()

    def start_action(self, work):
        if self.busy:
            return
        self.busy = True
        for button in self.buttons:
            button.set_sensitive(False)
        self.progress.set_text("Aplicando…")

        def target():
            error = None
            try:
                work()
            except (OSError, subprocess.CalledProcessError, RuntimeError, ValueError, KeyError) as exc:
                error = (getattr(exc, "stderr", "") or str(exc)).strip()
            GLib.idle_add(self.finish_action, error)

        threading.Thread(target=target, daemon=True).start()

    def finish_action(self, error):
        self.busy = False
        for button in self.buttons:
            button.set_sensitive(True)
        self.progress.set_text("")
        if error:
            show_message(self, f"No se pudo aplicar:\n{error}")
        else:
            self.refresh()
        return False

    def apply_changes(self, to_block, to_unblock):
        def work():
            if to_unblock:
                regionlock("unblock", *sorted(to_unblock))
            if to_block:
                regionlock("block", *sorted(to_block))
            if to_block or to_unblock:
                data = json.loads(regionlock("list", "--json").stdout)
                blocked = {
                    p["code"]
                    for p in data["pops"]
                    if p.get("blockable") and p.get("blocked")
                }
                apply_via_pkexec(blocked, data["revision"])

        self.start_action(work)

    def on_activate_all(self, _button):
        self.apply_changes(set(), set(self.blocked))

    def on_deactivate_all(self, _button):
        answer = show_message(
            self,
            "¿Desactivar todos los servidores?\n"
            "No quedará ningún relay disponible y no podrás encontrar partida.",
            Gtk.MessageType.WARNING,
            Gtk.ButtonsType.OK_CANCEL,
        )
        if answer == Gtk.ResponseType.OK:
            self.apply_changes(set(self.selected), set())

    def on_activate_selected(self, _button):
        chosen = {
            code for code, check in self.selected.items() if check.get_active()
        } & self.blocked
        if not chosen:
            show_message(
                self,
                "Ningún servidor desactivado está seleccionado.",
                Gtk.MessageType.INFO,
            )
            return
        self.apply_changes(set(), chosen)

    def on_deactivate_selected(self, _button):
        chosen = {
            code for code, check in self.selected.items() if check.get_active()
        } - self.blocked
        if not chosen:
            show_message(
                self,
                "Ningún servidor activado está seleccionado.",
                Gtk.MessageType.INFO,
            )
            return
        self.apply_changes(chosen, set())


def main():
    window = RegionWindow()
    window.connect("destroy", Gtk.main_quit)
    window.show_all()
    Gtk.main()


if __name__ == "__main__":
    main()
