#!/bin/bash
# Usage: ~/yocto/set-secrets.sh "WiFi Network Name"
# Prompts (hidden) for the WiFi password and a new Pi root password; stores only hashes in ~/yocto/secrets.
set -euo pipefail
SSID="${1:?usage: $0 \"WiFi Network Name\"}"
S=/mnt/yocto/work/secrets; umask 077
while :; do
  read -rs -p "WiFi password for \"$SSID\": " P1; echo
  read -rs -p "Again: " P2; echo
  [ "$P1" != "$P2" ] && { echo "Didn't match, try again."; continue; }
  [ ${#P1} -lt 8 ] || [ ${#P1} -gt 63 ] && { echo "WiFi passwords are 8-63 characters, try again."; continue; }
  break
done
printf '%s\n' "$P1" | wpa_passphrase "$SSID" | grep -v '#psk=' > "$S/wifi.conf"; unset P1 P2
grep -q '^\s*psk=[0-9a-f]\{64\}$' "$S/wifi.conf" && echo "WiFi saved for \"$SSID\"."
echo "Now choose a NEW password for logging into the Pi as root (nothing shows while typing):"
openssl passwd -6 > "$S/root-pw.hash"
grep -q '^\$6\$' "$S/root-pw.hash" && echo "Root password saved."
rm -f /mnt/yocto/work/wifi.conf   # stray copy from earlier that held the WiFi password in plain text
