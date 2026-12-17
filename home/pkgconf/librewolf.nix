{
  inputs,
  pkgs,
  ...
}:
let
  # CDN exceptuados en la matriz dinámica como `* <dominio> * noop`. La forma
  # de 3 tokens la descarta uBlock (exige 4 partes), ver el assert.
  cdnNoopRules =
    let
      domains = [
        "ajax.googleapis.com"
        "ajax.aspnetcdn.com"
        "ajax.microsoft.com"
        "cdnjs.cloudflare.com"
        "code.jquery.com"
        "cdn.jsdelivr.net"
        "fonts.googleapis.com"
        "yastatic.net"
        "yandex.st"
        "apps.bdimg.com"
        "libs.baidu.com"
        "cdn.staticfile.org"
        "cdn.bootcss.com"
        "mat1.gtimg.com"
        "lib.sinaapp.com"
        "upcdn.b0.upaiyun.com"
        "stackpath.bootstrapcdn.com"
        "maxcdn.bootstrapcdn.com"
        "netdna.bootstrapcdn.com"
        "use.fontawesome.com"
        "ajax.cloudflare.com"
        "akamai-webcdn.kgstatic.net"
        "gitcdn.github.io"
        "vjs.zencdn.net"
        "cdn.plyr.io"
        "cdn.materialdesignicons.com"
        "cdn.ravenjs.com"
        "js.appboycdn.com"
        "cdn.embed.ly"
        "cdn.datatables.net"
        "mathjax.rstudio.com"
        "cdn.mathjax.org"
        "code.createjs.com"
        "sdn.geekzu.org"
        "ajax.proxy.ustclug.org"
        "unpkg.com"
        "pagecdn.io"
        "cdnjs.loli.net"
        "ajax.loli.net"
        "fonts.loli.net"
        "lib.baomitu.com"
        "cdn.bootcdn.net"
        "fonts.gstatic.com"
        "ajax.loli.net.cdn.cloudflare.net"
        "akamai-webcdn.kgstatic.net.edgesuite.net"
        "apps.bdimg.jomodns.com"
        "cdn.bootcdn.net.maoyundns.com"
        "cdn.bootcss.com.maoyundns.com"
        "cdn.embed.ly.cdn.cloudflare.net"
        "cdn.jsdelivr.net.cdn.cloudflare.net"
        "cdnjs.loli.net.cdn.cloudflare.net"
        "cds.s5x3j6q5.hwcdn.net"
        "developer.n.shifen.com"
        "dualstack.osff.map.fastly.net"
        "fonts.loli.net.cdn.cloudflare.net"
        "gateway.cname.ustclug.org"
        "gstaticadssl.l.google.com"
        "iduwdjf.qiniudns.com"
        "jsdelivr.map.fastly.net"
        "lb.sae.sina.com.cn"
        "lib.baomitu.com.qh-cdn.com"
        "mat1.gtimg.com.tegsea.tc.qq.com"
        "materialdesignicons.b-cdn.net"
        "mscomajax.vo.msecnd.net"
        "sdn.inbond.gslb.geekzu.org"
        "use.fontawesome.com.cdn.cloudflare.net"
        "vo.aicdn.com"
      ];
      rules = map (domain: "* ${domain} * noop") domains;
    in
    assert builtins.all (
      rule: builtins.length (builtins.filter builtins.isString (builtins.split " " rule)) == 4
    ) rules;
    builtins.concatStringsSep "\n" rules;

  # uBlock por perfil vía merge aditivo al activar (script abajo), no vía
  # extensions.settings: HM sembraría un storage.js nuevo en cada switch y
  # borraría lo hecho imperativamente en la UI.
  uboBase = {
    advancedUserEnabled = true;
    selectedFilterLists = [
      "user-filters"
      "ublock-filters"
      "ublock-badware"
      "ublock-privacy"
      "ublock-unbreak"
      "ublock-quick-fixes"
      "easylist"
      "adguard-spyware-url"
      "easyprivacy"
      "urlhaus-1"
      "curben-phishing"
      "plowe-0"
      "LegitimateURLShortener"
    ];
  };
  uboSettings = {
    default = uboBase // {
      # noop inertes sin bloqueo genérico previo: no exceptúan nada.
      dynamicFilteringString = cdnNoopRules;
    };
    private = uboBase // {
      # Bloqueo 3p de scripts/frames + noop de CDN (el destino específico
      # gana). Sin filtros estáticos: bloquearían los CDN igual.
      dynamicFilteringString = ''
        * * 3p-script block
        * * 3p-frame block
      ''
      + "\n"
      + cdnNoopRules;
      hostnameSwitchesString = ''
        no-large-media: behind-the-scene false
        no-remote-fonts: * true
        no-large-media: * true
        no-csp-reports: * true
        no-scripting: * true
      '';
      largeMediaSize = 50;
      uiTheme = "dark";
    };
  };

  # Fusiona uboSettings sobre el storage.js vivo: lo declarado se fuerza, lo
  # imperativo se conserva (unión en listas y reglas). Archivo ilegible: no se toca.
  uboMergeScript = pkgs.writeText "ubo-storage-merge.py" ''
    import json
    import os
    import pathlib
    import tempfile

    DECLARED = json.loads(${builtins.toJSON (builtins.toJSON uboSettings)})
    LINE_UNION = {"dynamicFilteringString", "hostnameSwitchesString"}


    def union_lines(declared, current):
        out = dict.fromkeys(
            line.strip()
            for source in (declared, current)
            for line in (source or "").split("\n")
            if line.strip()
        )
        return "\n".join(out) + ("\n" if out else "")


    def merge(declared, current):
        out = dict(current)
        for key, value in declared.items():
            if key in LINE_UNION and isinstance(current.get(key), str):
                out[key] = union_lines(value, current[key])
            elif key == "selectedFilterLists" and isinstance(current.get(key), list):
                out[key] = list(current[key]) + [x for x in value if x not in current[key]]
            else:
                out[key] = value
        return out


    for profile, declared in DECLARED.items():
        path = pathlib.Path.home() / ".librewolf" / profile / "browser-extension-data" / "uBlock0@raymondhill.net" / "storage.js"
        try:
            current = json.loads(path.read_text()) if path.exists() else {}
            if not isinstance(current, dict):
                raise ValueError("storage.js no es un objeto JSON")
        except Exception as error:
            print(f"ubo-merge: {profile}: archivo ilegible, no se toca ({error})")
            continue
        merged = merge(declared, current)
        if merged == current:
            continue
        path.parent.mkdir(parents=True, exist_ok=True)
        fd, tmp = tempfile.mkstemp(dir=path.parent, prefix=".storage.", suffix=".tmp")
        try:
            with os.fdopen(fd, "w") as handle:
                json.dump(merged, handle, separators=(",", ":"))
            os.replace(tmp, path)
        except Exception:
            try:
                os.unlink(tmp)
            except OSError:
                pass
            raise
  '';

  # Ajustes iguales en ambos perfiles.
  commonSettings = {
    "general.autoScroll" = true;
    "middlemouse.paste" = false;
    "extensions.update.enabled" = false;
    "extensions.update.autoUpdateDefault" = false;
    "network.http.referer.XOriginPolicy" = 2;
    "network.http.referer.XOriginTrimmingPolicy" = 2;
    "privacy.trackingprotection.enabled" = true;
    "privacy.partition.always_partition_third_party_non_cookie_storage" = true;
    "dom.security.https_only_mode" = true;
    # custom_uri con un espacio: así lo escribe Firefox para proveedores preset.
    "network.trr.mode" = 3;
    "network.trr.uri" = "https://doh.libredns.gr/noads";
    "network.trr.custom_uri" = " ";
    "media.videocontrols.picture-in-picture.enabled" = false;
  };
in

{
  home.sessionVariables.BROWSER = "librewolf";

  # Cerrar LibreWolf antes del switch: si está abierto, su guardado en memoria
  # pisa el storage.js que este merge fusionó.
  home.activation.uboStorageMerge = "${pkgs.python3}/bin/python3 ${uboMergeScript}";

  programs.librewolf = {
    enable = true;
    package = pkgs.librewolf-bin;

    profiles = {
      default = {
        id = 0;
        isDefault = true;
        settings = commonSettings // {
          "intl.accept_languages" = "es-AR, es, en-US, en";
          "privacy.userContext.newTabContainerOnLeftClick.enabled" = true;
          "browser.startup.page" = 3;
          "browser.download.useDownloadDir" = true;
          "browser.download.alwaysOpenPanel" = false;

          # Historial persistente (uso diario); claves v2, las viejas ya no mandan.
          "places.history.enabled" = true;
          "browser.formfill.enable" = true;
          "privacy.sanitize.sanitizeOnShutdown" = false;
          "privacy.clearOnShutdown_v2.browsingHistoryAndDownloads" = false;
          "privacy.clearOnShutdown_v2.downloads" = false;
          "privacy.clearOnShutdown_v2.formdata" = false;
          "privacy.clearOnShutdown_v2.cache" = false;
          "privacy.clearOnShutdown_v2.cookiesAndStorage" = false;
          "privacy.clearOnShutdown_v2.siteSettings" = false;

          "identity.fxaccounts.enabled" = true;
          "privacy.resistFingerprinting" = false;
          "privacy.resistFingerprinting.letterboxing" = false;
          "javascript.options.jit.trusted" = true;
          "javascript.options.wasm" = true;
          "webgl.disabled" = false;
          "media.peerconnection.enabled" = true;
          "browser.display.use_document_fonts" = 1;
          "media.eme.enabled" = true;
          "media.gmp-provider.enabled" = true;
        };

        extensions = {
          force = true;
          packages = with inputs.firefox-addons.packages.${pkgs.system}; [
            # adaptive-tab-bar-colour
            ambient-light-for-youtube
            bitwarden
            # bypass-paywalls-clean
            consent-o-matic
            darkreader
            localcdn
            proton-vpn
            search-by-image
            # surfingkeys
            sponsorblock
            tablissng
            ublock-origin
            # violentmonkey
          ];
          # uBlock: ver uboSettings y el merge de activación.
        };
      };

      private = {
        id = 1;
        isDefault = false;
        settings = commonSettings // {
          "browser.search.separatePrivateDefault.enabled" = false;

          # Historial efímero: se limpia todo al cerrar (permisos se conservan).
          "places.history.enabled" = false;
          "privacy.history.custom" = true;
          "privacy.sanitize.sanitizeOnShutdown" = true;
          "privacy.clearOnShutdown_v2.browsingHistoryAndDownloads" = true;
          "privacy.clearOnShutdown_v2.downloads" = true;
          "privacy.clearOnShutdown_v2.formdata" = true;
          "privacy.clearOnShutdown_v2.cache" = true;
          "privacy.clearOnShutdown_v2.cookiesAndStorage" = true;
          "privacy.clearOnShutdown_v2.siteSettings" = false;
          "browser.formfill.enable" = false;

          "privacy.resistFingerprinting" = true;
          "privacy.resistFingerprinting.letterboxing" = true;
          "privacy.resistFingerprinting.block_mozAddonManager" = true;
          "privacy.fingerprintingProtection" = true;
          "privacy.trackingprotection.cryptomining.enabled" = true;
          "privacy.globalprivacycontrol.enabled" = true;
          "privacy.globalprivacycontrol.pbmode.enabled" = true;
          "browser.display.use_document_fonts" = 0;
          "dom.enable_performance" = false;
          "privacy.reduceTimerPrecision" = true;
          "privacy.resistFingerprinting.reduceTimerPrecision.microseconds" = 100000;
          "privacy.trackingprotection.pbmode.enabled" = true;
          "privacy.trackingprotection.fingerprinting.enabled" = true;
          "network.http.referer.hideOnTargetXRef" = true;
          "javascript.options.ion" = false;
          "javascript.options.baselinejit" = false;
          "javascript.options.wasm" = false;

          "network.cookie.cookieBehavior" = 5;
          "privacy.partition.network_state" = true;
          "privacy.partition.serviceWorkers" = true;
          "network.auth.subresource-http-auth-allow" = 1;

          "dom.security.https_only_mode_pbm" = true;
          "security.ssl.require_safe_negotiation" = true;
          "security.tls.version.min" = 4; # TLS 1.3 mínimo
          "security.OCSP.enabled" = 1;
          "security.OCSP.require" = false;

          "media.peerconnection.ice.default_address_only" = true;
          "media.peerconnection.ice.no_host" = true;
          "media.peerconnection.enabled" = false;
          "network.prefetch-next" = false;
          "network.predictor.enabled" = false;
          "network.http.speculative-parallel-limit" = 0;
          "browser.urlbar.speculativeConnect.enabled" = false;
          "browser.places.speculativeConnect.enabled" = false;

          "permissions.default.geo" = 2;
          "permissions.default.camera" = 2;
          "permissions.default.microphone" = 2;
          "permissions.default.desktop-notification" = 2;
          "permissions.default.xr" = 2;
          "device.sensors.enabled" = false;
          "dom.gamepad.enabled" = false;
          "dom.vr.enabled" = false;
          "dom.push.enabled" = false; # sin registro en el push de Mozilla

          "media.autoplay.default" = 5;
          "media.eme.enabled" = false;
          "media.gmp-provider.enabled" = false; # sin CDM (Widevine)
          "webgl.disabled" = true;
          "webgl.enable-webgl2" = false;
          "webgl.out-of-process" = false;
          "dom.webgpu.enabled" = false;
          "dom.battery.enabled" = false;

          "toolkit.telemetry.enabled" = false;
          "datareporting.healthreport.uploadEnabled" = false;
          "datareporting.policy.dataSubmissionEnabled" = false;
          "app.shield.optoutstudies.enabled" = false;
          "browser.discovery.enabled" = false;
          "identity.fxaccounts.enabled" = false;
          "browser.sessionstore.resume_from_crash" = false;

          "browser.download.useDownloadDir" = false;
          "browser.download.alwaysOpenPanel" = false;
          "browser.download.start_downloads_in_tmp_dir" = true;
          "browser.privatebrowsing.autostart" = false;
          "browser.sessionstore.privacy_level" = 2;
        };

        extensions = {
          force = true;
          packages = with inputs.firefox-addons.packages.${pkgs.system}; [
            consent-o-matic
            darkreader
            localcdn
            proton-vpn
            ublock-origin
          ];
          # uBlock: ver uboSettings y el merge de activación.
        };
      };
    };
  };

  xdg = {
    desktopEntries.librewolf-private = {
      name = "LibreWolf (Privado)";
      genericName = "Navegador Web Privado";
      exec = "librewolf -p private";
      icon = "librewolf";
      terminal = false;
      categories = [
        "Network"
        "WebBrowser"
      ];
      mimeType = [
        "text/html"
        "x-scheme-handler/http"
        "x-scheme-handler/https"
      ];
    };

    mimeApps.defaultApplications = {
      "text/html" = [ "librewolf.desktop" ];
      "x-scheme-handler/http" = [ "librewolf.desktop" ];
      "x-scheme-handler/https" = [ "librewolf.desktop" ];
      "x-scheme-handler/about" = [ "librewolf.desktop" ];
      "x-scheme-handler/unknown" = [ "librewolf.desktop" ];
    };
  };

  stylix.targets.librewolf = {
    enable = true;
    colorTheme.enable = true;
    profileNames = [
      "default"
      "private"
    ];
  };
}
