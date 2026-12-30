# Pure Firefox default preferences and Sidebery settings.
{ isDark }:
{
  settings = {
    # Core interface.
    "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
    "browser.aboutConfig.showWarning" = false;
    "browser.compactmode.show" = true;
    "browser.uidensity" = 1;
    "browser.tabs.inTitlebar" = 1;
    "browser.shell.checkDefaultBrowser" = false;
    "browser.startup.page" = 3;
    "browser.newtabpage.enabled" = true;
    "browser.urlbar.clickSelectsAll" = true;
    "browser.urlbar.trimHttps" = true;
    "browser.bookmarks.openInTabClosesMenu" = false;
    "findbar.highlightAll" = true;

    # Allow unsigned extensions in Developer Edition.
    "xpinstall.signatures.required" = false;
    "xpinstall.whitelist.required" = false;
    "extensions.autoDisableScopes" = 0;

    # Remove the default home page modules.
    "browser.newtabpage.activity-stream.feeds.topsites" = false;
    "browser.newtabpage.activity-stream.feeds.snippets" = false;
    "browser.newtabpage.activity-stream.section.highlights.includeVisited" = false;
    "browser.newtabpage.activity-stream.section.highlights.includeBookmarks" = false;

    # Performance.
    # Larger font, canvas, and image caches avoid repeated decoding.
    "gfx.content.skia-font-cache-size" = 20;
    "gfx.canvas.accelerated.cache-size" = 32;
    "image.mem.decode_bytes_at_a_time" = 32768;

    # Media cache.
    "media.cache_readahead_limit" = 3600;
    "media.cache_resume_threshold" = 1800;

    # Network buffers.
    "network.buffer.cache.size" = 65535;
    "network.buffer.cache.count" = 48;
    "network.http.max-connections" = 900;
    "network.http.max-persistent-connections-per-server" = 6;
    "network.dnsCacheExpiration" = 3600;
    "dom.ipc.processCount.webIsolated" = 4;
    "accessibility.force_disabled" = 1;
    "media.autoplay.default" = 5;

    # Privacy and security.
    "browser.contentblocking.category" = "strict";
    "privacy.donottrackheader.enabled" = true;
    "privacy.fingerprintingProtection" = true;
    "privacy.trackingprotection.enabled" = true;
    "privacy.trackingprotection.socialtracking.enabled" = true;
    "privacy.trackingprotection.fingerprinting.enabled" = true;
    "privacy.trackingprotection.cryptomining.enabled" = true;
    "privacy.globalprivacycontrol.enabled" = true;

    # Restore tabs on demand.
    "browser.sessionstore.restore_on_demand" = true;
    "browser.sessionstore.restore_pinned_tabs_on_demand" = true;
    "browser.sessionstore.restore_tabs_lazily" = true;
    "browser.sessionstore.restore_hidden_tabs_on_demand" = true;
    "browser.sessionstore.pause_tab_loading_on_startup" = true;
    "browser.tabs.loadDormantOnSelect" = true;

    # HTTPS only.
    "dom.security.https_only_mode" = true;
    "dom.security.https_only_mode_error_page_user_suggestions" = true;

    # CRLite is faster and more private than OCSP.
    "security.OCSP.enabled" = 0;
    "security.ssl.treat_unsafe_negotiation_as_broken" = true;
    "security.tls.enable_0rtt_data" = false;
    "security.csp.reporting.enabled" = false;

    # Bitwarden handles password capture.
    "signon.formlessCapture.enabled" = false;
    "signon.privateBrowsingCapture.enabled" = false;
    "network.auth.subresource-http-auth-allow" = 1;

    # Trim cross origin referrers.
    "network.http.referer.XOriginTrimmingPolicy" = 2;

    # Show punycode to stop IDN homograph attacks.
    "network.IDN_show_punycode" = true;

    # Disable scripting in PDFs.
    "pdfjs.enableScripting" = false;

    # Keep local Safe Browsing, but skip remote download checks.
    "browser.safebrowsing.downloads.remote.enabled" = false;

    # Deny notifications and location by default.
    "permissions.default.desktop-notification" = 2;
    "permissions.default.geo" = 2;
    "geo.provider.network.url" = "https://beacondb.net/v1/geolocate";
    "permissions.manager.defaultsUrl" = "";

    # Container tabs.
    "privacy.userContext.ui.enabled" = true;

    # Disable speculative loading to save CPU and network.
    "network.http.speculative-parallel-limit" = 0;
    "network.dns.disablePrefetch" = true;
    "network.dns.disablePrefetchFromHTTPS" = true;
    "network.prefetch-next" = false;
    "network.predictor.enabled" = false;
    "browser.urlbar.speculativeConnect.enabled" = false;
    "browser.places.speculativeConnect.enabled" = false;

    # Keep the cache in RAM to avoid disk writes.
    "browser.cache.disk.enable" = false;
    "browser.cache.memory.enable" = true;
    "browser.cache.memory.capacity" = 65536; # 64 MB
    "browser.privatebrowsing.forceMediaMemoryCache" = true;
    "media.memory_cache_max_size" = 65536;
    "browser.sessionstore.interval" = 600000; # Every 10 minutes.
    "browser.sessionstore.max_tabs_undo" = 5;
    "browser.tabs.unloadOnLowMemory" = true;
    "browser.download.start_downloads_in_tmp_dir" = true;

    # Disable telemetry.
    "datareporting.policy.dataSubmissionEnabled" = false;
    "datareporting.healthreport.uploadEnabled" = false;
    "datareporting.usage.uploadEnabled" = false;
    "toolkit.telemetry.unified" = false;
    "toolkit.telemetry.enabled" = false;
    "toolkit.telemetry.server" = "data:,";
    "toolkit.telemetry.archive.enabled" = false;
    "toolkit.telemetry.newProfilePing.enabled" = false;
    "toolkit.telemetry.shutdownPingSender.enabled" = false;
    "toolkit.telemetry.updatePing.enabled" = false;
    "toolkit.telemetry.bhrPing.enabled" = false;
    "toolkit.telemetry.firstShutdownPing.enabled" = false;
    "toolkit.telemetry.coverage.opt-out" = true;
    "toolkit.coverage.opt-out" = true;
    "toolkit.coverage.endpoint.base" = "";
    "browser.newtabpage.activity-stream.feeds.telemetry" = false;
    "browser.newtabpage.activity-stream.telemetry" = false;
    "browser.tabs.crashReporting.sendReport" = false;

    # Disable experiments and studies.
    "app.shield.optoutstudies.enabled" = false;
    "app.normandy.enabled" = false;
    "app.normandy.api_url" = "";

    # Remove interface clutter.
    "extensions.getAddons.showPane" = false;
    "extensions.getAddons.cache.enabled" = false;
    "extensions.htmlaboutaddons.recommendations.enabled" = false;
    "browser.discovery.enabled" = false;
    "browser.newtabpage.activity-stream.asrouter.userprefs.cfr.addons" = false;
    "browser.newtabpage.activity-stream.asrouter.userprefs.cfr.features" = false;
    "browser.preferences.moreFromMozilla" = false;
    "browser.startup.homepage_override.mstone" = "ignore";
    "browser.aboutwelcome.enabled" = false;
    "browser.uitour.enabled" = false;
    "browser.search.update" = false;
    "browser.search.suggest.enabled" = false;
    "browser.urlbar.quicksuggest.enabled" = false;
    "browser.urlbar.groupLabels.enabled" = false;
    "browser.urlbar.trending.featureGate" = false;
    "browser.formfill.enable" = false;

    # Remove sponsored content.
    "browser.newtabpage.activity-stream.default.sites" = "";
    "browser.newtabpage.activity-stream.showSponsoredTopSites" = false;
    "browser.newtabpage.activity-stream.feeds.section.topstories" = false;
    "browser.newtabpage.activity-stream.showSponsored" = false;
    "browser.newtabpage.activity-stream.showSponsoredCheckboxes" = false;

    # Disable Firefox AI features.
    "browser.ai.control.default" = "blocked";
    "browser.ml.enable" = false;
    "browser.ml.chat.enabled" = false;
    "browser.ml.chat.menu" = false;
    "browser.tabs.groups.smart.enabled" = false;
    "browser.ml.linkPreview.enabled" = false;

    # Instant fullscreen.
    "full-screen-api.transition-duration.enter" = "0 0";
    "full-screen-api.transition-duration.leave" = "0 0";
    "full-screen-api.warning.timeout" = 0;

    # Disable cosmetic animations.
    "toolkit.cosmeticAnimations.enabled" = false;
    "browser.download.animateNotifications" = false;
    "browser.download.manager.addToRecentDocs" = false;
    "browser.download.open_pdf_attachments_inline" = true;

    # Hardware acceleration.
    "media.ffmpeg.vaapi.enabled" = true;

    # Smooth scrolling.
    "general.smoothScroll" = true;

    # Match the active palette instead of forcing dark mode.
    "ui.systemUsesDarkTheme" = if isDark then 1 else 0;
    "layout.css.prefers-color-scheme.content-override" = if isDark then 0 else 1;
    "browser.in-content.dark-mode" = isDark;
    "browser.theme.content-theme" = if isDark then 0 else 1;
    "browser.theme.toolbar-theme" = if isDark then 0 else 1;
    "extensions.activeThemeID" =
      if isDark then "firefox-compact-dark@mozilla.org" else "firefox-compact-light@mozilla.org";
    "browser.privateWindowSeparation.enabled" = false;
    "sidebar.revamp" = false;
    "sidebar.verticalTabs" = false;
  };

  sideberySettings = {
    # Visual style.
    theme = "proton";
    colorScheme = if isDark then "dark" else "light";
    density = "compact";
    fontSize = "m";
    animations = true;
    animationSpeed = "fast";

    # Navigation bar.
    navBarLayout = "horizontal";
    navBarInline = true;
    navBarSide = "left";
    navBtnCount = true;
    hideEmptyPanels = true;
    hideDiscardedTabPanels = false;
    navSwitchPanelsWheel = true;

    # Pinned tabs.
    pinnedTabsPosition = "panel";
    pinnedTabsList = false;
    pinnedNoUnload = false;
    pinnedNoUnloadExplicit = false;
    pinnedForcedDiscard = true;
    tabPinnedMiddleClick = "discard";

    # Tab tree.
    tabsTree = true;
    tabsTreeLimit = "none";
    autoFoldTabs = true;
    autoFoldTabsExcept = "1";
    autoExpandTabs = false;
    rmChildTabs = "folded";
    tabsLvlDots = true;
    discardFolded = true;
    discardFoldedDelay = 0;
    tabsTreeBookmarks = true;
    treeRmOutdent = "branch";

    # Tab behaviour.
    moveNewTab = "last_child";
    moveNewTabParent = "last_child";
    activateLastTabOnPanelSwitching = true;
    activateLastTabOnPanelSwitchingLoadedOnly = true;
    switchPanelAfterSwitchingTab = "always";
    scrollPanelAfterSwitchingTab = "always";
    activateAfterClosing = "next";
    activateAfterClosingNoFolded = true;
    activateAfterClosingNoDiscarded = true;
    scrollThroughTabs = "panel";
    scrollThroughTabsSkipDiscarded = true;
    tabWarmupOnHover = false;
    tabDoubleClick = "close";
    tabsSecondClickActPrev = true;
    tabRmBtn = "hover";
    showNewTabBtns = false;
    previewTabs = true;
    forceDiscard = true;
    tabsReloadLimit = 5;
    tabsReloadLimitNotif = true;

    # Scrollbars and search.
    nativeScrollbars = true;
    nativeScrollbarsThin = true;
    searchBarMode = "dynamic";
    searchPanelSwitch = "same_type";
  };
}
