#!/usr/bin/env python3
"""Minimal com.steampowered.SteamOSManager1 D-Bus stub.

Provides:
- SessionManagement1: session switching (Gaming <-> Desktop)
- PerformanceProfile1: power profiles (power-saver, balanced, performance)
- Manager2: device info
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
PP_IFACE = "com.steampowered.SteamOSManager1.PerformanceProfile1"
MANAGER2_IFACE = "com.steampowered.SteamOSManager1.Manager2"
REMOTE_IFACE = "com.steampowered.SteamOSManager1.RemoteInterface1"

# Host-specific values substituted at build time
DESKTOP_SESSIONS = ["@desktopSession@"]
DEVICE_MODEL = ("@deviceModel@", "@deviceVariant@")

SYSTEMCTL = shutil.which("systemctl") or "/run/current-system/sw/bin/systemctl"


def log(message):
    print(f"steamos-manager-stub: {message}", flush=True)


def request_switch(target):
    """Queue session switch via systemd (non-blocking)."""
    if target not in ("desktop", "gaming"):
        log(f"refusing invalid switch target {target!r}")
        return
    log(f"requesting session switch to {target}")
    unit = f"steamos-session-select@{target}.service"
    subprocess.Popen(
        [SYSTEMCTL, "--no-block", "start", unit],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
        close_fds=True,
    )


def get_power_profiles():
    """Query available profiles from power-profiles-daemon."""
    # power-profiles-daemon registers as net.hadess.PowerProfiles on system bus
    # It exposes a Profiles property (not a GetProfiles method)
    SERVICE_NAME = "net.hadess.PowerProfiles"
    OBJECT_PATH = "/net/hadess/PowerProfiles"
    try:
        bus = dbus.SystemBus()
        proxy = bus.get_object(SERVICE_NAME, OBJECT_PATH)
        props = dbus.Interface(proxy, "org.freedesktop.DBus.Properties")
        profiles_data = props.Get("net.hadess.PowerProfiles", "Profiles")
        # profiles_data is an array of dicts with profile info
        # Extract just the profile names
        profiles = []
        for profile in profiles_data:
            if isinstance(profile, dict) and "Profile" in profile:
                profiles.append(profile["Profile"])
            elif isinstance(profile, str):
                profiles.append(profile)
        return profiles
    except Exception as e:
        log(f"failed to get power profiles: {e}")
        return []


def get_active_profile():
    """Get current active profile from power-profiles-daemon."""
    SERVICE_NAME = "net.hadess.PowerProfiles"
    OBJECT_PATH = "/net/hadess/PowerProfiles"
    try:
        bus = dbus.SystemBus()
        proxy = bus.get_object(SERVICE_NAME, OBJECT_PATH)
        props = dbus.Interface(proxy, "org.freedesktop.DBus.Properties")
        return props.Get("net.hadess.PowerProfiles", "ActiveProfile")
    except Exception as e:
        log(f"failed to get active profile: {e}")
        return "balanced"


def set_active_profile(profile):
    """Set active profile via power-profiles-daemon (HoldProfile API)."""
    SERVICE_NAME = "net.hadess.PowerProfiles"
    OBJECT_PATH = "/net/hadess/PowerProfiles"
    try:
        bus = dbus.SystemBus()
        proxy = bus.get_object(SERVICE_NAME, OBJECT_PATH)
        iface = dbus.Interface(proxy, "net.hadess.PowerProfiles")
        # HoldProfile(profile_name, reason, uid) - use current user's uid
        import os
        iface.HoldProfile(profile, "steamos-manager", os.getuid())
        log(f"set active power profile to {profile}")
        return True
    except Exception as e:
        log(f"failed to set power profile: {e}")
        return False


class SteamOSManager(dbus.service.Object):
    def __init__(self, bus, bus_name):
        super().__init__(bus, OBJECT_PATH)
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
        if interface in (PP_IFACE, ""):
            if name == "AvailablePerformanceProfiles":
                profiles = get_power_profiles()
                return dbus.Array(profiles, signature="s")
            if name == "PerformanceProfile":
                return dbus.String(get_active_profile())
            if name == "SuggestedDefaultPerformanceProfile":
                return dbus.String("balanced")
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
        if interface == PP_IFACE:
            return (
                "AvailablePerformanceProfiles",
                "PerformanceProfile",
                "SuggestedDefaultPerformanceProfile",
            )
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
        if name == "PerformanceProfile" and interface in (PP_IFACE, ""):
            if set_active_profile(str(value)):
                return
        raise dbus.exceptions.DBusException(
            f"Property {name} is not writable",
            name="org.freedesktop.DBus.Error.PropertyReadOnly",
        )

    # -- SessionManagement1 -------------------------------------------------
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

    # Legacy names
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

    # -- PerformanceProfile1 (power profiles) -------------------------------
    @dbus.service.method(PP_IFACE, in_signature="", out_signature="as")
    def GetPerformanceProfiles(self):
        return dbus.Array(get_power_profiles(), signature="s")

    @dbus.service.method(PP_IFACE, in_signature="s", out_signature="")
    def SetPerformanceProfile(self, profile):
        log(f"SetPerformanceProfile({profile!r})")
        set_active_profile(str(profile))

    # -- Manager2 -----------------------------------------------------------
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