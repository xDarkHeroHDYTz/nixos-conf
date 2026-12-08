// Lee GAMESCOPE_COLOR_NIGHT_MODE y controla el shader ReShade vía el
// protocolo Wayland gamescope_reshade, porque el LUT nativo de modo nocturno
// de gamescope necesita propiedades de color de plano AMD que este kernel no expone.
#include <X11/Xlib.h>
#include <X11/Xatom.h>
#include <errno.h>
#include <limits.h>
#include <math.h>
#include <pwd.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

#include <wayland-client.h>

#include "gamescope-reshade-client-protocol.h"

static struct wl_display *display;
static struct wl_registry *registry;
static struct gamescope_reshade *reshade;
static bool effect_enabled = false;

static void registry_global(void *data, struct wl_registry *reg, uint32_t name,
                            const char *interface, uint32_t version)
{
    (void)data;
    (void)version;
    if (strcmp(interface, gamescope_reshade_interface.name) == 0)
        reshade = wl_registry_bind(reg, name, &gamescope_reshade_interface, 1);
}

static void registry_global_remove(void *data, struct wl_registry *reg, uint32_t name)
{
    (void)data;
    (void)reg;
    (void)name;
}

static const struct wl_registry_listener registry_listener = {
    .global = registry_global,
    .global_remove = registry_global_remove,
};

static int wayland_connect(void)
{
    display = wl_display_connect(NULL);
    if (!display)
        return -1;

    registry = wl_display_get_registry(display);
    wl_registry_add_listener(registry, &registry_listener, NULL);
    if (wl_display_roundtrip(display) < 0)
        return -1;

    return reshade ? 0 : -1;
}

static void wayland_disconnect(void)
{
    if (reshade) {
        gamescope_reshade_destroy(reshade);
        reshade = NULL;
    }
    if (registry) {
        wl_registry_destroy(registry);
        registry = NULL;
    }
    if (display) {
        wl_display_disconnect(display);
        display = NULL;
    }
    effect_enabled = false;
}

static void set_uniform(const char *key, const void *value, size_t size)
{
    struct wl_array array;
    wl_array_init(&array);

    void *data = wl_array_add(&array, size);
    if (data)
        memcpy(data, value, size);

    gamescope_reshade_set_uniform_variable(reshade, key, &array);
    wl_array_release(&array);
}

static float read_amount(Display *dpy, Atom atom)
{
    Atom type;
    int format;
    unsigned long nitems, bytes_after;
    unsigned char *data = NULL;
    float amount = 0.0f;

    if (XGetWindowProperty(dpy, DefaultRootWindow(dpy), atom, 0, 3, False,
                           XA_CARDINAL, &type, &format, &nitems, &bytes_after,
                           &data) != Success)
        return 0.0f;

    if (data && nitems >= 1 && format == 32) {
        uint32_t bits = (uint32_t)((unsigned long *)data)[0];
        memcpy(&amount, &bits, sizeof(amount));
        if (!(amount > 0.0f) || amount > 1.0f)
            amount = 0.0f;
    }

    if (data)
        XFree(data);

    return amount;
}

static int night_temperature_for_amount(float amount)
{
    int temperature = (int)lroundf(6500.0f - 3000.0f * amount);
    temperature = ((temperature + 25) / 50) * 50;

    if (temperature < 3500)
        temperature = 3500;
    if (temperature > 6500)
        temperature = 6500;

    return temperature;
}

int main(void)
{
    Display *dpy = NULL;
    const char *home;
    char shader_path[PATH_MAX];

    while (!dpy) {
        dpy = XOpenDisplay(NULL);
        if (!dpy)
            sleep(1);
    }

    Atom atom = XInternAtom(dpy, "GAMESCOPE_COLOR_NIGHT_MODE", False);

    home = getenv("HOME");
    if (!home || !*home) {
        struct passwd *pw = getpwuid(getuid());
        home = (pw && pw->pw_dir) ? pw->pw_dir : "/home/lisandro";
    }
    if (snprintf(shader_path, sizeof(shader_path), "%s/.local/share/gamescope/reshade/Shaders/night-mode.fx", home) >= (int)sizeof(shader_path)) {
        fprintf(stderr, "shader path too long\n");
        return 1;
    }

    float last_amount = -1.0f;

    for (;;) {
        if (!reshade && wayland_connect() < 0) {
            wayland_disconnect();
            sleep(1);
            continue;
        }

        float amount = read_amount(dpy, atom);
        if (amount != last_amount) {
            last_amount = amount;

            int temperature = night_temperature_for_amount(amount);
            float temp_f = (float)temperature;
            uint32_t enabled = amount > 0.001f;

            if (!effect_enabled) {
                gamescope_reshade_set_effect(reshade, shader_path);
                gamescope_reshade_enable_effect(reshade);
                effect_enabled = true;
            }

            set_uniform("colorTemperature", &temp_f, sizeof(temp_f));
            set_uniform("enableNightMode", &enabled, sizeof(enabled));
        }

        if (wl_display_dispatch_pending(display) < 0 ||
            wl_display_flush(display) < 0) {
            wayland_disconnect();
            last_amount = -1.0f;
        }

        struct timespec delay = { .tv_sec = 0, .tv_nsec = 500000000 };
        nanosleep(&delay, NULL);
    }
}