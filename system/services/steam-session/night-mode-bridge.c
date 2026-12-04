// Escribe un shader ReShade con la temperatura de modo nocturno de Steam.
//
// Los uniforms ReShade de gamescope no sirven acá (esta build ignora los
// uniforms de runtime), así que el shader se genera como archivo estático y se
// le dice a gamescope que lo cargue vía GAMESCOPE_RESHADE_EFFECT.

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

#include "night-temperature.h"

static const char *shader_format =
    "// Generado por night-mode-bridge\n"
    "#define NIGHT_TEMP %.1f\n"
    "\n"
    "float3 temperatureToRGB(float temp) {\n"
    "    temp = temp / 100.0;\n"
    "    float r, g, b;\n"
    "\n"
    "    if (temp <= 66.0) {\n"
    "        r = 255.0;\n"
    "    } else {\n"
    "        r = temp - 60.0;\n"
    "        r = 329.698727446 * pow(r, -0.1332047592);\n"
    "        r = clamp(r, 0.0, 255.0);\n"
    "    }\n"
    "\n"
    "    if (temp <= 66.0) {\n"
    "        g = temp;\n"
    "        g = 99.4708025861 * log(g) - 161.1195681661;\n"
    "        g = clamp(g, 0.0, 255.0);\n"
    "    } else {\n"
    "        g = temp - 60.0;\n"
    "        g = 288.1221695283 * pow(g, -0.0755148492);\n"
    "        g = clamp(g, 0.0, 255.0);\n"
    "    }\n"
    "\n"
    "    if (temp >= 66.0) {\n"
    "        b = 255.0;\n"
    "    } else if (temp <= 19.0) {\n"
    "        b = 0.0;\n"
    "    } else {\n"
    "        b = temp - 10.0;\n"
    "        b = 138.5177312231 * log(b) - 305.0447927307;\n"
    "        b = clamp(b, 0.0, 255.0);\n"
    "    }\n"
    "\n"
    "    return float3(r, g, b) / 255.0;\n"
    "}\n"
    "\n"
    "float3 applyColorTemperature(float3 color, float temp) {\n"
    "    float3 rgb = temperatureToRGB(temp);\n"
    "    float3 d65 = temperatureToRGB(6500.0);\n"
    "    return color * (rgb / d65);\n"
    "}\n"
    "\n"
    "float4 main(float4 position : SV_Position, float2 texcoord : TEXCOORD0) : SV_Target0 {\n"
    "    float4 color = tex2D(ReShade::BackBuffer, texcoord);\n"
    "    color.rgb = applyColorTemperature(color.rgb, NIGHT_TEMP);\n"
    "    return color;\n"
    "}\n"
    "\n"
    "technique NightMode {\n"
    "    pass {\n"
    "        VertexShader = PostProcessVS;\n"
    "        PixelShader = main;\n"
    "    }\n"
    "}\n";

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

static void set_reshade_effect(Display *dpy, Atom atom, const char *name)
{
    XChangeProperty(dpy, DefaultRootWindow(dpy), atom, XA_STRING, 8,
                    PropModeReplace, (const unsigned char *)name,
                    (int)strlen(name));
    XFlush(dpy);
}

static int write_shader(const char *dir, int slot, int temperature)
{
    char tmp[PATH_MAX], final[PATH_MAX];
    FILE *file;

    if (snprintf(tmp, sizeof(tmp), "%s/night-mode-gen-%d.tmp", dir, slot) >= (int)sizeof(tmp) ||
        snprintf(final, sizeof(final), "%s/night-mode-gen-%d.fx", dir, slot) >= (int)sizeof(final))
        return -1;

    file = fopen(tmp, "w");
    if (!file)
        return -1;

    if (fprintf(file, shader_format, (double)temperature) < 0) {
        fclose(file);
        unlink(tmp);
        return -1;
    }

    if (fclose(file) != 0) {
        unlink(tmp);
        return -1;
    }

    return rename(tmp, final);
}

int main(void)
{
    Display *dpy = NULL;
    const char *home;
    char dir[PATH_MAX];
    char slot_name[32];
    int last_temperature = -1;
    int slot = 0;
    int tick = 0;

    while (!dpy) {
        dpy = XOpenDisplay(NULL);
        if (!dpy)
            sleep(1);
    }

    home = getenv("HOME");
    if (!home || !*home) {
        struct passwd *pw = getpwuid(getuid());
        home = (pw && pw->pw_dir) ? pw->pw_dir : "/home/lisandro";
    }
    if (snprintf(dir, sizeof(dir), "%s/.local/share/gamescope/reshade/Shaders", home) >= (int)sizeof(dir)) {
        fprintf(stderr, "shader path too long\n");
        return 1;
    }
    mkdir(dir, 0755);

    Atom night_atom = XInternAtom(dpy, "GAMESCOPE_COLOR_NIGHT_MODE", False);
    Atom reshade_atom = XInternAtom(dpy, "GAMESCOPE_RESHADE_EFFECT", False);

    for (;;) {
        float amount = read_amount(dpy, night_atom);
        int temperature = night_temperature_for_amount(amount);

        if (temperature != last_temperature) {
            slot = 1 - slot;
            if (write_shader(dir, slot, temperature) == 0) {
                snprintf(slot_name, sizeof(slot_name), "night-mode-gen-%d.fx", slot);
                set_reshade_effect(dpy, reshade_atom, slot_name);
                last_temperature = temperature;
            }
        } else if (++tick >= 4) {
            // Reafirma el atom por si gamescope arrancó después de este bridge o
            // Xwayland reseteó la propiedad.
            tick = 0;
            snprintf(slot_name, sizeof(slot_name), "night-mode-gen-%d.fx", slot);
            set_reshade_effect(dpy, reshade_atom, slot_name);
        }

        struct timespec delay = { .tv_sec = 0, .tv_nsec = 500000000 };
        nanosleep(&delay, NULL);
    }
}
