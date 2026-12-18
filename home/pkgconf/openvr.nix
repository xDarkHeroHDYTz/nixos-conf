{
  config,
  lib,
  pkgs,
  ...
}:

{
  # WiVRn y Proton leen openvrpaths.vrpath; tras parchear xrizer hay que
  # actualizar los runtime viejos del store que hayan quedado apuntados.
  home.activation.openvrRuntime = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    export PATH=${lib.makeBinPath [ pkgs.gnused ]}:$PATH
    for f in \
      "${config.xdg.configHome}/openvr/openvrpaths.vrpath" \
      "${config.xdg.configHome}/openvr/openvrpaths.vrpath.wivrn-backup"; do
      if [ -f "$f" ]; then
        sed -i -E 's|/nix/store/[a-z0-9]+-xrizer-[^/]+/lib/xrizer|${pkgs.xrizer}/lib/xrizer|g' "$f"
      fi
    done
  '';
}
