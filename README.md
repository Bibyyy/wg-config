# wg-config

A homemade WireGuard VPN. Set up the server, then add clients with a script.

## 1. Set up the server (once)

```sh
sudo apt install wireguard iptables gettext-base qrencode curl
wg genkey               # prints the server private key, copy it
ip route show default   # shows your network interface after "dev"
sudo nano /etc/wireguard/wg0.conf
```

Paste this, replacing the private key and `eth0` (twice) with your network interface:

```ini
[Interface]
PrivateKey = SERVER_PRIVATE_KEY
Address = 10.0.0.1/24
ListenPort = 51820
PostUp = sysctl -w net.ipv4.ip_forward=1
PostUp = iptables -I FORWARD -i %i -j ACCEPT; iptables -I FORWARD -o %i -j ACCEPT; iptables -t nat -A POSTROUTING -s 10.0.0.0/24 -o eth0 -j MASQUERADE
PostDown = iptables -D FORWARD -i %i -j ACCEPT; iptables -D FORWARD -o %i -j ACCEPT; iptables -t nat -D POSTROUTING -s 10.0.0.0/24 -o eth0 -j MASQUERADE
```

Start the VPN, now and at every boot:

```sh
sudo chmod 600 /etc/wireguard/wg0.conf
sudo systemctl enable --now wg-quick@wg0
sudo wg show
```

Then open the port on your router, with one of these:

- in IPv4, give the server a fixed local IP and forward **UDP port 51820** to it
- in IPv6, allow **UDP port 51820** to the server's IPv6 in the firewall

IPv4 works from more networks, but not if your provider shares your IPv4 (the WAN address of the router differs from `curl -4 ifconfig.me`).

## 2. Fill in `.env`

```sh
cp .env.example .env
chmod 600 .env
sudo wg show wg0 public-key   # goes in SERVER_PUBLIC_KEY
nano .env
```

## 3. Keep DuckDNS up to date

Test it, it should print `OK`:

```sh
./duckdns.sh
```

Then run `crontab -e` and add this line to update the IP every 5 minutes (adapt the path):

```
*/5 * * * * ~/wg-config/duckdns.sh >/dev/null 2>&1
```

After changing `IP_VERSION`, clear the old address once, then run the script again:

```sh
source .env
curl "https://www.duckdns.org/update?domains=$DUCKDNS_DOMAIN&token=$DUCKDNS_TOKEN&clear=true"
./duckdns.sh
```

## 4. Add a client

Pick a name and a free IP, starting from `10.0.0.2`:

```sh
./generate.sh phone 10.0.0.2
```

The client is added to the server, without a restart. Then import its config in the WireGuard app:

- on a phone, scan the QR code
- on a PC, fetch the file, for example with `scp user@server:wg-config/out/pc.conf .`

## Remove a client

Delete its `[Peer]` block from `/etc/wireguard/wg0.conf` and its file in `out/`, then run `sudo systemctl restart wg-quick@wg0`.

## Good to know

- Edit `templates/client.conf` to change the client config.
- `.env` and `out/` contain secrets and are ignored by git, do not share them.
