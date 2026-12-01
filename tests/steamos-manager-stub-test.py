#!/usr/bin/env python3
"""Verifica la lógica riesgosa de steamos-manager-stub.py sin D-Bus.

El módulo importa dbus/gi al cargarse, así que primero se stubean. Se prueban
constantes, helpers de validación, request_switch y el límite de carga; las
clases D-Bus se instancian sin __init__.
"""
import importlib.util
import sys
import tempfile
import types

sys.dont_write_bytecode = True
from pathlib import Path
from unittest.mock import patch

# --- stubs mínimos de dbus/gi ----------------------------------------------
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

# --- carga el módulo real --------------------------------------------------
path = Path(__file__).resolve().parent.parent / "system/services/steam-session/steamos-manager-stub.py"
spec = importlib.util.spec_from_file_location("steamos_manager_stub", path)
stub = importlib.util.module_from_spec(spec)
spec.loader.exec_module(stub)


def check(condition, message):
    if not condition:
        raise SystemExit(f"FAIL: {message}")


# Límites de carga: 10..100, ambos extremos incluidos.
for level in (10, 55, 100):
    check(stub.valid_charge_limit(level), f"{level} should be a valid charge limit")
for level in (0, 9, 101, 1000):
    check(not stub.valid_charge_limit(level), f"{level} should be rejected")

# Lectura/escritura del límite de carga con ruta temporal (sin root).
with tempfile.TemporaryDirectory() as td:
    charge = Path(td) / "charge_limit"
    charge.write_text("80")
    manager = object.__new__(stub.SteamOSManager)
    manager._session_bus = False
    with patch.object(stub, "CHARGE_LIMIT_PATH", str(charge)):
        check(
            stub.SteamOSManager.GetMaxChargeLevel(manager).value == 80,
            "GetMaxChargeLevel should read the charge limit file",
        )
        stub.SteamOSManager.SetMaxChargeLevel(manager, 60)
        check(
            charge.read_text() == "60",
            "SetMaxChargeLevel should write the charge limit file",
        )
        stub.SteamOSManager.SetMaxChargeLevel(manager, 5)
        check(
            charge.read_text() == "60",
            "SetMaxChargeLevel must not write an invalid limit",
        )
        stub.SteamOSManager.Set(
            manager, stub.BATTERY_IFACE, "MaxChargeLevel", 70
        )
        check(
            charge.read_text() == "70",
            "Properties.Set should accept MaxChargeLevel",
        )

        # La instancia de sesión delega la escritura en el bus de sistema.
        class FakeIface:
            def __init__(self):
                self.levels = []

            def SetMaxChargeLevel(self, level):
                self.levels.append(level)

        class FakeBus:
            def __init__(self, iface):
                self.iface = iface

            def get_object(self, name, path):
                return self.iface

        fake_iface = FakeIface()
        manager._session_bus = True
        with patch.object(
            stub.dbus, "SystemBus", return_value=FakeBus(fake_iface), create=True
        ), patch.object(
            stub.dbus, "Interface", side_effect=lambda obj, iface: obj, create=True
        ):
            stub.SteamOSManager.Set(
                manager, stub.BATTERY_IFACE, "MaxChargeLevel", 65
            )
        check(
            fake_iface.levels == [65],
            "session instance should forward the charge limit",
        )

# Nombres de SteamOS <-> nombres de power-profiles-daemon.
check(stub.PPD_TO_STEAMOS["power-saver"] == "low-power", "power-saver mapping")
check(stub.PPD_TO_STEAMOS["balanced"] == "balanced", "balanced mapping")
check(stub.PPD_TO_STEAMOS["performance"] == "performance", "performance mapping")
check(stub.STEAMOS_TO_PPD["low-power"] == "power-saver", "low-power reverse mapping")

# Un target desconocido no debe iniciar una unit; uno conocido sí.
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
