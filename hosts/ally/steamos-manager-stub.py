#!/usr/bin/env python3
"""Minimal com.steampowered.SteamOSManager1 D-Bus stub.

Steam's Big Picture "Switch to Desktop" button sends an internal
``SteamOSManager.SwitchToDesktop`` request to the Steam client.  The client then
calls ``com.steampowered.SteamOSManager1.SessionManagement1`` on the **system**
bus (that is what the real ``steamos-manager`` daemon provides on SteamOS).  If
that interface is missing the client falls back to running
``steamos-session-select`` -- but it only does so after the D-Bus attempt, and
on a non-SteamOS system the attempt can leave Big Picture stuck on its
"switching" screen.

This stub implements just enough of the interface to request a session switch
through the existing ``steamos-session-select@<target>.service`` unit.  It is
deliberately tiny: no hardware management, no TDP, no fan control.
"""

import shutil
import subprocess
import sys

import dbus
import dbus.mainloop.glib
import dbus.service
from gi.repository import GLib

BUS_NAME = "com.steampowered.SteamOSManager1"
OBJECT_PATH = "/com/steampowered/SteamOSManager1"
SM_IFACE = "com.steampowered.SteamOSManager1.SessionManagement1"
MANAGER2_IFACE = "com.steampowered.SteamOSManager1.Manager2"
REMOTE_IFACE = "com.steampowered.SteamOSManager1.RemoteInterface1"

# Names Steam expects for desktop sessions.  SDDM's session file is called
# "plasma.desktop", but the D-Bus API uses the short name.
DESKTOP_SESSIONS = ["plasma"]
DEVICE_MODEL = ("ROG Ally X", "RC72LA")

SYSTEMCTL = shutil.which("systemctl") or "/run/current-system/sw/bin/systemctl"


def log(message):
    print(f"steamos-manager-stub: {message}", flush=True)


def request_switch(target):
    """Ask systemd to run the privileged session switch helper.

    ``steamos-session-select@<target>.service`` records the choice, ends the
    current graphical session and restarts the display manager with autologin
    into the requested mode.  We return to the caller immediately so the D-Bus
    reply is not lost when Steam is killed as part of the switch.
    """
    if target not in ("desktop", "gaming"):
        log(f"refusing invalid switch target {target!r}")
        return
    log(f"requesting session switch to {target}")
    unit = f"steamos-session-select@{target}.service"
    # --no-block queues the job in PID 1 and returns immediately, so the job
    # survives even if the requesting user session is terminated right after.
    subprocess.Popen(
        [SYSTEMCTL, "--no-block", "start", unit],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
        close_fds=True,
    )


class SteamOSManager(dbus.service.Object):
    def __init__(self, bus, bus_name):
        super().__init__(bus, OBJECT_PATH)
        # Keep a reference: if the BusName is garbage collected, the well-known
        # name is released.
        self._bus_name = bus_name
        self._default_desktop_session = DESKTOP_SESSIONS[0]
        self._default_login_mode = "game"

    # -- properties ---------------------------------------------------------
    def _get_property(self, interface, name):
        if interface in (SM_IFACE, ""):
            if name == "DefaultDesktopSession":
                return dbus.String(self._default_desktop_session)
            if name == "DefaultLoginMode":
                return dbus.String(self._default_login_mode)
        if interface in (MANAGER2_IFACE, "") and name == "DeviceModel":
            return dbus.Struct(
                (dbus.String(DEVICE_MODEL[0]), dbus.String(DEVICE_MODEL[1])),
                signature="ss",
            )
        if interface in (REMOTE_IFACE, "") and name == "RemoteInterfaces":
            return dbus.Array([], signature="s")
        raise dbus.exceptions.DBusException(
            f"Unknown property {name} on {interface}",
            name="org.freedesktop.DBus.Error.UnknownProperty",
        )

    def _property_names(self, interface):
        if interface == SM_IFACE:
            return ("DefaultDesktopSession", "DefaultLoginMode")
        if interface == MANAGER2_IFACE:
            return ("DeviceModel",)
        if interface == REMOTE_IFACE:
            return ("RemoteInterfaces",)
        raise dbus.exceptions.DBusException(
            f"Unknown interface {interface}",
            name="org.freedesktop.DBus.Error.UnknownInterface",
        )

    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature="ss", out_signature="v")
    def Get(self, interface, name):
        log(f"Get({interface or '*'}, {name})")
        return self._get_property(interface, name)

    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature="s", out_signature="a{sv}")
    def GetAll(self, interface):
        log(f"GetAll({interface})")
        return dbus.Dictionary(
            {name: self._get_property(interface, name)
             for name in self._property_names(interface)},
            signature="sv",
        )

    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature="ssv", out_signature="")
    def Set(self, interface, name, value):
        log(f"Set({interface or '*'}, {name})")
        if name == "DefaultDesktopSession" and interface in (SM_IFACE, ""):
            self._default_desktop_session = str(value)
            log(f"DefaultDesktopSession set to {self._default_desktop_session}")
            return
        if name == "DefaultLoginMode" and interface in (SM_IFACE, ""):
            self._default_login_mode = str(value)
            log(f"DefaultLoginMode set to {self._default_login_mode}")
            return
        raise dbus.exceptions.DBusException(
            f"Property {name} is not writable",
            name="org.freedesktop.DBus.Error.PropertyReadOnly",
        )

    # -- SessionManagement1 (current interface) ----------------------------
    @dbus.service.method(SM_IFACE, in_signature="", out_signature="")
    def SwitchToDesktopMode(self):
        request_switch("desktop")

    @dbus.service.method(SM_IFACE, in_signature="", out_signature="")
    def SwitchToGameMode(self):
        request_switch("gaming")

    @dbus.service.method(SM_IFACE, in_signature="s", out_signature="")
    def SwitchToLoginMode(self, mode):
        request_switch("gaming" if str(mode) == "game" else "desktop")

    @dbus.service.method(SM_IFACE, in_signature="s", out_signature="")
    def SwitchToDesktopSession(self, session):
        log(f"SwitchToDesktopSession({session!r})")
        request_switch("desktop")

    @dbus.service.method(SM_IFACE, in_signature="", out_signature="as")
    def ValidDesktopSessions(self):
        return dbus.Array(DESKTOP_SESSIONS, signature="s")

    @dbus.service.method(SM_IFACE, in_signature="", out_signature="")
    def CleanTemporarySessions(self):
        pass

    # -- SessionManagement1 (legacy names still used by the Steam client) ---
    @dbus.service.method(SM_IFACE, in_signature="", out_signature="")
    def SwitchToDesktop(self):
        request_switch("desktop")

    @dbus.service.method(SM_IFACE, in_signature="", out_signature="")
    def SwitchToGame(self):
        request_switch("gaming")

    @dbus.service.method(SM_IFACE, in_signature="s", out_signature="")
    def SetDefaultDesktopSession(self, session):
        self._default_desktop_session = str(session)
        log(f"SetDefaultDesktopSession({session!r})")

    @dbus.service.method(SM_IFACE, in_signature="", out_signature="as")
    def GetDesktopSessions(self):
        return dbus.Array(DESKTOP_SESSIONS, signature="s")

    # -- Manager2 ----------------------------------------------------------
    @dbus.service.method(MANAGER2_IFACE, in_signature="", out_signature="")
    def ReloadConfig(self):
        pass


def main():
    session_bus = "--session" in sys.argv
    dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
    bus = dbus.SessionBus() if session_bus else dbus.SystemBus()
    bus_name = dbus.service.BusName(BUS_NAME, bus=bus)
    SteamOSManager(bus, bus_name)
    log(f"ready on the {'session' if session_bus else 'system'} bus")
    GLib.MainLoop().run()


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(0)
