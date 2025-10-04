#!/usr/bin/env bash
set -Eeuo pipefail

MIN_BRIGHTNESS="${MIN_BRIGHTNESS:-20}"
MAX_BRIGHTNESS="${MAX_BRIGHTNESS:-100}"
DAY_K=6500
QDBUS="${QDBUS:-qdbus}"
VERBOSE="${VERBOSE:-false}"

kscreen_doctor_plain() { kscreen-doctor -o | sed -r 's/\x1B\[[0-9;]*[mGKHF]//g'; }

clamp() {
  local val="$1" lo="$2" hi="$3"
  ((val < lo)) && echo "$lo" && return
  ((val > hi)) && echo "$hi" && return
  echo "$val"
}

enabled="$($QDBUS org.kde.KWin /org/kde/KWin/NightLight org.kde.KWin.NightLight.enabled 2>/dev/null || echo false)"
current_k="$($QDBUS org.kde.KWin /org/kde/KWin/NightLight org.kde.KWin.NightLight.currentTemperature 2>/dev/null || echo $DAY_K)"
night_k="$($QDBUS org.kde.KWin /org/kde/KWin/NightLight org.kde.KWin.NightLight.targetTemperature 2>/dev/null || echo 3000)"

if [[ "$enabled" != "true" ]]; then
  target_b="$MAX_BRIGHTNESS"
else
  ((DAY_K <= night_k)) && night_k=$((DAY_K - 1))
  target_b="$(awk -v t="$current_k" -v d="$DAY_K" -v n="$night_k" -v lo="$MIN_BRIGHTNESS" -v hi="$MAX_BRIGHTNESS" '
    BEGIN {
      if (t >= d) { print hi; exit }
      if (t <= n) { print lo; exit }
      frac = (t - n) / (d - n)
      val = lo + frac * (hi - lo)
      print int(val + 0.5)
    }')"
fi

target_b="$(clamp "$target_b" "$MIN_BRIGHTNESS" "$MAX_BRIGHTNESS")"
$VERBOSE && echo "Night Light: $enabled  Temp: ${current_k}K  → Brightness: ${target_b}%"

outputs=($(kscreen_doctor_plain | awk '/^Output:/ {print $3}' | grep -v '^HDMI'))
for out in "${outputs[@]}"; do
  $VERBOSE && echo "Setting $out → ${target_b}%"
  kscreen-doctor "output.${out}.brightness.${target_b}" >/dev/null 2>&1 || echo "⚠️ Failed to set brightness for $out"
done

$VERBOSE && echo "✅ Brightness sync complete."
