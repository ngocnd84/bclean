#!/bin/bash
# Mở từng màn hình của Bclean trên iPhone ảo và chụp lại (tiếng Việt).
UDID=$1
B=vn.bentic.bclean
mkdir -p shots

shot() {
  local name=$1 wait=$2; shift 2
  xcrun simctl terminate "$UDID" $B 2>/dev/null
  xcrun simctl launch "$UDID" $B -AppleLanguages "(vi)" -AppleLocale vi_VN "$@" >/dev/null
  sleep "$wait"
  xcrun simctl io "$UDID" screenshot "shots/$name.png" >/dev/null && echo "📸 $name"
}

shot 01-onboarding 5
shot 02-dashboard 15 -uiSkipOnboarding YES
shot 03-smartclean 10 -uiSkipOnboarding YES -uiScreen smartclean
shot 04-duplicates 10 -uiSkipOnboarding YES -uiScreen duplicates
shot 05-similar 10 -uiSkipOnboarding YES -uiScreen similar
shot 06-heic 10 -uiSkipOnboarding YES -uiScreen heic
shot 07-screenshots 10 -uiSkipOnboarding YES -uiScreen screenshots
shot 08-swipe 8 -uiSkipOnboarding YES -uiScreen swipe
shot 09-videos 8 -uiSkipOnboarding YES -uiScreen videos
shot 10-paywall 8 -uiSkipOnboarding YES -uiScreen paywall
shot 11-settings 6 -uiSkipOnboarding YES -uiScreen settings
