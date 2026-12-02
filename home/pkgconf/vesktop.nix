_:

{
  programs.vesktop = {
    enable = true;
    # Vesktop reescribe estos JSON en runtime; con symlink el switch fallaba con
    # "existing file ... would be clobbered". Estos flags los dejan editables y
    # mergean lo declarativo en cada activación.
    mutableSettings = true;
    settings = {
      hardwareVideoAcceleration = true;
      enableSplashScreen = false;
      splashTheming = false;
      arRPC = true;
      audio.workaround = true; # No comparte el microfono al compartir pantalla con el audio del escritorio.
    };

    vencord = {
      mutableSettings = true;
      settings = {
        notifyAboutUpdates = false;
        autoUpdate = false;
        plugins = {
          Translate.enabled = true;
          MessageLogger.enabled = true;
          YoutubeAdblock.enabled = true;
          VolumeBooster.enabled = true;
          ShowMeYourName.enabled = true;
          QuickReply.enabled = true;
          MoreQuickReactions.enabled = true;
          ImageZoom.enabled = true;
          FixYoutubeEmbeds.enabled = true;
          FakeNitro.enabled = true;
          BlurNSFW.enabled = true;
          BetterFolders.enabled = true;
          BetterSearch.enabled = true;
          BetterYouTubeEmbeds.enabled = true;
          ClearURLs.enabled = true;
          ConcatenatedComponentExtractor.enabled = true;
          CrashHandler.enabled = true;
          DirectFileDownload.enabled = true;
          DisableDeepLinks.enabled = true;
          FixDiscordCss.enabled = true;
          GifProviderSwitcher.enabled = true;
          JumpToTop.enabled = true;
          NoTrack.enabled = true;
          WebContextMenus.enabled = true;
          WebKeybinds.enabled = true;
          WebScreenShareFixes.enabled = true;
        };
      };
    };
  };

  xdg.mimeApps.defaultApplications."x-scheme-handler/discord" = [ "vesktop.desktop" ];
}
