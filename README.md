# wg-config

A homemade WireGuard VPN. Set up the server once, then add clients with a script.

## 1. Set up the server

```sh
sudo apt install wireguard iptables gettext-base qrencode curl
wg genkey               # prints the server private key, copy it
ip route show default   # shows your network interface after "dev"
sudo nano /etc/wireguard/wg0.conf
```

Paste this with your private key, and replace `eth0` (4 times) with your interface:

```ini
[Interface]
PrivateKey = SERVER_PRIVATE_KEY
Address = 10.0.0.1/24, fd42:42:42::1/64
ListenPort = 51820
PostUp = sysctl -w net.ipv4.ip_forward=1 net.ipv6.conf.all.forwarding=1
PostUp = iptables -I FORWARD -i %i -j ACCEPT; iptables -I FORWARD -o %i -j ACCEPT; iptables -t nat -A POSTROUTING -s 10.0.0.0/24 -o eth0 -j MASQUERADE
PostUp = ip6tables -I FORWARD -i %i -j ACCEPT; ip6tables -I FORWARD -o %i -j ACCEPT; ip6tables -t nat -A POSTROUTING -s fd42:42:42::/64 -o eth0 -j MASQUERADE
PostDown = iptables -D FORWARD -i %i -j ACCEPT; iptables -D FORWARD -o %i -j ACCEPT; iptables -t nat -D POSTROUTING -s 10.0.0.0/24 -o eth0 -j MASQUERADE
PostDown = ip6tables -D FORWARD -i %i -j ACCEPT; ip6tables -D FORWARD -o %i -j ACCEPT; ip6tables -t nat -D POSTROUTING -s fd42:42:42::/64 -o eth0 -j MASQUERADE
```

Start it, now and at every boot:

```sh
sudo chmod 600 /etc/wireguard/wg0.conf
sudo systemctl enable --now wg-quick@wg0
```

## 2. Open the port on your router

You only need one of these, the same as `IP_VERSION` in `.env`:

- **IPv4**, forward UDP port 51820 to the server, with a fixed local IP
- **IPv6**, allow UDP port 51820 to the server in the firewall

Prefer IPv4, it works from more networks. Use IPv6 if your provider shares your IPv4, which is the case when the WAN address of the router differs from `curl -4 ifconfig.me`.

## 3. Fill in `.env`

```sh
cp .env.example .env
chmod 600 .env
sudo wg show wg0 public-key   # goes in SERVER_PUBLIC_KEY
nano .env
```

## 4. Keep DuckDNS up to date

Run `./duckdns.sh`, it should print `OK`. Then add this line with `crontab -e`:

```
*/5 * * * * ~/wg-config/duckdns.sh >/dev/null 2>&1
```

## 5. Add a client

Pick a name and a free IP, starting from `10.0.0.2`:

```sh
./generate.sh phone 10.0.0.2
```

Scan the QR code with the WireGuard app, or import `out/phone.conf`. Use one config per device, and keep it private.

To remove a client, delete its `[Peer]` block from `/etc/wireguard/wg0.conf` and its file in `out/`, then run `sudo systemctl restart wg-quick@wg0`.

## Troubleshooting

**The server loses its IPv6 after a while.** IPv6 forwarding can make Linux ignore the router advertisements. The fix depends on what manages your network:

- with netplan, add `accept-ra: yes` to the interface
- with systemd-networkd alone, add `IPv6AcceptRA=yes` to the `[Network]` section
- if the kernel handles it, run `sudo sysctl -w net.ipv6.conf.eth0.accept_ra=2`

**The old address stays on DuckDNS after changing `IP_VERSION`.** Clear it once:

```sh
source .env
curl "https://www.duckdns.org/update?domains=$DUCKDNS_DOMAIN&token=$DUCKDNS_TOKEN&clear=true"
./duckdns.sh
```
