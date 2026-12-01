#!/usr/bin/env python3
"""Checks the risky pure logic of steamos-manager-stub.py without D-Bus.

The module imports dbus/gi at load time, so stub them first. Only constants,
validation helpers and request_switch are exercised; the D-Bus classes are
defined but never instantiated.
"""
import importlib.util
import sys
import types

sys.dont_write_bytecode = True
from pathlib import Path
from unittest.mock import patch

# --- minimum dbus/gi stubs -------------------------------------------------
dbus = types.ModuleType("dbus")
dbus.PROPERTIES_IFACE = "org.freedesktop.DBus.Properties"
service = types.ModuleType("dbus.service")


def decorator(*args, **kwargs):
    return lambda func: func


service.method = decorator
service.signal = decorator
service.Object = object
service.BusName = object
dbus.service = service

exceptions = types.ModuleType("dbus.exceptions")
exceptions.DBusException = Exception
dbus.exceptions = exceptions

mainloop = types.ModuleType("dbus.mainloop")
glib = types.ModuleType("dbus.mainloop.glib")
dbus.mainloop = mainloop
mainloop.glib = glib


class Value:
    def __init__(self, value=None, *args, **kwargs):
        self.value = value


for name in (
    "String", "Int32", "UInt32", "Array", "Dictionary", "Struct",
    "ObjectPath", "Boolean", "Byte", "Int16", "UInt16", "Int64", "UInt64",
    "Double", "Signature",
):
    setattr(dbus, name, Value)

for name, module in (
    ("dbus", dbus),
    ("dbus.service", service),
    ("dbus.exceptions", exceptions),
    ("dbus.mainloop", mainloop),
    ("dbus.mainloop.glib", glib),
):
    sys.modules[name] = module

gi = types.ModuleType("gi")
repository = types.ModuleType("gi.repository")
repository.GLib = object
gi.repository = repository
sys.modules["gi"] = gi
sys.modules["gi.repository"] = repository

# --- load the real module --------------------------------------------------
path = Path(__file__).resolve().parent.parent / "system/services/steam-session/steamos-manager-stub.py"
spec = importlib.util.spec_from_file_location("steamos_manager_stub", path)
stub = importlib.util.module_from_spec(spec)
spec.loader.exec_module(stub)


def check(condition, message):
    if not condition:
        raise SystemExit(f"FAIL: {message}")


# Charge limit bounds: 10..100, both ends included.
for level in (10, 55, 100):
    check(stub.valid_charge_limit(level), f"{level} should be a valid charge limit")
for level in (0, 9, 101, 1000):
    check(not stub.valid_charge_limit(level), f"{level} should be rejected")

# SteamOS names <-> power-profiles-daemon names.
check(stub.PPD_TO_STEAMOS["power-saver"] == "low-power", "power-saver mapping")
check(stub.PPD_TO_STEAMOS["balanced"] == "balanced", "balanced mapping")
check(stub.PPD_TO_STEAMOS["performance"] == "performance", "performance mapping")
check(stub.STEAMOS_TO_PPD["low-power"] == "power-saver", "low-power reverse mapping")

# An unknown switch target must not start a unit; a known one must.
with patch.object(stub.subprocess, "Popen") as popen:
    stub.request_switch("bogus")
    popen.assert_not_called()
    stub.request_switch("desktop")
    popen.assert_called_once()
    argv = popen.call_args.args[0]
    expected = [
        stub.SYSTEMCTL,
        "--no-block",
        "start",
        "steamos-session-select@desktop.service",
    ]
    check(argv == expected, f"request_switch argv: {argv!r}")

print("steamos-manager-stub test OK")
