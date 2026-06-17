#!/bin/bash
set -e

echo "[*] Starting OpenFortiVPN..."

openfortivpn "${FORTIVPN_HOST}:${FORTIVPN_PORT}" \
  --username="${FORTIVPN_USER}" \
  --password="${FORTIVPN_PASS}" \
  ${FORTIVPN_TRUSTED_CERT:+--trusted-cert="${FORTIVPN_TRUSTED_CERT}"} \
  &

VPN_PID=$!

echo "[*] Waiting for VPN tunnel interface (ppp0)..."
for i in $(seq 1 30); do
  if ip link show ppp0 &>/dev/null 2>&1; then
    echo "[+] VPN tunnel is up."
    break
  fi
  if [ "$i" -eq 30 ]; then
    echo "[!] VPN tunnel did not come up in time. Check credentials."
    exit 1
  fi
  sleep 1
done

echo "[+] Container ready. SSH ProxyCommand via netcat is available."

# Keep the container alive by waiting on the VPN process
wait $VPN_PID
