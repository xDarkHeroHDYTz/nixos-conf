#!/usr/bin/env python3
"""Minimal com.steampowered.SteamOSManager1 D-Bus stub.

Provides:
- SessionManagement1: session switching (Gaming <-> Desktop)
- PerformanceProfile1: power profiles (low-power, balanced, performance)
- Manager2: device info
- RemoteInterface1: remote interfaces (empty)

Introspection XML matches the official SteamOS Manager spec so Steam
discovers the interfaces and properties.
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
MANAGER_IFACE = "com.steampowered.SteamOSManager1.Manager"
MANAGER2_IFACE = "com.steampowered.SteamOSManager1.Manager2"
REMOTE_IFACE = "com.steampowered.SteamOSManager1.RemoteInterface1"
BATTERY_IFACE = "com.steampowered.SteamOSManager1.BatteryChargeLimit1"
TDP_IFACE = "com.steampowered.SteamOSManager1.TdpLimit1"
GPU_PERF_IFACE = "com.steampowered.SteamOSManager1.GpuPerformanceLevel1"
GPU_POWER_IFACE = "com.steampowered.SteamOSManager1.GpuPowerProfile1"
CPU_BOOST_IFACE = "com.steampowered.SteamOSManager1.CpuBoost1"
FAN_IFACE = "com.steampowered.SteamOSManager1.FanControl1"
LOW_POWER_IFACE = "com.steampowered.SteamOSManager1.LowPowerMode1"
AUDIO_IFACE = "com.steampowered.SteamOSManager1.Audio1"
WIFI_BACKEND_IFACE = "com.steampowered.SteamOSManager1.WifiBackend1"
WIFI_POWER_IFACE = "com.steampowered.SteamOSManager1.WifiPowerManagement1"
CPU_SCALING_IFACE = "com.steampowered.SteamOSManager1.CpuScaling1"
CPU_SCHEDULER_IFACE = "com.steampowered.SteamOSManager1.CpuScheduler1"
STORAGE_IFACE = "com.steampowered.SteamOSManager1.Storage1"
SCREEN_READER_IFACE = "com.steampowered.SteamOSManager1.ScreenReader1"
FACTORY_RESET_IFACE = "com.steampowered.SteamOSManager1.FactoryReset1"
UPDATE_BIOS_IFACE = "com.steampowered.SteamOSManager1.UpdateBios1"
UPDATE_DOCK_IFACE = "com.steampowered.SteamOSManager1.UpdateDock1"
INTROSPECT_IFACE = "org.freedesktop.DBus.Introspectable"
OM_IFACE = "org.freedesktop.DBus.ObjectManager"
ROOT_PATH = "/"

# Steam discovers features through GDBusObjectManagerClient, not plain Introspect.
# These are the interfaces it needs to see for the power-profile UI.
MANAGED_INTERFACES = (
    SM_IFACE,
    PP_IFACE,
    MANAGER2_IFACE,
    REMOTE_IFACE,
)

OBJECT_MANAGER_XML = """<!DOCTYPE node PUBLIC "-//freedesktop//DTD D-BUS Object Introspection 1.0//EN"
"http://www.freedesktop.org/standards/dbus/1.0/introspect.dtd">
<node name="/">
  <interface name="org.freedesktop.DBus.ObjectManager">
    <method name="GetManagedObjects"><arg name="objects_and_interfaces" type="a{oa{sa{sv}}}" direction="out"/></method>
    <signal name="InterfacesAdded"><arg name="object_path" type="o"/><arg name="interfaces_and_properties" type="a{sa{sv}}"/></signal>
    <signal name="InterfacesRemoved"><arg name="object_path" type="o"/><arg name="interfaces" type="as"/></signal>
  </interface>
</node>"""

# Host-specific values substituted at build time
DESKTOP_SESSIONS = ["@desktopSession@"]
DEVICE_MODEL = ("@deviceModel@", "@deviceVariant@")

SYSTEMCTL = shutil.which("systemctl") or "/run/current-system/sw/bin/systemctl"

# PPD uses "power-saver", SteamOS spec uses "low-power"
PPD_TO_STEAMOS = {"power-saver": "low-power", "balanced": "balanced", "performance": "performance"}
STEAMOS_TO_PPD = {v: k for k, v in PPD_TO_STEAMOS.items()}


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
    """Query available profiles from power-profiles-daemon, map to SteamOS names."""
    SERVICE_NAME = "net.hadess.PowerProfiles"
    OBJECT_PATH = "/net/hadess/PowerProfiles"
    try:
        bus = dbus.SystemBus()
        proxy = bus.get_object(SERVICE_NAME, OBJECT_PATH)
        props = dbus.Interface(proxy, "org.freedesktop.DBus.Properties")
        profiles_data = props.Get("net.hadess.PowerProfiles", "Profiles")
        profiles = []
        for profile in profiles_data:
            if isinstance(profile, dict) and "Profile" in profile:
                ppd_name = profile["Profile"]
            elif isinstance(profile, str):
                ppd_name = profile
            else:
                continue
            steam_name = PPD_TO_STEAMOS.get(ppd_name, ppd_name)
            profiles.append(steam_name)
        return profiles
    except Exception as e:
        log(f"failed to get power profiles: {e}")
        return []


def get_active_profile():
    """Get current active profile from power-profiles-daemon, map to SteamOS name."""
    SERVICE_NAME = "net.hadess.PowerProfiles"
    OBJECT_PATH = "/net/hadess/PowerProfiles"
    try:
        bus = dbus.SystemBus()
        proxy = bus.get_object(SERVICE_NAME, OBJECT_PATH)
        props = dbus.Interface(proxy, "org.freedesktop.DBus.Properties")
        ppd_name = props.Get("net.hadess.PowerProfiles", "ActiveProfile")
        return PPD_TO_STEAMOS.get(str(ppd_name), str(ppd_name))
    except Exception as e:
        log(f"failed to get active profile: {e}")
        return "balanced"


def set_active_profile(steam_name):
    """Set active profile via power-profiles-daemon (accepts SteamOS name)."""
    ppd_name = STEAMOS_TO_PPD.get(steam_name, steam_name)
    SERVICE_NAME = "net.hadess.PowerProfiles"
    OBJECT_PATH = "/net/hadess/PowerProfiles"
    try:
        bus = dbus.SystemBus()
        proxy = bus.get_object(SERVICE_NAME, OBJECT_PATH)
        props = dbus.Interface(proxy, "org.freedesktop.DBus.Properties")
        # Requires org.freedesktop.UPower.PowerProfiles.switch-profile polkit action
        props.Set(SERVICE_NAME, "ActiveProfile", dbus.String(ppd_name))
        log(f"set active power profile to {steam_name} (ppd: {ppd_name})")
        return True
    except Exception as e:
        log(f"failed to set power profile: {e}")
        return False


# Introspection XML matching the official SteamOS Manager spec for our interfaces
INTROSPECTION_XML = """<!DOCTYPE node PUBLIC "-//freedesktop//DTD D-BUS Object Introspection 1.0//EN"
"http://www.freedesktop.org/standards/dbus/1.0/introspect.dtd">
<node name="/">
  <interface name="org.freedesktop.DBus.Properties">
    <method name="Get"><arg name="interface" type="s" direction="in"/><arg name="name" type="s" direction="in"/><arg name="value" type="v" direction="out"/></method>
    <method name="GetAll"><arg name="interface" type="s" direction="in"/><arg name="props" type="a{sv}" direction="out"/></method>
    <method name="Set"><arg name="interface" type="s" direction="in"/><arg name="name" type="s" direction="in"/><arg name="value" type="v" direction="in"/></method>
    <signal name="PropertiesChanged"><arg name="interface" type="s"/><arg name="changed_properties" type="a{sv}"/><arg name="invalidated_properties" type="as"/></signal>
  </interface>
  <interface name="org.freedesktop.DBus.Introspectable">
    <method name="Introspect"><arg name="xml" type="s" direction="out"/></method>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.SessionManagement1">
    <method name="SwitchToDesktopMode"/>
    <method name="SwitchToGameMode"/>
    <method name="SwitchToLoginMode"><arg name="type" type="s" direction="in"/></method>
    <method name="SwitchToDesktopSession"><arg name="session" type="s" direction="in"/></method>
    <method name="ValidDesktopSessions"><arg name="sessions" type="as" direction="out"/></method>
    <method name="CleanTemporarySessions"/>
    <method name="SwitchToDesktop"/>
    <method name="SwitchToGame"/>
    <method name="SetDefaultDesktopSession"><arg name="session" type="s" direction="in"/></method>
    <method name="GetDesktopSessions"><arg name="sessions" type="as" direction="out"/></method>
    <property name="DefaultDesktopSession" type="s" access="readwrite"/>
    <property name="DefaultLoginMode" type="s" access="readwrite"/>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.PerformanceProfile1">
    <method name="GetPerformanceProfiles"><arg name="profiles" type="as" direction="out"/></method>
    <method name="SetPerformanceProfile"><arg name="profile" type="s" direction="in"/></method>
    <property name="AvailablePerformanceProfiles" type="as" access="read"/>
    <property name="PerformanceProfile" type="s" access="readwrite"/>
    <property name="SuggestedDefaultPerformanceProfile" type="s" access="read"/>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.Manager">
    <property name="Version" type="u" access="read"/>
    <property name="TdpLimitMin" type="u" access="read"/>
    <property name="WifiDebugModeState" type="u" access="read"/>
    <property name="WifiBackend" type="u" access="readwrite"/>
    <method name="SetWifiDebugMode"><arg name="mode" type="u" direction="in"/><arg name="buffer_size" type="u" direction="in"/></method>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.Manager2">
    <method name="ReloadConfig"/>
    <property name="DeviceModel" type="(ss)" access="read"/>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.RemoteInterface1">
    <property name="RemoteInterfaces" type="as" access="read"/>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.BatteryChargeLimit1">
    <property name="MaxChargeLevel" type="i" access="readwrite"/>
    <property name="SuggestedMinimumLimit" type="i" access="read"/>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.TdpLimit1">
    <property name="TdpLimit" type="u" access="readwrite"/>
    <property name="TdpLimitMin" type="u" access="read"/>
    <property name="TdpLimitMax" type="u" access="read"/>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.GpuPerformanceLevel1">
    <property name="AvailableGpuPerformanceLevels" type="as" access="read"/>
    <property name="GpuPerformanceLevel" type="s" access="readwrite"/>
    <property name="ManualGpuClock" type="u" access="readwrite"/>
    <property name="ManualGpuClockMin" type="u" access="read"/>
    <property name="ManualGpuClockMax" type="u" access="read"/>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.CpuBoost1">
    <property name="CpuBoostState" type="u" access="readwrite"/>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.FanControl1">
    <property name="FanControlState" type="u" access="readwrite"/>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.LowPowerMode1">
    <method name="EnterDownloadMode"><arg name="identifier" type="s" direction="in"/><arg name="handle" type="h" direction="out"/></method>
    <method name="ListDownloadModeHandles"><arg name="identifiers" type="a{su}" direction="out"/></method>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.Audio1">
    <property name="Mode" type="s" access="readwrite"/>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.WifiBackend1">
    <property name="WifiBackend" type="s" access="readwrite"/>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.CpuScaling1">
    <property name="AvailableCpuScalingGovernors" type="as" access="read"/>
    <property name="CpuScalingGovernor" type="s" access="readwrite"/>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.CpuScheduler1">
    <property name="AvailableCpuSchedulers" type="as" access="read"/>
    <property name="CpuScheduler" type="s" access="readwrite"/>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.GpuPowerProfile1">
    <property name="AvailableGpuPowerProfiles" type="as" access="read"/>
    <property name="GpuPowerProfile" type="s" access="readwrite"/>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.WifiPowerManagement1">
    <property name="WifiPowerManagementState" type="u" access="readwrite"/>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.Storage1">
    <method name="FormatDevice"><arg name="device" type="s" direction="in"/><arg name="label" type="s" direction="in"/><arg name="validate" type="b" direction="in"/><arg name="jobpath" type="o" direction="out"/></method>
    <method name="TrimDevices"><arg name="jobpath" type="o" direction="out"/></method>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.ScreenReader1">
    <property name="Enabled" type="b" access="readwrite"/>
    <property name="Rate" type="d" access="readwrite"/>
    <property name="Pitch" type="d" access="readwrite"/>
    <property name="Volume" type="d" access="readwrite"/>
    <property name="Mode" type="s" access="readwrite"/>
    <property name="VoiceLocales" type="as" access="read"/>
    <property name="VoiceLocale" type="s" access="readwrite"/>
    <property name="Voice" type="s" access="readwrite"/>
    <method name="GetVoices"><arg name="voices" type="as" direction="out"/></method>
    <method name="GetVoicesForLocale"><arg name="locale" type="s" direction="in"/><arg name="voices" type="as" direction="out"/></method>
    <method name="TriggerAction"><arg name="action" type="s" direction="in"/><arg name="timestamp" type="t" direction="in"/></method>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.FactoryReset1">
    <method name="PrepareFactoryReset"><arg name="kind" type="u" direction="in"/><arg name="status" type="u" direction="out"/></method>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.UpdateBios1">
    <method name="UpdateBios"><arg name="jobpath" type="o" direction="out"/></method>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.UpdateDock1">
    <method name="UpdateDock"><arg name="jobpath" type="o" direction="out"/></method>
  </interface>
</node>"""


class SteamOSManager(dbus.service.Object):
    def __init__(self, bus, bus_name, session_bus):
        super().__init__(bus, OBJECT_PATH)
        self._bus_name = bus_name
        self._session_bus = session_bus
        self._default_desktop_session = DESKTOP_SESSIONS[0]
        self._default_login_mode = "game"
        # Track last known profile to detect external changes
        self._last_performance_profile = get_active_profile()
        # Watch power-profiles-daemon for external changes (only on system bus)
        if not session_bus:
            self._setup_ppd_watcher()

    # -- Introspectable -----------------------------------------------------
    @dbus.service.method(INTROSPECT_IFACE, in_signature="", out_signature="s")
    def Introspect(self):
        return INTROSPECTION_XML

    # PropertiesChanged signal (for org.freedesktop.DBus.Properties)
    @dbus.service.signal(dbus.PROPERTIES_IFACE, signature="sa{sv}as")
    def PropertiesChanged(self, interface_name, changed_properties, invalidated_properties):
        pass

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
        if interface in (MANAGER_IFACE, ""):
            if name == "Version":
                return dbus.UInt32(9)
            if name == "TdpLimitMin":
                return dbus.UInt32(3)
            if name == "WifiDebugModeState":
                return dbus.UInt32(0)
            if name == "WifiBackend":
                return dbus.UInt32(0)
        if interface in (MANAGER2_IFACE, "") and name == "DeviceModel":
            return dbus.Struct(
                (dbus.String(DEVICE_MODEL[0]), dbus.String(DEVICE_MODEL[1])),
                signature="ss",
            )
        if interface in (REMOTE_IFACE, "") and name == "RemoteInterfaces":
            return dbus.Array([], signature="s")
        if interface in (BATTERY_IFACE, ""):
            if name == "MaxChargeLevel":
                return dbus.Int32(80)
            if name == "SuggestedMinimumLimit":
                return dbus.Int32(10)
        if interface in (TDP_IFACE, ""):
            if name == "TdpLimit":
                return dbus.UInt32(15)
            if name == "TdpLimitMin":
                return dbus.UInt32(3)
            if name == "TdpLimitMax":
                return dbus.UInt32(25)
        if interface in (GPU_PERF_IFACE, ""):
            if name == "AvailableGpuPerformanceLevels":
                return dbus.Array(["auto", "low", "medium", "high", "manual"], signature="s")
            if name == "GpuPerformanceLevel":
                return dbus.String("auto")
            if name == "ManualGpuClock":
                return dbus.UInt32(0)
            if name == "ManualGpuClockMin":
                return dbus.UInt32(0)
            if name == "ManualGpuClockMax":
                return dbus.UInt32(2800)
        if interface in (CPU_BOOST_IFACE, ""):
            if name == "CpuBoostState":
                return dbus.UInt32(1)
        if interface in (FAN_IFACE, ""):
            if name == "FanControlState":
                return dbus.UInt32(0)
        if interface in (LOW_POWER_IFACE, ""):
            # LowPowerMode1 has no properties, only methods
            pass
        if interface in (AUDIO_IFACE, ""):
            if name == "Mode":
                return dbus.String("stereo")
        if interface in (WIFI_BACKEND_IFACE, ""):
            if name == "WifiBackend":
                return dbus.String("iwd")
        if interface in (CPU_SCALING_IFACE, ""):
            if name == "AvailableCpuScalingGovernors":
                return dbus.Array(["powersave", "balanced", "performance"], signature="s")
            if name == "CpuScalingGovernor":
                return dbus.String("balanced")
        if interface in (CPU_SCHEDULER_IFACE, ""):
            if name == "AvailableCpuSchedulers":
                return dbus.Array(["none", "scx"], signature="s")
            if name == "CpuScheduler":
                return dbus.String("none")
        if interface in (GPU_POWER_IFACE, ""):
            if name == "AvailableGpuPowerProfiles":
                return dbus.Array(["balanced", "performance", "power-saver"], signature="s")
            if name == "GpuPowerProfile":
                return dbus.String("balanced")
        if interface in (WIFI_POWER_IFACE, ""):
            if name == "WifiPowerManagementState":
                return dbus.UInt32(1)
        if interface in (STORAGE_IFACE, ""):
            # No properties, only methods
            pass
        if interface in (SCREEN_READER_IFACE, ""):
            if name == "Enabled":
                return dbus.Boolean(False)
            if name == "Rate":
                return dbus.Double(50.0)
            if name == "Pitch":
                return dbus.Double(1.0)
            if name == "Volume":
                return dbus.Double(1.0)
            if name == "Mode":
                return dbus.String("focus")
            if name == "VoiceLocales":
                return dbus.Array(["en_US"], signature="s")
            if name == "VoiceLocale":
                return dbus.String("en_US")
            if name == "Voice":
                return dbus.String("default")
        if interface in (FACTORY_RESET_IFACE, ""):
            pass
        if interface in (UPDATE_BIOS_IFACE, ""):
            pass
        if interface in (UPDATE_DOCK_IFACE, ""):
            pass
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
        if interface == MANAGER_IFACE:
            return ("Version", "TdpLimitMin", "WifiDebugModeState", "WifiBackend")
        if interface == MANAGER2_IFACE:
            return ("DeviceModel",)
        if interface == REMOTE_IFACE:
            return ("RemoteInterfaces",)
        if interface == BATTERY_IFACE:
            return ("MaxChargeLevel", "SuggestedMinimumLimit")
        if interface == TDP_IFACE:
            return ("TdpLimit", "TdpLimitMin", "TdpLimitMax")
        if interface == GPU_PERF_IFACE:
            return ("AvailableGpuPerformanceLevels", "GpuPerformanceLevel", "ManualGpuClock", "ManualGpuClockMin", "ManualGpuClockMax")
        if interface == CPU_BOOST_IFACE:
            return ("CpuBoostState",)
        if interface == FAN_IFACE:
            return ("FanControlState",)
        if interface == LOW_POWER_IFACE:
            return ()
        if interface == AUDIO_IFACE:
            return ("Mode",)
        if interface == WIFI_BACKEND_IFACE:
            return ("WifiBackend",)
        if interface == CPU_SCALING_IFACE:
            return ("AvailableCpuScalingGovernors", "CpuScalingGovernor")
        if interface == CPU_SCHEDULER_IFACE:
            return ("AvailableCpuSchedulers", "CpuScheduler")
        if interface == GPU_POWER_IFACE:
            return ("AvailableGpuPowerProfiles", "GpuPowerProfile")
        if interface == WIFI_POWER_IFACE:
            return ("WifiPowerManagementState",)
        if interface == STORAGE_IFACE:
            return ()
        if interface == SCREEN_READER_IFACE:
            return ("Enabled", "Rate", "Pitch", "Volume", "Mode", "VoiceLocales", "VoiceLocale", "Voice")
        if interface == FACTORY_RESET_IFACE:
            return ()
        if interface == UPDATE_BIOS_IFACE:
            return ()
        if interface == UPDATE_DOCK_IFACE:
            return ()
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
                self._last_performance_profile = str(value)
                self.PropertiesChanged(
                    PP_IFACE,
                    {"PerformanceProfile": dbus.String(str(value))},
                    []
                )
                log(f"emitted PropertiesChanged: PerformanceProfile={value}")
                return
        # Stub writable properties for optional interfaces (read-only in this stub)
        if name in ("MaxChargeLevel", "TdpLimit", "GpuPerformanceLevel", "ManualGpuClock",
                    "CpuBoostState", "FanControlState", "WifiBackend") and interface in (MANAGER_IFACE, BATTERY_IFACE, TDP_IFACE, GPU_PERF_IFACE, CPU_BOOST_IFACE, FAN_IFACE, ""):
            log(f"stub Set({interface}.{name}) = {value} (no-op)")
            return
        raise dbus.exceptions.DBusException(
            f"Property {name} is not writable",
            name="org.freedesktop.DBus.Error.PropertyReadOnly",
        )

    # -- Manager (legacy, version gate) -------------------------------------
    @dbus.service.method(MANAGER_IFACE, in_signature="uu", out_signature="")
    def SetWifiDebugMode(self, mode, buffer_size):
        log(f"SetWifiDebugMode({mode}, {buffer_size}) - stub")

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
        # Steam may call with empty string at startup; ignore or default to balanced
        if not profile or str(profile).strip() == "":
            log("SetPerformanceProfile called with empty string, ignoring")
            return
        if set_active_profile(str(profile)):
            self._last_performance_profile = str(profile)
            self.PropertiesChanged(
                PP_IFACE,
                {"PerformanceProfile": dbus.String(str(profile))},
                []
            )
            log(f"emitted PropertiesChanged: PerformanceProfile={profile}")

    # -- Manager2 -----------------------------------------------------------
    @dbus.service.method(MANAGER2_IFACE, in_signature="", out_signature="")
    def ReloadConfig(self):
        pass

    # -- LowPowerMode1 ----------------------------------------------------
    @dbus.service.method(LOW_POWER_IFACE, in_signature="s", out_signature="h")
    def EnterDownloadMode(self, identifier):
        log(f"LowPowerMode1.EnterDownloadMode({identifier!r}) - stub")
        return dbus.UnixFd(-1)

    @dbus.service.method(LOW_POWER_IFACE, in_signature="", out_signature="a{su}")
    def ListDownloadModeHandles(self):
        return dbus.Dictionary({}, signature="su")

    # -- GpuPowerProfile1 -----------------------------------------------
    @dbus.service.method(GPU_POWER_IFACE, in_signature="", out_signature="as")
    def GetGpuPowerProfiles(self):
        return dbus.Array(["balanced", "performance", "power-saver"], signature="s")

    @dbus.service.method(GPU_POWER_IFACE, in_signature="s", out_signature="")
    def SetGpuPowerProfile(self, profile):
        log(f"GpuPowerProfile1.SetGpuPowerProfile({profile!r}) - stub")

    # -- WifiPowerManagement1 -------------------------------------------
    @dbus.service.method(WIFI_POWER_IFACE, in_signature="", out_signature="u")
    def GetWifiPowerManagementState(self):
        return dbus.UInt32(1)

    @dbus.service.method(WIFI_POWER_IFACE, in_signature="u", out_signature="")
    def SetWifiPowerManagementState(self, state):
        log(f"WifiPowerManagement1.SetWifiPowerManagementState({state!r}) - stub")

    # -- Storage1 -------------------------------------------------------
    @dbus.service.method(STORAGE_IFACE, in_signature="ssb", out_signature="o")
    def FormatDevice(self, device, label, validate):
        log(f"Storage1.FormatDevice({device!r}, {label!r}, {validate!r}) - stub")
        return dbus.ObjectPath("/com/steampowered/SteamOSManager1/FormatDevice/0")

    @dbus.service.method(STORAGE_IFACE, in_signature="", out_signature="o")
    def TrimDevices(self):
        log("Storage1.TrimDevices - stub")
        return dbus.ObjectPath("/com/steampowered/SteamOSManager1/TrimDevices/0")

    # -- FactoryReset1 --------------------------------------------------
    @dbus.service.method(FACTORY_RESET_IFACE, in_signature="u", out_signature="u")
    def PrepareFactoryReset(self, kind):
        log(f"FactoryReset1.PrepareFactoryReset({kind!r}) - stub")
        return dbus.UInt32(1)

    # -- UpdateBios1 ----------------------------------------------------
    @dbus.service.method(UPDATE_BIOS_IFACE, in_signature="", out_signature="o")
    def UpdateBios(self):
        log("UpdateBios1.UpdateBios - stub")
        return dbus.ObjectPath("/com/steampowered/SteamOSManager1/UpdateBios/0")

    # -- UpdateDock1 ----------------------------------------------------
    @dbus.service.method(UPDATE_DOCK_IFACE, in_signature="", out_signature="o")
    def UpdateDock(self):
        log("UpdateDock1.UpdateDock - stub")
        return dbus.ObjectPath("/com/steampowered/SteamOSManager1/UpdateDock/0")

    def _setup_ppd_watcher(self):
        """Watch power-profiles-daemon for external profile changes and emit PropertiesChanged."""
        try:
            bus = dbus.SystemBus()
            proxy = bus.get_object("net.hadess.PowerProfiles", "/net/hadess/PowerProfiles")
            props = dbus.Interface(proxy, "org.freedesktop.DBus.Properties")
            props.connect_to_signal("PropertiesChanged", self._on_ppd_properties_changed)
            log("PPD watcher connected")
        except Exception as e:
            log(f"failed to connect PPD watcher: {e}")

    def _on_ppd_properties_changed(self, interface, changed, invalidated):
        if "ActiveProfile" in changed:
            ppd_name = str(changed["ActiveProfile"])
            steam_name = PPD_TO_STEAMOS.get(ppd_name, ppd_name)
            if steam_name != self._last_performance_profile:
                self._last_performance_profile = steam_name
                self.PropertiesChanged(
                    PP_IFACE,
                    {"PerformanceProfile": dbus.String(steam_name)},
                    []
                )
                log(f"emitted PropertiesChanged: PerformanceProfile={steam_name}")


class SteamOSManagerObjectManager(dbus.service.Object):
    """ObjectManager at /, required by Steam's GDBusObjectManagerClient."""

    def __init__(self, bus, manager):
        super().__init__(bus, ROOT_PATH)
        self._manager = manager

    @dbus.service.method(INTROSPECT_IFACE, in_signature="", out_signature="s")
    def Introspect(self):
        return OBJECT_MANAGER_XML

    @dbus.service.method(OM_IFACE, in_signature="", out_signature="a{oa{sa{sv}}}")
    def GetManagedObjects(self):
        log("GetManagedObjects")
        interfaces = dbus.Dictionary({}, signature="sa{sv}")
        for iface in MANAGED_INTERFACES:
            props = dbus.Dictionary(
                {
                    name: self._manager._get_property(iface, name)
                    for name in self._manager._property_names(iface)
                },
                signature="sv",
            )
            interfaces[iface] = props
        return dbus.Dictionary(
            {dbus.ObjectPath(OBJECT_PATH): interfaces}, signature="oa{sa{sv}}"
        )


def main():
    session_bus = "--session" in sys.argv
    dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
    bus = dbus.SessionBus() if session_bus else dbus.SystemBus()
    bus_name = dbus.service.BusName(BUS_NAME, bus=bus)
    manager = SteamOSManager(bus, bus_name, session_bus)
    SteamOSManagerObjectManager(bus, manager)
    log(f"ready on the {'session' if session_bus else 'system'} bus")
    GLib.MainLoop().run()


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(0)