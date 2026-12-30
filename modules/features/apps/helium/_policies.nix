# Pure Helium enterprise policies.
{ lib, enableCustomStartpage }:
let
  # Enterprise policies. Unknown keys are ignored by Chromium. The home
  # button uses the same page as --custom-ntp.
  startupPolicies = lib.optionalAttrs enableCustomStartpage {
    HomepageIsNewTabPage = true;
    ShowHomeButton = true;
  };

  defaultPolicies = {
    # Startup.
    RestoreOnStartup = 1; # Restore the last session.
    DefaultBrowserSettingEnabled = false;

    # Search.
    DefaultSearchProviderEnabled = true;
    DefaultSearchProviderName = "DuckDuckGo";
    DefaultSearchProviderKeyword = "ddg";
    DefaultSearchProviderSearchURL = "https://duckduckgo.com/?q={searchTerms}";
    DefaultSearchProviderIconURL = "https://duckduckgo.com/favicon.ico";
    DefaultSearchProviderEncodings = [ "UTF-8" ];
    SearchSuggestEnabled = false;

    # Telemetry and experiments.
    MetricsReportingEnabled = false;
    ChromeVariations = 2; # Disable all variations.
    UserFeedbackAllowed = false;
    CloudReportingEnabled = false;
    SafeBrowsingExtendedReportingEnabled = false;
    UrlKeyedAnonymizedDataCollectionEnabled = false;
    PromotionalTabsEnabled = false;
    BackgroundModeEnabled = false;
    BrowserSignin = 0; # Disable sign in.
    SyncDisabled = true;
    # Keep local Safe Browsing, but skip remote checks.
    SafeBrowsingProtectionLevel = 1;
    HideWebStoreIcon = true;

    # Memory and background work. Memory Saver discards idle tabs and
    # reloads them on return, which is the largest saving with a restored
    # session. Cast is disabled as a feature above, so drop it here too.
    HighEfficiencyModeEnabled = true;
    EnableMediaRouter = false;

    # Network and privacy.
    NetworkPredictionOptions = 2; # Never prefetch.
    DnsOverHttpsMode = "off";
    BuiltInDnsClientEnabled = false;
    DNSInterceptionChecksEnabled = false;
    BlockThirdPartyCookies = true;
    PrivacySandboxAdTopicsEnabled = false;
    PrivacySandboxSiteEnabledAdsEnabled = false;
    PrivacySandboxAdMeasurementEnabled = false;
    PrivacySandboxPromptEnabled = false;
    PrivacySandboxRelatedWebsiteSetsEnabled = false;

    # Bitwarden handles passwords and autofill.
    PasswordManagerEnabled = false;
    AutofillAddressEnabled = false;
    AutofillCreditCardEnabled = false;

    # Ask by default. Blocking (2) refuses the request without a prompt,
    # which breaks sites that save files through the File System Access
    # API: the write is denied and the download never starts. Firefox has
    # no such API, falls back to a plain download, and works.
    DefaultNotificationsSetting = 1;
    DefaultGeolocationSetting = 1;
    DefaultSensorsSetting = 1;
    DefaultSerialGuardSetting = 1;
    DefaultWebBluetoothGuardSetting = 1;
    DefaultWebUsbGuardSetting = 1;
    DefaultClipboardSetting = 1;
    DefaultFileSystemReadGuardSetting = 1;
    DefaultFileSystemWriteGuardSetting = 1;
    DefaultLocalFontsSetting = 1;
    DefaultWindowManagementSetting = 1;
    AutoplayAllowed = false;

    # Security.
    HttpsOnlyMode = "force_enabled";
    PromptForDownloadLocation = true;
    DeveloperToolsAvailability = 0; # Allow DevTools.
  };
in
defaultPolicies // startupPolicies
