# singbox-onering (JhopanStore)

Build **sing-box** dengan patch SNI OneRing — `onering:REAL:BUG`.

- TCP / address → bug domain (CDN/host gratis)
- TLS SNI → real domain milikmu
- **3 file diubah** di sing-box (`onering.go` baru + patch `std_client` + `utls_client`)
- Kit ini: patch + script saja — bukan fork penuh sing-box

| | |
|---|---|
| **Developer** | **JhopanStore** |
| **Repo** | https://github.com/jhopan/singbox-onering |
| **Engine base** | [SagerNet/sing-box](https://github.com/SagerNet/sing-box) |
| **Credit metode** | [dharak36/xray-onering](https://github.com/dharak36/xray-onering) |
| **Default base** | sing-box `v1.11.0` (bisa diganti) |
| **License kit** | MIT |

---

## Download binary (prebuilt)

> **https://github.com/jhopan/singbox-onering/releases**

| File | Platform | Cocok untuk |
|---|---|---|
| `sing-box.linux.arm64.onering` | Linux ARM64 | OpenWrt / STB / Pi / VPS ARM |
| `sing-box.linux.amd64.onering` | Linux x64 | VPS / server / desktop Linux |
| `sing-box.linux.armv7.onering` | Linux ARMv7 | OpenWrt 32-bit / router lama |
| `sing-box.windows.amd64.onering.exe` | Windows x64 | Desktop / laptop Windows |
| `sing-box.windows.arm64.onering.exe` | Windows ARM64 | Surface / Snapdragon PC |
| `SHA256SUMS.txt` | — | verifikasi integritas |

```bash
sha256sum -c SHA256SUMS.txt
```

---

## Isi repo

```
singbox-onering/
├── onering.patch   # patch std_client + utls_client (+8 baris)
├── onering.go      # ParseOneRing() — file baru di common/tls
├── apply.sh        # pilih versi → clone sing-box → apply
├── build.sh        # --ver → apply + build binary
├── verify.sh       # cek patch / binary
├── LICENSE         # MIT © JhopanStore
└── README.md
```

---

## Syarat build

| Syarat | Keterangan |
|---|---|
| Go 1.24+ | `go version` |
| Git | clone sing-box base |
| Internet | saat pertama `apply.sh` |
| Windows | pakai Git Bash / WSL |

---

## Build

### Satu perintah

```bash
bash build.sh --ver v1.11.0 linux-arm64
bash build.sh -v 1.11.0 all
bash build.sh --force --ver v1.12.0 all
```

### Dua langkah

```bash
bash apply.sh v1.11.0
bash build.sh linux-arm64
```

### Semua platform

```bash
bash build.sh --ver v1.11.0 all
# → dist/sing-box.linux.arm64.onering
# → dist/sing-box.linux.amd64.onering
# → dist/sing-box.windows.amd64.onering.exe
```

Target lain:

```bash
bash build.sh linux-arm        # ARMv7 32-bit
bash build.sh windows-arm64    # Windows ARM
bash build.sh host             # OS sekarang
bash build.sh custom darwin arm64   # macOS
```

### Target lengkap

| Target | Platform |
|---|---|
| `host` | OS sekarang |
| `linux-arm64` | OpenWrt / STB / Pi |
| `linux-amd64` | VPS / Linux |
| `linux-arm` | OpenWrt 32-bit (GOARM=7) |
| `windows-amd64` | Windows x64 |
| `windows-arm64` | Windows ARM |
| `all` | arm64+amd64 linux + win amd64 |
| `custom goos goarch` | bebas |

### Versi sing-box

```bash
bash apply.sh --list          # lihat tag tersedia
bash build.sh --force --ver v1.12.0 all
```

### Verifikasi

```bash
bash verify.sh
./dist/sing-box.linux.amd64.onering version
```

---

## Cara OneRing bekerja di sing-box

```
"server_name": "onering:neva.jhopanstore.my.id:support.zoom.us"
                          │ real domain             │ bug domain
                          ↓                         ↓
TCP connect  ────────────────────────────────► bug domain IP (CDN)
TLS SNI      ────────────────────────────────► real domain
```

Patch ada di `common/tls/std_client.go` dan `utls_client.go`:

```go
// OneRing: onering:real:bug → SNI = real domain
if real, _ := ParseOneRing(serverName); real != "" {
    serverName = real
}
```

---

## Config sing-box

```json
{
  "outbounds": [{
    "type": "vless",
    "server": "support.zoom.us",
    "server_port": 443,
    "uuid": "UUID-MU",
    "tls": {
      "enabled": true,
      "server_name": "onering:neva.jhopanstore.my.id:support.zoom.us",
      "utls": {
        "enabled": true,
        "fingerprint": "chrome"
      }
    },
    "transport": {
      "type": "ws",
      "path": "/vless",
      "headers": {
        "Host": "neva.jhopanstore.my.id"
      }
    }
  }]
}
```

| Field | Value |
|---|---|
| `server` | bug domain (CDN) |
| `server_name` | `onering:REAL:BUG` |
| WS `Host` | real domain |

---

## Deploy

### VPS / server Linux

```bash
scp dist/sing-box.linux.amd64.onering root@SERVER:/usr/local/bin/sing-box
ssh root@SERVER 'chmod +x /usr/local/bin/sing-box && sing-box version'
```

### OpenWrt (arm64)

```bash
scp dist/sing-box.linux.arm64.onering root@ROUTER:/tmp/sing-box
ssh root@ROUTER '
  cp /usr/bin/sing-box /usr/bin/sing-box.bak
  mv /tmp/sing-box /usr/bin/sing-box
  chmod +x /usr/bin/sing-box
  sing-box version
'
```

### Windows

```bat
dist\sing-box.windows.amd64.onering.exe run -c config.json
```

---

## Update ke versi sing-box baru

```bash
bash apply.sh --list
bash build.sh --force --ver vNEW all
bash verify.sh
```

Kalau patch conflict:

```bash
cd sing-box
git apply --reject ../onering.patch
# edit manual std_client.go + utls_client.go
# tambah ParseOneRing call setelah serverName di-set
git add common/tls/
git commit -m "OneRing"
git diff HEAD~1 common/tls/std_client.go common/tls/utls_client.go > ../onering.patch
cd ..
bash build.sh all
```

---

## Perbedaan dari xray-onering

| | xray-onering | singbox-onering |
|---|---|---|
| Engine | Xray-core (XTLS) | sing-box (SagerNet) |
| Patch | 1 file, 28 baris | 3 file (1 baru + 2 patch) |
| Config key | `serverName` | `server_name` |
| uTLS | via fingerprint | native `utls.enabled` |
| Protokol | VLESS/VMess/WS/TLS | semua sing-box protocol |
| Format binary | `xray.*.onering` | `sing-box.*.onering` |

---

## Credits

| | |
|---|---|
| **Developer kit** | **JhopanStore** |
| **Metode OneRing** | [dharak36/xray-onering](https://github.com/dharak36/xray-onering) |
| **Engine** | [SagerNet/sing-box](https://github.com/SagerNet/sing-box) (GPL-3.0) |

Kit ini (script, patch, docs) lisensi **MIT**.  
Binary hasil build mengandung sing-box (GPL-3.0 upstream).
