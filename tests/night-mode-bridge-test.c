#define _DEFAULT_SOURCE
#define main bridge_main
#include "../system/services/steam-session/night-mode-bridge.c"
#undef main

#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static void check_shader(const char *dir, int slot, const char *expected)
{
    char path[PATH_MAX];
    char tmp[PATH_MAX];
    char buf[8192];
    FILE *file;
    size_t len;

    assert(snprintf(path, sizeof(path), "%s/night-mode-gen-%d.fx", dir, slot) > 0);
    assert(snprintf(tmp, sizeof(tmp), "%s/night-mode-gen-%d.tmp", dir, slot) > 0);

    file = fopen(path, "r");
    assert(file);
    len = fread(buf, 1, sizeof(buf) - 1, file);
    assert(ferror(file) == 0);
    fclose(file);
    buf[len] = '\0';

    assert(strstr(buf, expected));
    assert(access(tmp, F_OK) != 0);
}

int main(void)
{
    char dir[] = "/tmp/night-mode-bridge-test-XXXXXX";

    assert(mkdtemp(dir));
    assert(write_shader(dir, 0, 5000) == 0);
    check_shader(dir, 0, "#define NIGHT_TEMP 5000.0");
    assert(write_shader(dir, 1, 3500) == 0);
    check_shader(dir, 1, "#define NIGHT_TEMP 3500.0");
    assert(write_shader("/nonexistent", 0, 5000) == -1);

    char path[PATH_MAX];
    assert(snprintf(path, sizeof(path), "%s/night-mode-gen-0.fx", dir) > 0);
    assert(unlink(path) == 0);
    assert(snprintf(path, sizeof(path), "%s/night-mode-gen-1.fx", dir) > 0);
    assert(unlink(path) == 0);
    assert(rmdir(dir) == 0);

    puts("night mode bridge test OK");
    return 0;
}
