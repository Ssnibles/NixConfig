# Pure default application and MIME association logic.
{ lib }:
let
  webMimeTypes = [
    "text/html"
    "text/xml"
    "application/xhtml+xml"
    "application/xml"
    "application/rss+xml"
    "application/rdf+xml"
    "x-scheme-handler/http"
    "x-scheme-handler/https"
    "x-scheme-handler/chrome"
    "x-scheme-handler/about"
    "x-scheme-handler/unknown"
    "application/x-extension-htm"
    "application/x-extension-html"
    "application/x-extension-shtml"
    "application/x-extension-xhtml"
    "application/x-extension-xht"
  ];

  browserDesktopEntries = {
    firefox = [
      "firefox-devedition.desktop"
      "firefox.desktop"
    ];
    helium = [ "helium.desktop" ];
  };

  mediaAssociations = {
    "application/pdf" = [ "org.pwmt.zathura.desktop" ];
    "application/x-pdf" = [ "org.pwmt.zathura.desktop" ];
    "image/png" = [ "imv.desktop" ];
    "image/jpeg" = [ "imv.desktop" ];
    "image/jpg" = [ "imv.desktop" ];
    "image/webp" = [ "imv.desktop" ];
    "image/gif" = [ "imv.desktop" ];
    "video/mp4" = [ "mpv.desktop" ];
    "video/webm" = [ "mpv.desktop" ];
    "video/x-matroska" = [ "mpv.desktop" ];
    "video/avi" = [ "mpv.desktop" ];
    "video/x-msvideo" = [ "mpv.desktop" ];
    "video/mpeg" = [ "mpv.desktop" ];
    "video/mp2t" = [ "mpv.desktop" ];
    "video/quicktime" = [ "mpv.desktop" ];
    "video/x-flv" = [ "mpv.desktop" ];
    "video/x-ms-wmv" = [ "mpv.desktop" ];
    "video/x-m4v" = [ "mpv.desktop" ];
    "video/3gpp" = [ "mpv.desktop" ];
    "video/3gpp2" = [ "mpv.desktop" ];
    "video/x-ogm+ogg" = [ "mpv.desktop" ];
    "video/x-theora+ogg" = [ "mpv.desktop" ];
    "video/x-mng" = [ "mpv.desktop" ];
    "application/vnd.apple.mpegurl" = [ "mpv.desktop" ];
    "application/x-mpegURL" = [ "mpv.desktop" ];
    "application/mp4" = [ "mpv.desktop" ];
    "application/ogg" = [ "mpv.desktop" ];
  };

  # Hjem writes the user mimeapps.list verbatim, so the editor list is expanded
  # here instead of relying on GIO glob handling.
  textMimeTypes = import ./_text-mime-types.nix;
  editorExtraMimeTypes = [
    "application/json"
    "application/json5"
    "application/json-patch+json"
    "application/ld+json"
    "application/schema+json"
    "application/toml"
    "application/yaml"
    "application/x-desktop"
    "application/sql"
    "application/x-ipynb+json"
  ];
in
{
  inherit
    browserDesktopEntries
    mediaAssociations
    webMimeTypes
    ;

  chooseBrowser =
    features:
    let
      browsers = [
        "helium"
        "firefox"
      ];
      enabled = name: features.${name}.enable;
      preferred = name: enabled name && features.${name}.defaultBrowser;
    in
    lib.findFirst preferred (lib.findFirst enabled "none" browsers) browsers;

  defaultApplications =
    {
      browser,
      editor,
      fileManager,
      extraAssociations,
    }:
    let
      activeBrowserEntries = browserDesktopEntries.${browser} or [ ];
      browserMimeAssociations = lib.optionalAttrs (activeBrowserEntries != [ ]) (
        lib.genAttrs webMimeTypes (_: activeBrowserEntries)
      );
      fileManagerAssociation = lib.optionalAttrs (fileManager != "none") {
        "inode/directory" = [ fileManager ];
      };
      editorDesktopEntry = "${editor}.desktop";
      editorAssociations = lib.genAttrs (textMimeTypes ++ editorExtraMimeTypes) (_: [
        editorDesktopEntry
      ]);
    in
    mediaAssociations
    // editorAssociations
    // browserMimeAssociations
    // fileManagerAssociation
    // extraAssociations;
}
