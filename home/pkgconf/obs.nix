{
  config,
  lib,
  pkgs,
  ...
}:

let
  # OBS guarda el Búfer de repetición dentro del perfil y lo reescribe desde la
  # interfaz; se parchean solo esas claves y el WebSocket para no pisar el resto.
  obsConfigScript = pkgs.writeText "obs-config.py" ''
    import json
    import os
    import secrets
    import sys
    import tempfile

    obs_dir = os.path.join(sys.argv[1], "obs-studio")
    user_ini = os.path.join(obs_dir, "user.ini")

    def read_lines(path):
        try:
            with open(path, encoding="utf-8") as f:
                return f.read().splitlines()
        except FileNotFoundError:
            return []

    def write_atomic(path, content, mode):
        directory = os.path.dirname(path)
        os.makedirs(directory, exist_ok=True)
        fd, tmp = tempfile.mkstemp(dir=directory, prefix=".tmp-")
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(content)
        os.chmod(tmp, mode)
        os.replace(tmp, path)

    def set_ini_keys(path, updates):
        lines = read_lines(path)
        for section, pairs in updates.items():
            start = next(
                (
                    i
                    for i, line in enumerate(lines)
                    if line.strip().lower() == "[" + section.lower() + "]"
                ),
                None,
            )
            if start is None:
                if lines and lines[-1].strip():
                    lines.append("")
                lines.append("[" + section + "]")
                start = len(lines) - 1
            end = next(
                (
                    i
                    for i in range(start + 1, len(lines))
                    if lines[i].strip().startswith("[")
                ),
                len(lines),
            )
            for key, value in pairs.items():
                found = next(
                    (
                        i
                        for i in range(start + 1, end)
                        if "=" in lines[i]
                        and lines[i].split("=", 1)[0].strip().lower() == key.lower()
                    ),
                    None,
                )
                if found is None:
                    pos = end
                    while pos > start + 1 and not lines[pos - 1].strip():
                        pos -= 1
                    lines.insert(pos, key + "=" + str(value))
                    end += 1
                else:
                    lines[found] = key + "=" + str(value)
        try:
            mode = os.stat(path).st_mode & 0o777
        except FileNotFoundError:
            mode = 0o644
        write_atomic(path, "\n".join(lines) + "\n", mode)

    def basic_value(key, default):
        section = None
        value = default
        for line in read_lines(user_ini):
            stripped = line.strip()
            if stripped.startswith("[") and stripped.endswith("]"):
                section = stripped[1:-1].lower()
            elif section == "basic" and "=" in stripped:
                k, v = stripped.split("=", 1)
                if k.strip().lower() == key:
                    value = v.strip() or default
        return value

    profile_dir = basic_value(
        "profiledir",
        basic_value("profile", "Sin Título").replace(" ", "_"),
    )
    if not os.path.exists(user_ini):
        set_ini_keys(
            user_ini,
            {"Basic": {"Profile": "Sin Título", "ProfileDir": profile_dir}},
        )

    profile_ini = os.path.join(
        obs_dir, "basic", "profiles", profile_dir, "basic.ini"
    )
    replay = {"RecRB": "true", "RecRBTime": "120", "RecRBSize": "512"}
    set_ini_keys(
        profile_ini,
        {
            "SimpleOutput": {**replay, "RecRBPrefix": "Replay"},
            "AdvOut": replay,
        },
    )

    websocket = os.path.join(
        obs_dir, "plugin_config", "obs-websocket", "config.json"
    )
    try:
        with open(websocket, encoding="utf-8") as f:
            data = json.load(f)
        if not isinstance(data, dict):
            data = {}
    except (FileNotFoundError, json.JSONDecodeError):
        data = {}

    password = data.get("server_password")
    if not isinstance(password, str) or not password:
        password = secrets.token_urlsafe(24)
    data.update(
        {
            "alerts_enabled": False,
            "auth_required": True,
            "first_load": False,
            "server_enabled": True,
            "server_password": password,
            "server_port": 4455,
        }
    )
    try:
        ws_mode = os.stat(websocket).st_mode & 0o777
    except FileNotFoundError:
        ws_mode = 0o600
    if ws_mode & 0o077:
        ws_mode = 0o600
    write_atomic(websocket, json.dumps(data, indent=4) + "\n", ws_mode)
  '';
in
{
  programs.obs-studio = {
    enable = true;
    # OBS solo trae captura de sinks completos (PulseAudio); este plugin
    # permite capturar audio por aplicación (Vesktop, juego).
    plugins = [ pkgs.obs-studio-plugins.obs-pipewire-audio-capture ];
  };

  home.activation.obsSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    ${pkgs.python3}/bin/python3 ${obsConfigScript} ${lib.escapeShellArg config.xdg.configHome}
  '';
}
