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
dbus.Interface = lambda obj, iface: obj
service = types.ModuleType("dbus.service")

subprocess = types.ModuleType("subprocess")

class PopenMock:
    def __init__(self, *args, **kwargs):
        self.args = args
        self.kwargs = kwargs
        self.returncode = 0
    def __enter__(self):
        return self
    def __exit__(self, *args):
        pass
    def wait(self):
        return self.returncode
    def communicate(self):
        return (b"", b"")

def run_mock(*args, **kwargs):
    return types.SimpleNamespace(returncode=0)

class CalledProcessError(Exception):
    def __init__(self, returncode, cmd):
        self.returncode = returncode
        self.cmd = cmd

class TimeoutExpired(Exception):
    pass

subprocess.Popen = PopenMock
subprocess.run = run_mock
subprocess.DEVNULL = -1
subprocess.PIPE = -1
subprocess.CalledProcessError = CalledProcessError
subprocess.TimeoutExpired = TimeoutExpired

sys.modules["subprocess"] = subprocess


def decorator(*args, **kwargs):
    return lambda func: func


service.method = decorator
service.signal = decorator
service.Object = object
service.BusName = object
dbus.service = service

class DBusException(Exception):
    def __init__(self, message="", name=None):
        super().__init__(message)
        self.name = name


exceptions = types.ModuleType("dbus.exceptions")
exceptions.DBusException = DBusException
dbus.exceptions = exceptions

mainloop = types.ModuleType("dbus.mainloop")
glib = types.ModuleType("dbus.mainloop.glib")
dbus.mainloop = mainloop
mainloop.glib = glib


class Value:
    def __init__(self, value=None, *args, **kwargs):
        self.value = value


class Dictionary(dict):
    def __init__(self, value=None, *args, **kwargs):
        super().__init__(value or {})


for name in (
    "String", "Int32", "UInt32", "Array", "Struct",
    "ObjectPath", "Boolean", "Byte", "Int16", "UInt16", "Int64", "UInt64",
    "Double", "Signature",
):
    setattr(dbus, name, Value)
dbus.Dictionary = Dictionary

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

class FakeDBus:
    def __init__(self, pid=1234):
        self.pid = pid

    def get_object(self, name, path):
        return self

    def GetConnectionUnixProcessID(self, sender):
        return self.pid


class FakeSystemBus:
    def __init__(self, pid=1234):
        self._dbus = FakeDBus(pid)

    def get_object(self, name, path):
        return self._dbus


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
    manager._system_bus = FakeSystemBus()
    manager._dbus_iface = FakeDBus()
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

        # Steam mueve el slider con Properties.Set: el sender debe llegar a polkit.
        seen_senders = []

        class SenderDBus(FakeDBus):
            def GetConnectionUnixProcessID(self, sender):
                seen_senders.append(sender)
                return self.pid

        manager._dbus_iface = SenderDBus()
        stub.SteamOSManager.Set(
            manager, stub.BATTERY_IFACE, "MaxChargeLevel", 70, sender=":1.42"
        )
        check(
            seen_senders == [":1.42"],
            "Properties.Set should pass its sender to the polkit check",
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

        # Un fallo de escritura no debe emitir PropertiesChanged.
        signals = []
        manager._session_bus = False
        manager.PropertiesChanged = lambda *args: signals.append(args)
        missing = str(Path(td) / "missing" / "charge_limit")
        with patch.object(stub, "CHARGE_LIMIT_PATH", missing):
            try:
                stub.SteamOSManager.SetMaxChargeLevel(manager, 70)
            except stub.dbus.exceptions.DBusException:
                pass
            else:
                check(False, "write failure should raise")
        check(signals == [], "write failure must not emit PropertiesChanged")

        # Un fallo de lectura no debe inventar un 100%.
        with patch.object(stub, "CHARGE_LIMIT_PATH", missing):
            try:
                stub.SteamOSManager.GetMaxChargeLevel(manager)
            except stub.dbus.exceptions.DBusException:
                pass
            else:
                check(False, "read failure should raise")

        # Una propiedad ilegible no debe romper GetAll ni GetManagedObjects.
        manager._default_desktop_session = stub.DESKTOP_SESSIONS[0]
        manager._default_login_mode = "game"
        with patch.object(stub, "CHARGE_LIMIT_PATH", missing):
            props = manager._all_properties(stub.BATTERY_IFACE)
            check(
                "MaxChargeLevel" not in props,
                "GetAll should omit a property that cannot be read",
            )
            check(
                "SuggestedMinimumLimit" in props,
                "GetAll should keep the other battery properties",
            )
            all_props = stub.SteamOSManager.GetAll(manager, stub.BATTERY_IFACE)
            check(
                "MaxChargeLevel" not in all_props
                and "SuggestedMinimumLimit" in all_props,
                "Properties.GetAll should not fail on one unreadable property",
            )
            om = object.__new__(stub.SteamOSManagerObjectManager)
            om._manager = manager
            objects = stub.SteamOSManagerObjectManager.GetManagedObjects(om)
            interfaces = next(iter(objects.values()))
            check(
                stub.SM_IFACE in interfaces and stub.DISPLAY_IFACE in interfaces,
                "GetManagedObjects should keep all other interfaces",
            )
            check(
                "MaxChargeLevel" not in interfaces[stub.BATTERY_IFACE]
                and "SuggestedMinimumLimit" in interfaces[stub.BATTERY_IFACE],
                "GetManagedObjects should keep the readable battery property",
            )

        # Un fallo al reenviar tampoco debe emitir PropertiesChanged.
        class FailingIface:
            def SetMaxChargeLevel(self, level):
                raise RuntimeError("system bus down")

        manager._session_bus = True
        signals.clear()
        with patch.object(
            stub.dbus, "SystemBus", return_value=FakeBus(FailingIface()), create=True
        ), patch.object(
            stub.dbus, "Interface", side_effect=lambda obj, iface: obj, create=True
        ):
            try:
                stub.SteamOSManager.SetMaxChargeLevel(manager, 65)
            except stub.dbus.exceptions.DBusException:
                pass
            else:
                check(False, "forward failure should raise")
        check(signals == [], "forward failure must not emit PropertiesChanged")

        # El reenvío exitoso emite una sola señal.
        signals.clear()
        with patch.object(
            stub.dbus, "SystemBus", return_value=FakeBus(FakeIface()), create=True
        ), patch.object(
            stub.dbus, "Interface", side_effect=lambda obj, iface: obj, create=True
        ):
            stub.SteamOSManager.SetMaxChargeLevel(manager, 65)
        check(
            len(signals) == 1,
            "successful forward should emit exactly one PropertiesChanged",
        )

# La instancia de sesión no es privilegiada: no debe chequear polkit (el bus de
# sistema resolvería el sender del bus de sesión a otro PID).
manager._session_bus = True
check(
    manager._authorized(None, "test.action") is True,
    "session instance must not run the system-bus polkit check",
)

# Properties.Set debe aceptar las propiedades de color que anuncia la interfaz.
manager._session_bus = True
signals.clear()
stub.SteamOSManager.Set(manager, stub.DISPLAY_IFACE, "ColorProfile", "night")
check(
    manager._color_profile == "night",
    "Properties.Set should accept ColorProfile",
)
check(
    any(args[1].get("ColorProfile") is not None for args in signals),
    "ColorProfile Set should emit PropertiesChanged",
)
signals.clear()
stub.SteamOSManager.Set(manager, stub.DISPLAY_IFACE, "ColorTemperature", 4200)
check(
    manager._color_temperature == 4200,
    "Properties.Set should accept ColorTemperature",
)
stub.SteamOSManager.Set(manager, stub.DISPLAY_IFACE, "ColorTemperature", 999)
check(
    manager._color_temperature == 4200,
    "out-of-range ColorTemperature must be ignored",
)

# DefaultDesktopSession/DefaultLoginMode validan y emiten PropertiesChanged.
signals.clear()
manager._default_desktop_session = stub.DESKTOP_SESSIONS[0]
stub.SteamOSManager.Set(manager, stub.SM_IFACE, "DefaultDesktopSession", "bogus")
check(
    manager._default_desktop_session == stub.DESKTOP_SESSIONS[0],
    "invalid DefaultDesktopSession must be ignored",
)
check(signals == [], "invalid DefaultDesktopSession must not emit a signal")
stub.SteamOSManager.Set(manager, stub.SM_IFACE, "DefaultDesktopSession", stub.DESKTOP_SESSIONS[0])
check(
    len(signals) == 1 and "DefaultDesktopSession" in signals[0][1],
    "valid DefaultDesktopSession should emit PropertiesChanged",
)
signals.clear()
stub.SteamOSManager.SetDefaultDesktopSession(manager, "bogus")
check(
    manager._default_desktop_session == stub.DESKTOP_SESSIONS[0],
    "SetDefaultDesktopSession must reject invalid sessions",
)
check(signals == [], "invalid SetDefaultDesktopSession must not emit a signal")
manager._default_login_mode = "game"
stub.SteamOSManager.Set(manager, stub.SM_IFACE, "DefaultLoginMode", "bogus")
check(manager._default_login_mode == "game", "invalid DefaultLoginMode must be ignored")
check(signals == [], "invalid DefaultLoginMode must not emit a signal")
stub.SteamOSManager.Set(manager, stub.SM_IFACE, "DefaultLoginMode", "desktop")
check(manager._default_login_mode == "desktop", "valid DefaultLoginMode should be stored")
check(
    len(signals) == 1 and "DefaultLoginMode" in signals[0][1],
    "valid DefaultLoginMode should emit PropertiesChanged",
)

# Properties.Set PerformanceProfile debe pasar por polkit igual que el método.
manager._session_bus = False
with patch.object(manager, "_authorized", return_value=False) as auth:
    try:
        stub.SteamOSManager.Set(
            manager, stub.PP_IFACE, "PerformanceProfile", "performance",
            sender=":1.9",
        )
    except stub.dbus.exceptions.DBusException as exc:
        check(
            exc.name == "org.freedesktop.DBus.Error.AccessDenied",
            "PerformanceProfile Set should use the AccessDenied D-Bus error name",
        )
    else:
        check(False, "PerformanceProfile Set should deny")
check(
    auth.call_args.args
    == (":1.9", stub.POLKIT_ACTIONS["PerformanceProfile1.SetPerformanceProfile"]),
    "PerformanceProfile Set should pass its sender to polkit",
)

with patch.object(manager, "_authorized", return_value=True), patch.object(
    stub, "set_active_profile", return_value=True
) as set_profile:
    stub.SteamOSManager.Set(
        manager, stub.PP_IFACE, "PerformanceProfile", "performance", sender=":1.9"
    )
    set_profile.assert_called_once_with("performance", manager._system_bus)
manager._session_bus = True

# Los otros métodos privilegiados deben denegar con el nombre D-Bus estándar.
manager._session_bus = False
with patch.object(manager, "_authorized", return_value=False):
    for label, call in (
        (
            "charge limit",
            lambda: stub.SteamOSManager.SetMaxChargeLevel(manager, 70, sender=":1.9"),
        ),
        (
            "color profile",
            lambda: stub.SteamOSManager.SetColorProfile(manager, "night", sender=":1.9"),
        ),
        (
            "color temperature",
            lambda: stub.SteamOSManager.SetColorTemperature(manager, 4000, sender=":1.9"),
        ),
    ):
        try:
            call()
        except stub.dbus.exceptions.DBusException as exc:
            check(
                exc.name == "org.freedesktop.DBus.Error.AccessDenied"
                and "AccessDenied:" not in str(exc),
                f"{label} denial should use the AccessDenied D-Bus error name",
            )
        else:
            check(False, f"{label} should deny")
manager._session_bus = True

# get_active_profile debe reutilizar el bus recibido, sin abrir otra conexión.
class PPDBus:
    def get_object(self, name, path):
        return self

    def Get(self, service, name):
        return "performance"

with patch.object(
    stub.dbus, "SystemBus", side_effect=AssertionError("new bus"), create=True
):
    check(
        stub.get_active_profile(PPDBus()) == "performance",
        "get_active_profile should reuse the passed bus",
    )

# Nombres de SteamOS <-> nombres de power-profiles-daemon.
check(stub.PPD_TO_STEAMOS["power-saver"] == "low-power", "power-saver mapping")
check(stub.PPD_TO_STEAMOS["balanced"] == "balanced", "balanced mapping")
check(stub.PPD_TO_STEAMOS["performance"] == "performance", "performance mapping")
check(stub.STEAMOS_TO_PPD["low-power"] == "power-saver", "low-power reverse mapping")

# Un target desconocido no debe iniciar una unit; uno conocido sí.
with patch.object(stub.subprocess, "run") as run:
    run.return_value = types.SimpleNamespace(returncode=0)
    stub.request_switch("bogus")
    run.assert_not_called()
    stub.request_switch("desktop")
    run.assert_called_once()
    argv = run.call_args.args[0]
    expected = [
        stub.SYSTEMCTL,
        "--no-block",
        "start",
        "steamos-session-select@desktop.service",
    ]
    check(argv == expected, f"request_switch argv: {argv!r}")
    check(run.call_args.kwargs.get("check") is False, "request_switch should not raise")

# Si systemctl se cuelga o falla, request_switch no debe propagar la excepción.
with patch.object(
    stub.subprocess,
    "run",
    side_effect=stub.subprocess.TimeoutExpired([], 30),
):
    stub.request_switch("desktop")
with patch.object(
    stub.subprocess,
    "run",
    return_value=types.SimpleNamespace(returncode=1),
):
    stub.request_switch("gaming")

stub.subprocess.run = lambda *a, **k: types.SimpleNamespace(returncode=0)
result = stub.check_polkit(":1.123", "test.action", FakeSystemBus())
check(result is True, "check_polkit should return True when pkcheck succeeds")

stub.subprocess.run = lambda *a, **k: types.SimpleNamespace(returncode=1)
result = stub.check_polkit(":1.123", "test.action", FakeSystemBus())
check(result is False, "check_polkit should return False when pkcheck fails")

# pkcheck no debe bloquear el loop principal indefinidamente: si vence el
# timeout, se deniega la autorización en vez de colgar el servicio.
timeout_kwargs = []
def capture_timeout(*args, **kwargs):
    timeout_kwargs.append(kwargs)
    return types.SimpleNamespace(returncode=0)

stub.subprocess.run = capture_timeout
stub.check_polkit(":1.123", "test.action", FakeSystemBus())
check(
    timeout_kwargs and timeout_kwargs[0].get("timeout") == stub.POLKIT_TIMEOUT_SECONDS,
    "check_polkit should pass a timeout to pkcheck",
)

stub.subprocess.run = lambda *a, **k: (_ for _ in ()).throw(
    stub.subprocess.TimeoutExpired([], stub.POLKIT_TIMEOUT_SECONDS)
)
result = stub.check_polkit(":1.123", "test.action", FakeSystemBus())
check(result is False, "check_polkit should return False when pkcheck times out")

stub.subprocess.run = lambda *a, **k: (_ for _ in ()).throw(FileNotFoundError("pkcheck not found"))
result = stub.check_polkit(":1.123", "test.action", FakeSystemBus())
check(result is False, "check_polkit should return False when pkcheck not found")

class BrokenDBus:
    def get_object(self, name, path):
        raise dbus.exceptions.DBusException("connection failed")

try:
    stub.check_polkit(":1.123", "test.action", BrokenDBus())
    check(False, "check_polkit should raise on DBusException")
except dbus.exceptions.DBusException:
    check(True, "check_polkit raises on DBusException")

bus_used = []
class TrackingBus:
    def get_object(self, name, path):
        bus_used.append(True)
        return FakeDBus()

stub.subprocess.run = lambda *a, **k: types.SimpleNamespace(returncode=0)
stub.check_polkit(":1.123", "test.action", TrackingBus())
check(len(bus_used) == 1, "check_polkit should use passed system_bus")

iface_used = []
class TrackingIfaceBus:
    def get_object(self, name, path):
        iface_used.append(True)
        return FakeDBus()

stub.subprocess.run = lambda *a, **k: types.SimpleNamespace(returncode=0)
stub.check_polkit(":1.123", "test.action", TrackingIfaceBus(), FakeDBus())
check(len(iface_used) == 1, "check_polkit should use passed dbus_iface")

print("steamos-manager-stub test OK")
