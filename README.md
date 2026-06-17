# Containerized FortiVPN SSH Tunnel

> **Context:** Government-approved hosting requiring Fortinet VPN access for all server administration.

This project provides a secure, isolated way to connect to a Fortinet VPN and access a remote VPS via SSH without modifying your host machine's routing table or DNS.

## Prerequisites

- **Docker** and **Docker Compose**
- **PPP support** on the host kernel: either as a module (`modprobe ppp_generic`) or built-in (`CONFIG_PPP=y`).
- **SSH Client** on the host.
- **OpenSSH Format Keys:** If you have PuTTY (`.ppk`) keys, you must convert them to OpenSSH format using `puttygen` before use.

## Quick Start

### 1. Configure Environment
Create a `.env` file from the following template:

```env
# VPN Gateway Info
FORTIVPN_HOST=vpn.yourprovider.com
FORTIVPN_PORT=443
FORTIVPN_USER=your_vpn_username
FORTIVPN_PASS=your_vpn_password

# Trusted Certificate Hash
# If unknown, run 'docker compose up' once to see the required hash in the error logs
FORTIVPN_TRUSTED_CERT=ab:cd:ef:12:34:...

# VPS Info (for reference)
VPS_IP=1.2.3.4
VPS_SSH_USER=deploy
```

### 2. Deploy
The image is automatically built and published to GHCR. You can simply pull and start:

```bash
docker compose pull
docker compose up -d
```

Verify the tunnel is up:
```bash
docker logs fortivpn
```
Look for: `[+] VPN tunnel is up.`

### 3. Configure Local SSH
Add the following to your `~/.ssh/config`:

```ssh
Host client-vps
    HostName 1.2.3.4
    User deploy
    IdentityFile ~/.ssh/your_vps_key
    ProxyCommand docker exec -i fortivpn nc %h %p
    StrictHostKeyChecking no
```

Now you can connect simply with:
```bash
ssh client-vps
```

## Troubleshooting

| Symptom | Cause | Fix |
|---------|-------|-----|
| `Couldn't set tty to PPP discipline` | Lack of permissions for `/dev/ppp` | **Workaround:** Set `privileged: true` in `docker-compose.yml`. |
| `VPN tunnel did not come up` | Wrong credentials or host | Double-check `.env` values. |
| `certificate validation failed` | Missing or wrong cert hash | Copy the hash from the error log and put it in `FORTIVPN_TRUSTED_CERT`. |
| `nc: connection refused` | VPS IP wrong, or VPN not routing | Verify the IP in your SSH config. |

### ⚠️ Security Warning: Privileged Mode
Setting `privileged: true` grants the container full root access to your host kernel. This is often required for `pppd` to work with certain host configurations (like built-in PPP). **Only use this on a trusted private machine.**

## How it Works

1. **Isolation:** `openfortivpn` runs inside a Docker container.
2. **PPP Tunnel:** The container creates a `ppp0` interface using the host's `/dev/ppp`.
3. **Bridge:** Your local SSH client uses `ProxyCommand` to run `netcat` (`nc`) inside the container.
4. **Transparent Routing:** All traffic to the VPS is piped through the container's stdin/stdout, reaching the VPN network without changing your host's global IP.

## Security Notes

- **Credential Safety:** Never commit your `.env` file or SSH keys.
- **Identity:** For the best experience, authorize your personal SSH key (`~/.ssh/id_ed25519`) on the VPS.
