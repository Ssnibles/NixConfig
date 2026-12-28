# shellcheck shell=bash
# Trim a FiiO JM21 (Android 13) down to a music player over adb.
#
# Packages are disabled for user 0 only and stay installed, so `restore` puts
# everything back. Settings changed here are listed in restore_settings.

set -euo pipefail

# Play Store, Play Services and Google Services Framework. They have to stay
# enabled for the store to install and update apps, so they are held back with
# app ops instead: on demand only, never in the background.
store_packages=(
  com.android.vending
  com.google.android.gms
  com.google.android.gsf
)

# Google extras that the store does not need. Sync adapters and contact keys
# only talk to an account that no longer syncs.
google_packages=(
  com.android.chrome
  com.google.android.apps.nbu.files
  com.google.android.contactkeys
  com.google.android.tts
  com.google.android.verifier
  com.google.android.syncadapters.calendar
  com.google.android.syncadapters.contacts
)

# Framework extras with no use on a device that never leaves the house: ads and
# privacy sandbox, test shells, wallpaper pickers, carrier and emergency-alert
# apps, screensavers and the onboarding wizards.
aosp_packages=(
  com.android.adservices.api
  com.android.bluetoothmidiservice
  com.android.bookmarkprovider
  com.android.carrierconfig
  com.android.carrierconfig.overlay.common
  com.android.cellbroadcastreceiver.module
  com.android.cellbroadcastreceiver.overlay.common
  com.android.cellbroadcastservice
  com.android.companiondevicemanager
  com.android.cts.ctsshim
  com.android.cts.priv.ctsshim
  com.android.dreams.basic
  com.android.hotspot2.osulogin
  com.android.managedprovisioning
  com.android.nearby.halfsheet
  com.android.ondevicepersonalization.services
  com.android.providers.blockednumber
  com.android.providers.userdictionary
  com.android.remoteprovisioner
  com.android.se
  com.android.settings.intelligence
  com.android.smspush
  com.android.storagemanager
  com.android.traceur
  com.android.wallpaper.livepicker
  com.android.wallpaperbackup
  com.android.wallpapercropper
  com.android.theme.font.notoserifsource
)

# Statistics, telemetry and cellular leftovers. The SoC is shared with phones,
# so these ship enabled even though this player has no modem or SIM slot.
qualcomm_packages=(
  com.qti.qualcomm.mstatssystemservice
  com.qualcomm.location
  com.qualcomm.location.XT
  com.qualcomm.qti.biometrics.fingerprint.service
  com.qualcomm.qti.devicestatisticsservice
  com.qualcomm.qti.qms.service.connectionsecurity
  com.qualcomm.qti.xrcb
  com.qualcomm.qti.xrvd.service
  com.qualcomm.wfd.service
  com.quicinc.voice.activation
  vendor.qti.data.txpwradmin
  vendor.qti.hardware.cacert.server
  vendor.qti.imsdatachannel
  vendor.qti.imsrcs
  vendor.qti.iwlan
  vendor.qti.qesdk.sysservice
)

# FiiO extras. The music app, EQ, device vendor hooks, sleep timer and cassette
# shell are left alone because the player needs them.
fiio_packages=(
  com.android.aboutfiio
  com.android.fiio.scrcpy
  com.android.fiioupdate
  com.fiio.market
)

all_packages=(
  "${google_packages[@]}"
  "${aosp_packages[@]}"
  "${qualcomm_packages[@]}"
  "${fiio_packages[@]}"
)

# Apps that stay installed and startable but must not run on their own.
background_restricted=(
  dev.bikram.obtainx
  dev.nori.music
)

usage() {
  cat <<'EOF'
usage: jm21-debloat <command>

  apply    disable the bloat packages, the store stack and the animation settings
  restore  re-enable every package in the list and put settings back
  status   show which packages are currently disabled

  store on|off  enable or disable Play Store, Play Services and GSF together

Set DRY_RUN=1 to print the commands without running them.
EOF
}

require_device() {
  local state
  state=$(adb get-state 2>/dev/null || true)
  if [[ $state != device ]]; then
    echo "no authorised adb device (state: ${state:-none})" >&2
    echo "connect the player and accept the USB debugging prompt" >&2
    exit 1
  fi
}

is_installed() {
  adb shell pm list packages "$1" | tr -d '\r' | grep -qx "package:$1"
}

disable_package() {
  local pkg=$1
  if ! is_installed "$pkg"; then
    return 0
  fi
  if [[ ${DRY_RUN:-0} == 1 ]]; then
    echo "would disable $pkg"
    return 0
  fi
  if adb shell pm disable-user --user 0 "$pkg" >/dev/null 2>&1; then
    echo "disabled $pkg"
  else
    echo "failed to disable $pkg" >&2
  fi
}

enable_package() {
  local pkg=$1
  if ! is_installed "$pkg"; then
    return 0
  fi
  if [[ ${DRY_RUN:-0} == 1 ]]; then
    echo "would enable $pkg"
    return 0
  fi
  if adb shell pm enable "$pkg" >/dev/null 2>&1; then
    echo "enabled $pkg"
  else
    echo "failed to enable $pkg" >&2
  fi
}

put_setting() {
  if [[ ${DRY_RUN:-0} == 1 ]]; then
    echo "would set $1 $2 $3"
    return 0
  fi
  adb shell settings put "$1" "$2" "$3"
}

# Gboard is the default keyboard. The AOSP one has to become the default before
# Gboard is disabled, or the search fields lose their keyboard.
switch_to_aosp_keyboard() {
  local ime=com.android.inputmethod.latin/.LatinIME
  if [[ ${DRY_RUN:-0} == 1 ]]; then
    echo "would switch the keyboard to $ime"
    return 0
  fi
  adb shell ime enable "$ime" >/dev/null
  adb shell ime set "$ime" >/dev/null
}

# RUN_IN_BACKGROUND is deprecated in favour of RUN_ANY_IN_BACKGROUND, so set
# both and treat the newer one as the result.
block_background() {
  local pkg=$1
  if ! is_installed "$pkg"; then
    return 0
  fi
  if [[ ${DRY_RUN:-0} == 1 ]]; then
    echo "would block background for $pkg"
    return 0
  fi
  adb shell cmd appops set "$pkg" RUN_IN_BACKGROUND ignore >/dev/null 2>&1 || true
  if adb shell cmd appops set "$pkg" RUN_ANY_IN_BACKGROUND ignore >/dev/null 2>&1; then
    echo "blocked background for $pkg"
  else
    echo "failed to block background for $pkg" >&2
  fi
}

allow_background() {
  local pkg=$1
  if ! is_installed "$pkg"; then
    return 0
  fi
  if [[ ${DRY_RUN:-0} == 1 ]]; then
    echo "would unblock background for $pkg"
    return 0
  fi
  adb shell cmd appops set "$pkg" RUN_IN_BACKGROUND default >/dev/null 2>&1 || true
  adb shell cmd appops set "$pkg" RUN_ANY_IN_BACKGROUND default >/dev/null 2>&1 || true
}

apply_settings() {
  switch_to_aosp_keyboard
  disable_package com.google.android.inputmethod.latin

  # Animations and blur are the cheapest wins on a 2.6 GB device.
  put_setting global window_animation_scale 0
  put_setting global transition_animation_scale 0
  put_setting global animator_duration_scale 0
  put_setting global disable_window_blurs 1
  # Stops the framework writing usage and error reports nobody reads.
  put_setting global activity_starts_logging_enabled 0
  put_setting global bug_report 0
  put_setting secure send_action_app_error 0
  put_setting system send_security_reports 0

  # Enter Doze sooner and skip the motion and location sensing delays. The
  # unspecified keys keep their framework defaults.
  put_setting global device_idle_constants \
    "light_after_inactive_to=60000,inactive_to=600000,sensing_to=0,locating_to=0,idle_after_inactive_to=0,idle_pending_to=60000,max_idle_to=21600000"
}

restore_settings() {
  enable_package com.google.android.inputmethod.latin
  put_setting global window_animation_scale 1
  put_setting global transition_animation_scale 1
  put_setting global animator_duration_scale 1
  put_setting global disable_window_blurs 0
  put_setting global activity_starts_logging_enabled 1
  put_setting global bug_report 1
  put_setting secure send_action_app_error 1
  put_setting system send_security_reports 1
  if [[ ${DRY_RUN:-0} == 1 ]]; then
    echo "would reset Doze constants"
  else
    adb shell settings delete global device_idle_constants >/dev/null
  fi
}

cmd_apply() {
  local pkg
  for pkg in "${all_packages[@]}"; do
    disable_package "$pkg"
  done
  cmd_store_off
  for pkg in "${background_restricted[@]}"; do
    block_background "$pkg"
  done
  apply_settings
}

# Play Store, Play Services and GSF only work together, so they are switched as
# a set. GMS is restarted by the system while enabled, so turning the store off
# means disabling the three and stopping them.
cmd_store_on() {
  local pkg
  for pkg in "${store_packages[@]}"; do
    enable_package "$pkg"
    block_background "$pkg"
  done
}

cmd_store_off() {
  local pkg
  for pkg in "${store_packages[@]}"; do
    if [[ ${DRY_RUN:-0} != 1 ]]; then
      adb shell am force-stop "$pkg" >/dev/null 2>&1 || true
    fi
    disable_package "$pkg"
  done
}

cmd_restore() {
  local pkg
  for pkg in "${all_packages[@]}" "${store_packages[@]}"; do
    enable_package "$pkg"
  done
  for pkg in "${store_packages[@]}" "${background_restricted[@]}"; do
    allow_background "$pkg"
  done
  restore_settings
}

cmd_status() {
  local pkg total=0 disabled=0 state
  for pkg in "${all_packages[@]}"; do
    if ! is_installed "$pkg"; then
      continue
    fi
    total=$((total + 1))
    state=$(adb shell pm list packages -d "$pkg" | tr -d '\r')
    if [[ -n $state ]]; then
      disabled=$((disabled + 1))
      echo "disabled  $pkg"
    else
      echo "enabled   $pkg"
    fi
  done
  for pkg in "${store_packages[@]}"; do
    if ! is_installed "$pkg"; then
      continue
    fi
    local op
    op=$(adb shell cmd appops get "$pkg" RUN_ANY_IN_BACKGROUND | tr -d '\r' | head -1)
    echo "store     $pkg ($op)"
  done
  echo "$disabled of $total listed packages are disabled"
}

if [[ $# -lt 1 ]]; then
  usage
  exit 1
fi

require_device

case $1 in
apply) cmd_apply ;;
restore) cmd_restore ;;
status) cmd_status ;;
store)
  case ${2:-} in
  on) cmd_store_on ;;
  off) cmd_store_off ;;
  *)
    echo "usage: jm21-debloat store on|off" >&2
    exit 1
    ;;
  esac
  ;;
-h | --help | help) usage ;;
*)
  echo "unknown command: $1" >&2
  usage
  exit 1
  ;;
esac
