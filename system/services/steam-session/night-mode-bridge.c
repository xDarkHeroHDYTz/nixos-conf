// Lee GAMESCOPE_COLOR_NIGHT_MODE y controla el shader ReShade vía el
// protocolo Wayland gamescope_reshade. El atom GAMESCOPE_RESHADE_EFFECT
// le dice a gamescope qué shader cargar; los uniforms se setean por Wayland.
#include <X11/Xlib.h>
#include <X11/Xatom.h>
#include <errno.h>
#include <limits.h>
#include <math.h>
#include <pwd.h>
#include <stdint.h>
#include <stdbool.h>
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

static void set_reshade_effect(Display *dpy, Atom atom)
{
    const char shader_name[] = "night-mode.fx";
    XChangeProperty(dpy, DefaultRootWindow(dpy), atom, XA_STRING, 8,
                    PropModeReplace, (const unsigned char *)shader_name,
                    (int)strlen(shader_name));
    XFlush(dpy);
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

int main(void)
{
    Display *dpy = NULL;
    const char *home;

    while (!dpy) {
        dpy = XOpenDisplay(NULL);
        if (!dpy)
            sleep(1);
    }

    Atom atom = XInternAtom(dpy, "GAMESCOPE_COLOR_NIGHT_MODE", False);

    // gamescope 3.17 does not load --reshade-effect reliably at startup, but it
    // does load the effect named by this root property. Set it here so the
    // shader is always present before the uniforms below are sent.
    Atom reshade_atom = XInternAtom(dpy, "GAMESCOPE_RESHADE_EFFECT", False);
    set_reshade_effect(dpy, reshade_atom);

    home = getenv("HOME");
    if (!home || !*home) {
        struct passwd *pw = getpwuid(getuid());
        home = (pw && pw->pw_dir) ? pw->pw_dir : "/home/lisandro";
    }

    float last_amount = -1.0f;
    int tick = 0;

    for (;;) {
        // The first set can land before gamescope's Xwayland has finished
        // starting, which drops it. Re-assert every 2 s so gamescope sees it.
        if (++tick >= 4) {
            tick = 0;
            set_reshade_effect(dpy, reshade_atom);
        }

        if (!reshade && wayland_connect() < 0) {
            wayland_disconnect();
            sleep(1);
            continue;
        }

        float amount = read_amount(dpy, atom);
        if (amount != last_amount || tick == 0) {
            last_amount = amount;

            float temperature = 6500.0f - 3000.0f * amount;
            uint32_t enabled = amount > 0.001f;

            set_uniform("colorTemperature", &temperature, sizeof(temperature));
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