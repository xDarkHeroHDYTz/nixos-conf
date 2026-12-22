#!/usr/bin/env python3
"""Stub mínimo de com.steampowered.SteamOSManager1 por D-Bus.

Provee:
- SessionManagement1: cambio de sesión (Gaming <-> Desktop)
- PerformanceProfile1: perfiles de energía (low-power, balanced, performance)
- Manager2: información del dispositivo
- RemoteInterface1: interfaces remotas (vacías)

El XML de introspección lista solo las interfaces implementadas acá.
"""

import shutil
import subprocess
import sys

import dbus
import dbus.mainloop.glib
import dbus.service
from gi.repository import GLib

# IDs de acciones polkit para los métodos privilegiados de SteamOSManager
POLKIT_ACTIONS = {
    "BatteryChargeLimit1.SetMaxChargeLevel": "com.steampowered.SteamOSManager1.BatteryChargeLimit1.SetMaxChargeLevel",
    "PerformanceProfile1.SetPerformanceProfile": "com.steampowered.SteamOSManager1.PerformanceProfile1.SetPerformanceProfile",
    "Display1.SetColorProfile": "com.steampowered.SteamOSManager1.Display1.SetColorProfile",
    "Display1.SetColorTemperature": "com.steampowered.SteamOSManager1.Display1.SetColorTemperature",
}

# pkcheck corre en el mismo hilo del loop GLib: si polkit no responde, debe
# fallar cerrado en vez de congelar todos los métodos D-Bus del servicio.
POLKIT_TIMEOUT_SECONDS = 5


def check_polkit(sender, action_id, system_bus=None, dbus_iface=None):
    """Verifica si el sender de D-Bus está autorizado para la acción vía polkit.
    Devuelve True si está autorizado, False si no.
    Reutiliza system_bus y dbus_iface si se pasan (evita abrir una conexión por llamada).
    Lanza en errores inesperados (conexión D-Bus, búsqueda de PID) para exponer bugs."""
    try:
        # pkcheck --process <pid> --action-id <action> --allow-user-interaction
        bus = system_bus or dbus.SystemBus()
        proxy = bus.get_object("org.freedesktop.DBus", "/org/freedesktop/DBus")
        iface = dbus_iface or dbus.Interface(proxy, "org.freedesktop.DBus")
        pid = iface.GetConnectionUnixProcessID(sender)
        result = subprocess.run(
            ["pkcheck", "--process", str(pid), "--action-id", action_id, "--allow-user-interaction"],
            capture_output=True,
            timeout=POLKIT_TIMEOUT_SECONDS,
        )
        return result.returncode == 0
    except FileNotFoundError:
        log(f"pkcheck not found for {action_id}")
        return False
    except subprocess.TimeoutExpired:
        log(f"pkcheck timed out after {POLKIT_TIMEOUT_SECONDS}s for {action_id}")
        return False
    except dbus.exceptions.DBusException as e:
        # Error D-Bus inesperado (conexión, búsqueda de PID): relanzar para exponer el bug
        log(f"DBus error in polkit check for {action_id}: {e}")
        raise
    except Exception as e:
        # Error inesperado (KeyError en POLKIT_ACTIONS, etc.): relanzar para exponer el bug
        log(f"UNEXPECTED polkit check error for {action_id}: {e}")
        raise

BUS_NAME = "com.steampowered.SteamOSManager1"
OBJECT_PATH = "/com/steampowered/SteamOSManager1"
SM_IFACE = "com.steampowered.SteamOSManager1.SessionManagement1"
PP_IFACE = "com.steampowered.SteamOSManager1.PerformanceProfile1"
BATTERY_IFACE = "com.steampowered.SteamOSManager1.BatteryChargeLimit1"
DISPLAY_IFACE = "com.steampowered.SteamOSManager1.Display1"
MANAGER_IFACE = "com.steampowered.SteamOSManager1.Manager"
MANAGER2_IFACE = "com.steampowered.SteamOSManager1.Manager2"
REMOTE_IFACE = "com.steampowered.SteamOSManager1.RemoteInterface1"
INTROSPECT_IFACE = "org.freedesktop.DBus.Introspectable"
OM_IFACE = "org.freedesktop.DBus.ObjectManager"
ROOT_PATH = "/"

# Steam descubre features a través de GDBusObjectManagerClient, no con Introspect.
# Estas son las interfaces que necesita ver para la UI de perfiles de energía.
MANAGED_INTERFACES = (
    SM_IFACE,
    PP_IFACE,
    BATTERY_IFACE,
    DISPLAY_IFACE,
    MANAGER2_IFACE,
    REMOTE_IFACE,
)

# Ruta sysfs del límite de carga de batería (ROG Ally X)
CHARGE_LIMIT_PATH = "/sys/class/power_supply/BAT0/charge_control_end_threshold"
CHARGE_LIMIT_MIN = 10
CHARGE_LIMIT_MAX = 100


def valid_charge_limit(level):
    """Steam solo acepta un límite de carga entre 10 y 100 por ciento."""
    return CHARGE_LIMIT_MIN <= int(level) <= CHARGE_LIMIT_MAX

OBJECT_MANAGER_XML = """<!DOCTYPE node PUBLIC "-//freedesktop//DTD D-BUS Object Introspection 1.0//EN"
"http://www.freedesktop.org/standards/dbus/1.0/introspect.dtd">
<node name="/">
  <interface name="org.freedesktop.DBus.ObjectManager">
    <method name="GetManagedObjects"><arg name="objects_and_interfaces" type="a{oa{sa{sv}}}" direction="out"/></method>
    <signal name="InterfacesAdded"><arg name="object_path" type="o"/><arg name="interfaces_and_properties" type="a{sa{sv}}"/></signal>
    <signal name="InterfacesRemoved"><arg name="object_path" type="o"/><arg name="interfaces" type="as"/></signal>
  </interface>
</node>"""

# Valores del host sustituidos en build time
DESKTOP_SESSIONS = ["@desktopSession@"]
DEVICE_MODEL = ("@deviceModel@", "@deviceVariant@")

SYSTEMCTL = shutil.which("systemctl") or "/run/current-system/sw/bin/systemctl"

# PPD usa "power-saver", el spec de SteamOS usa "low-power"
PPD_TO_STEAMOS = {"power-saver": "low-power", "balanced": "balanced", "performance": "performance"}
STEAMOS_TO_PPD = {v: k for k, v in PPD_TO_STEAMOS.items()}


def log(message):
    print(f"steamos-manager-stub: {message}", flush=True)


def request_switch(target):
    """Encola el cambio de sesión vía systemd (no bloqueante)."""
    if target not in ("desktop", "gaming"):
        log(f"refusing invalid switch target {target!r}")
        return
    log(f"requesting session switch to {target}")
    unit = f"steamos-session-select@{target}.service"
    try:
        result = subprocess.run(
            [SYSTEMCTL, "--no-block", "start", unit],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
            timeout=30,
        )
    except subprocess.TimeoutExpired:
        log(f"timed out requesting session switch to {target}")
        return
    if result.returncode != 0:
        log(f"failed to request session switch to {target} (status {result.returncode})")


def get_power_profiles(bus=None):
    """Consulta los perfiles disponibles en power-profiles-daemon y los mapea a nombres de SteamOS."""
    SERVICE_NAME = "net.hadess.PowerProfiles"
    OBJECT_PATH = "/net/hadess/PowerProfiles"
    try:
        if bus is None:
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


def get_active_profile(bus=None):
    """Obtiene el perfil activo de power-profiles-daemon y lo mapea a nombre de SteamOS."""
    SERVICE_NAME = "net.hadess.PowerProfiles"
    OBJECT_PATH = "/net/hadess/PowerProfiles"
    try:
        if bus is None:
            bus = dbus.SystemBus()
        proxy = bus.get_object(SERVICE_NAME, OBJECT_PATH)
        props = dbus.Interface(proxy, "org.freedesktop.DBus.Properties")
        ppd_name = props.Get("net.hadess.PowerProfiles", "ActiveProfile")
        return PPD_TO_STEAMOS.get(str(ppd_name), str(ppd_name))
    except Exception as e:
        log(f"failed to get active profile: {e}")
        return "balanced"


def set_active_profile(steam_name, bus=None):
    """Fija el perfil activo vía power-profiles-daemon (acepta nombre de SteamOS)."""
    ppd_name = STEAMOS_TO_PPD.get(steam_name, steam_name)
    SERVICE_NAME = "net.hadess.PowerProfiles"
    OBJECT_PATH = "/net/hadess/PowerProfiles"
    try:
        if bus is None:
            bus = dbus.SystemBus()
        proxy = bus.get_object(SERVICE_NAME, OBJECT_PATH)
        props = dbus.Interface(proxy, "org.freedesktop.DBus.Properties")
        # Requiere la acción polkit org.freedesktop.UPower.PowerProfiles.switch-profile
        props.Set(SERVICE_NAME, "ActiveProfile", dbus.String(ppd_name))
        log(f"set active power profile to {steam_name} (ppd: {ppd_name})")
        return True
    except Exception as e:
        log(f"failed to set power profile: {e}")
        return False


# XML de introspección que coincide con el spec oficial de SteamOS Manager para nuestras interfaces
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
  <interface name="com.steampowered.SteamOSManager1.BatteryChargeLimit1">
    <method name="GetMaxChargeLevel"><arg name="level" type="i" direction="out"/></method>
    <method name="SetMaxChargeLevel"><arg name="level" type="i" direction="in"/></method>
    <property name="MaxChargeLevel" type="i" access="readwrite"/>
    <property name="SuggestedMinimumLimit" type="i" access="read"/>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.Display1">
    <method name="GetColorProfiles"><arg name="profiles" type="as" direction="out"/></method>
    <method name="GetColorProfile"><arg name="profile" type="s" direction="out"/></method>
    <method name="SetColorProfile"><arg name="profile" type="s" direction="in"/></method>
    <method name="GetColorTemperature"><arg name="temperature" type="i" direction="out"/></method>
    <method name="SetColorTemperature"><arg name="temperature" type="i" direction="in"/></method>
    <property name="AvailableColorProfiles" type="as" access="read"/>
    <property name="ColorProfile" type="s" access="readwrite"/>
    <property name="ColorTemperature" type="i" access="readwrite"/>
    <property name="ColorTemperatureMin" type="i" access="read"/>
    <property name="ColorTemperatureMax" type="i" access="read"/>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.Manager">
    <property name="Version" type="u" access="read"/>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.Manager2">
    <method name="ReloadConfig"/>
    <property name="DeviceModel" type="(ss)" access="read"/>
  </interface>
  <interface name="com.steampowered.SteamOSManager1.RemoteInterface1">
    <property name="RemoteInterfaces" type="as" access="read"/>
  </interface>
</node>"""


class SteamOSManager(dbus.service.Object):
    def __init__(self, bus, bus_name, session_bus):
        super().__init__(bus, OBJECT_PATH)
        self._bus_name = bus_name
        # La instancia de sesión no puede escribir sysfs: deriva esas llamadas
        # al servicio del bus de sistema, que corre como root.
        self._session_bus = session_bus
        self._default_desktop_session = DESKTOP_SESSIONS[0]
        self._default_login_mode = "game"
        # Una sola conexión al bus de sistema para PPD y los chequeos de polkit.
        self._system_bus = dbus.SystemBus()
        # Registra el último perfil conocido para detectar cambios externos
        self._last_performance_profile = get_active_profile(self._system_bus)
        # Vigila power-profiles-daemon por cambios externos en ambos buses:
        # Steam habla con la instancia de sesión y necesita el signal ahí.
        self._setup_ppd_watcher()
        proxy = self._system_bus.get_object("org.freedesktop.DBus", "/org/freedesktop/DBus")
        self._dbus_iface = dbus.Interface(proxy, "org.freedesktop.DBus")

    def _authorized(self, sender, action_id):
        """La instancia de sesión no es privilegiada: la de sistema autoriza la
        llamada reenviada. Chequear acá con el sender del bus de sesión sería
        consultar el PID equivocado en el bus de sistema."""
        return self._session_bus or check_polkit(
            sender, action_id, self._system_bus, self._dbus_iface
        )

    # -- Introspección ------------------------------------------------------
    @dbus.service.method(INTROSPECT_IFACE, in_signature="", out_signature="s")
    def Introspect(self):
        return INTROSPECTION_XML

    # Señal PropertiesChanged (para org.freedesktop.DBus.Properties)
    @dbus.service.signal(dbus.PROPERTIES_IFACE, signature="sa{sv}as")
    def PropertiesChanged(self, interface_name, changed_properties, invalidated_properties):
        pass

    # -- propiedades --------------------------------------------------------
    def _get_property(self, interface, name):
        if interface in (SM_IFACE, ""):
            if name == "DefaultDesktopSession":
                return dbus.String(self._default_desktop_session)
            if name == "DefaultLoginMode":
                return dbus.String(self._default_login_mode)
        if interface in (PP_IFACE, ""):
            if name == "AvailablePerformanceProfiles":
                profiles = get_power_profiles(self._system_bus)
                return dbus.Array(profiles, signature="s")
            if name == "PerformanceProfile":
                return dbus.String(get_active_profile(self._system_bus))
            if name == "SuggestedDefaultPerformanceProfile":
                return dbus.String("balanced")
        if interface in (BATTERY_IFACE, ""):
            if name == "MaxChargeLevel":
                return self.GetMaxChargeLevel()
            if name == "SuggestedMinimumLimit":
                return self.GetSuggestedMinimumLimit()
        if interface in (DISPLAY_IFACE, ""):
            if name == "AvailableColorProfiles":
                return dbus.Array(["default", "night"], signature="s")
            if name == "ColorProfile":
                return dbus.String(getattr(self, "_color_profile", "default"))
            if name == "ColorTemperature":
                return dbus.Int32(getattr(self, "_color_temperature", 4000))
            if name == "ColorTemperatureMin":
                return dbus.Int32(1000)
            if name == "ColorTemperatureMax":
                return dbus.Int32(10000)
        if interface in (MANAGER_IFACE, ""):
            if name == "Version":
                return dbus.UInt32(9)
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
        if interface == BATTERY_IFACE:
            return ("MaxChargeLevel", "SuggestedMinimumLimit")
        if interface == DISPLAY_IFACE:
            return (
                "AvailableColorProfiles",
                "ColorProfile",
                "ColorTemperature",
                "ColorTemperatureMin",
                "ColorTemperatureMax",
            )
        if interface == MANAGER_IFACE:
            return ("Version",)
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

    def _all_properties(self, interface):
        props = {}
        for name in self._property_names(interface):
            try:
                props[name] = self._get_property(interface, name)
            except dbus.exceptions.DBusException as e:
                log(f"skipping property {interface}.{name}: {e}")
        return props

    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature="s", out_signature="a{sv}")
    def GetAll(self, interface):
        log(f"GetAll({interface})")
        return dbus.Dictionary(self._all_properties(interface), signature="sv")

    def _set_default_desktop_session(self, session):
        session = str(session)
        if session not in DESKTOP_SESSIONS:
            log(f"invalid default desktop session {session!r}, ignoring")
            return
        self._default_desktop_session = session
        log(f"DefaultDesktopSession set to {session}")
        self.PropertiesChanged(
            SM_IFACE,
            {"DefaultDesktopSession": dbus.String(session)},
            []
        )

    def _set_default_login_mode(self, mode):
        mode = str(mode)
        if mode not in ("game", "desktop"):
            log(f"invalid default login mode {mode!r}, ignoring")
            return
        self._default_login_mode = mode
        log(f"DefaultLoginMode set to {mode}")
        self.PropertiesChanged(
            SM_IFACE,
            {"DefaultLoginMode": dbus.String(mode)},
            []
        )

    @dbus.service.method(dbus.PROPERTIES_IFACE, in_signature="ssv", out_signature="", sender_keyword="sender")
    def Set(self, interface, name, value, sender=None):
        log(f"Set({interface or '*'}, {name})")
        if name == "DefaultDesktopSession" and interface in (SM_IFACE, ""):
            self._set_default_desktop_session(value)
            return
        if name == "DefaultLoginMode" and interface in (SM_IFACE, ""):
            self._set_default_login_mode(value)
            return
        if name == "PerformanceProfile" and interface in (PP_IFACE, ""):
            self.SetPerformanceProfile(str(value), sender)
            return
        if name == "MaxChargeLevel" and interface in (BATTERY_IFACE, ""):
            self.SetMaxChargeLevel(int(value), sender)
            return
        if name == "ColorProfile" and interface in (DISPLAY_IFACE, ""):
            self.SetColorProfile(str(value), sender)
            return
        if name == "ColorTemperature" and interface in (DISPLAY_IFACE, ""):
            self.SetColorTemperature(int(value), sender)
            return
        raise dbus.exceptions.DBusException(
            f"Property {name} is not writable",
            name="org.freedesktop.DBus.Error.PropertyReadOnly",
        )

    # -- SessionManagement1 (gestión de sesión) -----------------------------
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

    # Nombres legacy
    @dbus.service.method(SM_IFACE, in_signature="", out_signature="")
    def SwitchToDesktop(self):
        request_switch("desktop")

    @dbus.service.method(SM_IFACE, in_signature="", out_signature="")
    def SwitchToGame(self):
        request_switch("gaming")

    @dbus.service.method(SM_IFACE, in_signature="s", out_signature="")
    def SetDefaultDesktopSession(self, session):
        log(f"SetDefaultDesktopSession({session!r})")
        self._set_default_desktop_session(session)

    @dbus.service.method(SM_IFACE, in_signature="", out_signature="as")
    def GetDesktopSessions(self):
        return dbus.Array(DESKTOP_SESSIONS, signature="s")

    # -- PerformanceProfile1 (perfiles de energía) --------------------------
    @dbus.service.method(PP_IFACE, in_signature="", out_signature="as")
    def GetPerformanceProfiles(self):
        return dbus.Array(get_power_profiles(self._system_bus), signature="s")

    @dbus.service.method(PP_IFACE, in_signature="s", out_signature="", sender_keyword="sender")
    def SetPerformanceProfile(self, profile, sender=None):
        if not self._authorized(sender, POLKIT_ACTIONS["PerformanceProfile1.SetPerformanceProfile"]):
            raise dbus.exceptions.DBusException(
                "Not authorized to set performance profile",
                name="org.freedesktop.DBus.Error.AccessDenied",
            )
        log(f"SetPerformanceProfile({profile!r})")
        # Steam puede llamar con string vacío al arrancar; ignorar o usar balanced
        if not profile or str(profile).strip() == "":
            log("SetPerformanceProfile called with empty string, ignoring")
            return
        if set_active_profile(str(profile), self._system_bus):
            self._last_performance_profile = str(profile)
            self.PropertiesChanged(
                PP_IFACE,
                {"PerformanceProfile": dbus.String(str(profile))},
                []
            )
            log(f"emitted PropertiesChanged: PerformanceProfile={profile}")

    # -- BatteryChargeLimit1 (límite de carga) ------------------------------
    @dbus.service.method(BATTERY_IFACE, in_signature="", out_signature="i")
    def GetMaxChargeLevel(self):
        try:
            with open(CHARGE_LIMIT_PATH, "r") as f:
                return dbus.Int32(int(f.read().strip()))
        except Exception as e:
            log(f"failed to read charge limit: {e}")
            raise dbus.exceptions.DBusException(
                f"failed to read charge limit: {e}",
                name="org.freedesktop.DBus.Error.Failed",
            )

    @dbus.service.method(BATTERY_IFACE, in_signature="i", out_signature="", sender_keyword="sender")
    def SetMaxChargeLevel(self, level, sender=None):
        if not self._authorized(sender, POLKIT_ACTIONS["BatteryChargeLimit1.SetMaxChargeLevel"]):
            raise dbus.exceptions.DBusException(
                "Not authorized to set charge limit",
                name="org.freedesktop.DBus.Error.AccessDenied",
            )
        level = int(level)
        if not valid_charge_limit(level):
            log(f"invalid charge limit {level}, ignoring")
            return
        if self._session_bus:
            self._forward_charge_limit(level)
            return
        try:
            with open(CHARGE_LIMIT_PATH, "w") as f:
                f.write(str(level))
        except Exception as e:
            log(f"failed to set charge limit: {e}")
            raise dbus.exceptions.DBusException(
                f"failed to set charge limit: {e}",
                name="org.freedesktop.DBus.Error.Failed",
            )
        log(f"set charge limit to {level}%")
        self.PropertiesChanged(
            BATTERY_IFACE,
            {"MaxChargeLevel": dbus.Int32(level)},
            []
        )

    def _forward_charge_limit(self, level):
        """La instancia de sesión delega en la de sistema, que corre como root."""
        try:
            bus = dbus.SystemBus()
            proxy = bus.get_object(BUS_NAME, OBJECT_PATH)
            dbus.Interface(proxy, BATTERY_IFACE).SetMaxChargeLevel(level)
        except Exception as e:
            log(f"failed to forward charge limit: {e}")
            raise dbus.exceptions.DBusException(
                f"failed to forward charge limit: {e}",
                name="org.freedesktop.DBus.Error.Failed",
            )
        log(f"forwarded charge limit {level}% to the system bus")
        self.PropertiesChanged(
            BATTERY_IFACE,
            {"MaxChargeLevel": dbus.Int32(level)},
            []
        )

    @dbus.service.method(BATTERY_IFACE, in_signature="", out_signature="i")
    def GetSuggestedMinimumLimit(self):
        return dbus.Int32(CHARGE_LIMIT_MIN)

    # -- Display1 (modo nocturno / perfiles de color) -----------------------
    @dbus.service.method(DISPLAY_IFACE, in_signature="", out_signature="as")
    def GetColorProfiles(self):
        return dbus.Array(["default", "night"], signature="s")

    @dbus.service.method(DISPLAY_IFACE, in_signature="", out_signature="s")
    def GetColorProfile(self):
        # Usa "default" si no hay modo nocturno activo
        return dbus.String(getattr(self, "_color_profile", "default"))

    @dbus.service.method(DISPLAY_IFACE, in_signature="s", out_signature="", sender_keyword="sender")
    def SetColorProfile(self, profile, sender=None):
        if not self._authorized(sender, POLKIT_ACTIONS["Display1.SetColorProfile"]):
            raise dbus.exceptions.DBusException(
                "Not authorized to set color profile",
                name="org.freedesktop.DBus.Error.AccessDenied",
            )
        log(f"SetColorProfile({profile!r})")
        if profile not in ("default", "night"):
            log(f"unknown color profile {profile!r}, ignoring")
            return
        # El shader lo genera night-mode-bridge a partir del atom de Steam;
        # acá solo se mantiene el estado que Steam consulta por D-Bus.
        self._color_profile = str(profile)
        log(f"color profile set to {profile}")
        self.PropertiesChanged(
            DISPLAY_IFACE,
            {"ColorProfile": dbus.String(profile)},
            []
        )

    @dbus.service.method(DISPLAY_IFACE, in_signature="", out_signature="i")
    def GetColorTemperature(self):
        return dbus.Int32(getattr(self, "_color_temperature", 4000))

    @dbus.service.method(DISPLAY_IFACE, in_signature="i", out_signature="", sender_keyword="sender")
    def SetColorTemperature(self, temperature, sender=None):
        if not self._authorized(sender, POLKIT_ACTIONS["Display1.SetColorTemperature"]):
            raise dbus.exceptions.DBusException(
                "Not authorized to set color temperature",
                name="org.freedesktop.DBus.Error.AccessDenied",
            )
        temperature = int(temperature)
        if temperature < 1000 or temperature > 10000:
            log(f"invalid color temperature {temperature}, ignoring")
            return
        self._color_temperature = temperature
        log(f"color temperature set to {temperature}K")
        self.PropertiesChanged(
            DISPLAY_IFACE,
            {"ColorTemperature": dbus.Int32(temperature)},
            []
        )

    @dbus.service.method(DISPLAY_IFACE, in_signature="", out_signature="i")
    def GetColorTemperatureMin(self):
        return dbus.Int32(1000)

    @dbus.service.method(DISPLAY_IFACE, in_signature="", out_signature="i")
    def GetColorTemperatureMax(self):
        return dbus.Int32(10000)

    # -- Manager2 (gestor) --------------------------------------------------
    @dbus.service.method(MANAGER2_IFACE, in_signature="", out_signature="")
    def ReloadConfig(self):
        pass  # No-op: la config es estática en build time

    def _setup_ppd_watcher(self):
        """Vigila power-profiles-daemon por cambios externos y emite PropertiesChanged."""
        try:
            proxy = self._system_bus.get_object("net.hadess.PowerProfiles", "/net/hadess/PowerProfiles")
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
    """ObjectManager en /, requerido por el GDBusObjectManagerClient de Steam."""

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
                self._manager._all_properties(iface),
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