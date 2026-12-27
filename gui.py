#!/usr/bin/env python3
"""GTK interface for regionlock (Deadlock region toggle), Linux only."""

import json
import os
import subprocess
import sys

import gi

gi.require_version("Gtk", "3.0")
from gi.repository import Gtk

TL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "tl")


def run(cmd, check=True):
    return subprocess.run(cmd, capture_output=True, text=True, check=check)


def show_error(parent, text):
    dialog = Gtk.MessageDialog(
        transient_for=parent,
        modal=True,
        message_type=Gtk.MessageType.ERROR,
        buttons=Gtk.ButtonsType.OK,
        text=text,
    )
    dialog.run()
    dialog.destroy()


class RegionWindow(Gtk.Window):
    def __init__(self):
        super().__init__(title="Deadlock Region Toggle")
        self.set_default_size(560, 640)
        self.set_border_width(12)
        self.checks = {}

        root = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        self.add(root)

        toolbar = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=6)
        root.pack_start(toolbar, False, False, 0)
        for label, handler in [
            ("Aplicar", self.on_apply),
            ("Actualizar", self.on_refresh),
            ("NA", self.on_na),
            ("SA", self.on_sa),
            ("Apagar", self.on_off),
            ("Encender", self.on_on),
        ]:
            button = Gtk.Button(label=label)
            button.connect("clicked", handler)
            toolbar.pack_start(button, False, False, 0)

        self.status_label = Gtk.Label(label="")
        self.status_label.set_xalign(0)
        self.status_label.set_selectable(True)
        root.pack_start(self.status_label, False, False, 0)

        scrolled = Gtk.ScrolledWindow()
        scrolled.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
        root.pack_start(scrolled, True, True, 0)

        self.list_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4)
        scrolled.add(self.list_box)

        self.refresh()

    def clear_list(self):
        for child in self.list_box.get_children():
            self.list_box.remove(child)
        self.checks.clear()

    def refresh(self):
        try:
            pops = json.loads(run(["regionlock", "list", "--json"]).stdout)["pops"]
            status = run(["regionlock", "status"]).stdout.strip()
            enabled = (
                subprocess.run(
                    ["systemctl", "is-enabled", "regionlock.service"],
                    capture_output=True,
                    text=True,
                ).stdout.strip()
                == "enabled"
            )
        except (OSError, subprocess.CalledProcessError, ValueError, KeyError) as exc:
            show_error(self, f"No se pudo leer regionlock:\n{exc}")
            return

        self.clear_list()
        self.status_label.set_text(
            (status if status else "sin estado aplicado")
            + ("\nEncendido" if enabled else "\nApagado (arranque desactivado)")
        )

        group = None
        for pop in sorted(
            pops, key=lambda p: ((p.get("regions") or ["zz"])[0], p["desc"])
        ):
            region = (pop.get("regions") or ["sin región"])[0]
            if region != group:
                header = Gtk.Label()
                header.set_xalign(0)
                header.set_markup(f"<b>{region}</b>")
                self.list_box.pack_start(header, False, False, 4)
                group = region

            text = f"{pop['desc']}  ({pop['code']})"
            check = Gtk.CheckButton(label=text)
            check.set_active(bool(pop.get("blocked")))
            check.set_sensitive(bool(pop.get("blockable")))
            if not pop.get("blockable"):
                check.set_tooltip_text("Sin relays públicos: no se puede bloquear")
            self.list_box.pack_start(check, False, False, 0)
            self.checks[pop["code"]] = check

        self.list_box.show_all()

    def on_apply(self, _button):
        current = {
            code
            for code, check in self.checks.items()
            if check.get_sensitive() and check.get_active()
        }
        try:
            listed = json.loads(run(["regionlock", "list", "--json"]).stdout)["pops"]
            before = {
                p["code"]
                for p in listed
                if p.get("blockable") and p.get("blocked")
            }
            to_unblock = sorted(before - current)
            to_block = sorted(current - before)
            if to_unblock:
                run(["regionlock", "unblock", *to_unblock])
            if to_block:
                run(["regionlock", "block", *to_block])
            run(["regionlock", "apply", "--yes"])
        except (OSError, subprocess.CalledProcessError, ValueError, KeyError) as exc:
            show_error(self, f"No se pudo aplicar:\n{exc}")
        self.refresh()

    def on_refresh(self, _button):
        self.refresh()

    def tl_command(self, command):
        try:
            result = run([TL, command], check=False)
            if result.returncode != 0:
                show_error(self, result.stderr.strip() or result.stdout.strip())
        except OSError as exc:
            show_error(self, str(exc))
        self.refresh()

    def on_na(self, _button):
        self.tl_command("na")

    def on_sa(self, _button):
        self.tl_command("sa")

    def on_off(self, _button):
        self.tl_command("off")

    def on_on(self, _button):
        self.tl_command("on")


def main():
    window = RegionWindow()
    window.connect("destroy", Gtk.main_quit)
    window.show_all()
    Gtk.main()


if __name__ == "__main__":
    main()
