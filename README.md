# singbox-onering

> **sing-box** dengan patch OneRing SNI — bypass DPI tanpa domain pointing ke Cloudflare.

```
onering:REAL_DOMAIN:BUG_DOMAIN
   ↓                    ↓
TLS SNI             TCP / server
(real milikmu)      (CDN/bug gratis)
```

ISP hanya melihat koneksi ke CDN publik. Server menerima TLS dengan SNI domain kamu sendiri.

---

<div align="center">

| | |
|---|---|
| 👨‍💻 **Developer** | JhopanStore |
| 🔧 **Engine** | [SagerNet/sing-box](https://github.com/SagerNet/sing-box) |
| 💡 **Credit metode** | [dharak36/xray-onering](https://github.com/dharak36/xray-onering) |
| 📦 **Base default** | sing-box `v1.11.0` |
| 📄 **Lisensi kit** | MIT |

</div>

---

## ⬇️ Download Prebuilt Binary

**👉 https://github.com/jhopan/singbox-onering/releases**

| File | OS | Perangkat |
|---|---|---|
| `sing-box.linux.arm64.onering` | Linux ARM64 | OpenWrt / STB / Raspberry Pi / VPS ARM |
| `sing-box.linux.amd64.onering` | Linux x64 | VPS / server / desktop Linux |
| `sing-box.linux.armv7.onering` | Linux ARMv7 | OpenWrt 32-bit / router lama |
| `sing-box.windows.amd64.onering.exe` | Windows x64 | Desktop / laptop Windows |
| `sing-box.windows.arm64.onering.exe` | Windows ARM64 | Surface / Snapdragon PC |
| `SHA256SUMS.txt` | — | verifikasi integritas |

```bash
sha256sum -c SHA256SUMS.txt
```

---

## 🔬 Cara Kerja OneRing

```
Config:  server_name = "onering:neva.jhopanstore.my.id:support.zoom.us"
                                  ┌─────────────┘         └──────────────┐
                                  │ real domain                bug domain │
                                  ▼                                       ▼
          TLS SNI ──────► neva.jhopanstore.my.id    TCP ──────► support.zoom.us IP
```

**Patch** di `common/tls/std_client.go` + `utls_client.go` — dua titik terpusat yang dipakai **semua protocol** sing-box:

```go
// OneRing: onering:real:bug → SNI = real domain
if real, _ := ParseOneRing(serverName); real != "" {
    serverName = real
}
```

**Protocol yang didukung** (semua yang pakai TLS outbound):

| Protocol | ✅ |
|---|---|
| VLESS | ✅ |
| VMess | ✅ |
| Trojan | ✅ |
| Hysteria / Hysteria2 | ✅ |
| TUIC | ✅ |
| AnyTLS | ✅ |
| ShadowTLS | ✅ |
| + semua protocol sing-box lainnya | ✅ |

---

## 📦 Isi Repo

```
singbox-onering/
├── onering.patch   ← patch std_client + utls_client (+8 baris)
├── onering.go      ← ParseOneRing() — file baru di common/tls
├── apply.sh        ← pilih versi → clone sing-box → apply patch
├── build.sh        ← --ver VER → apply + build binary
├── verify.sh       ← cek patch / tree / binary
├── LICENSE         ← MIT © JhopanStore
└── README.md

# setelah build (gitignored):
sing-box/           ← source tree yang diunduh + dipatch
dist/               ← binary output
```

---

## 🛠️ Build dari Source

### Syarat

| Syarat | Info |
|---|---|
| Go 1.24+ | cek: `go version` |
| Git | untuk clone sing-box base |
| Internet | saat pertama `apply.sh` |
| Windows | gunakan Git Bash atau WSL |

### Satu Perintah (Recommended)

```bash
bash build.sh --ver v1.11.0 all           # semua platform utama
bash build.sh --ver v1.11.0 linux-arm64   # hanya arm64
bash build.sh -v 1.11.0 windows-amd64    # Windows
bash build.sh --force --ver v1.12.0 all  # paksa re-clone versi baru
```

### Dua Langkah

```bash
bash apply.sh v1.11.0    # unduh + patch
bash build.sh linux-arm64
```

### Semua Target

| Target | Platform | Gunakan untuk |
|---|---|---|
| `host` | OS sekarang | test lokal |
| `linux-arm64` | Linux ARM64 | OpenWrt / STB / Pi / VPS ARM |
| `linux-amd64` | Linux x64 | VPS / server |
| `linux-arm` | Linux ARMv7 | OpenWrt 32-bit (GOARM=7) |
| `windows-amd64` | Windows x64 | desktop |
| `windows-arm64` | Windows ARM | Surface / Snapdragon |
| `all` | arm64+amd64+win64 | release bundle |
| `custom GOOS GOARCH` | bebas | macOS, FreeBSD, dll |

### Manajemen Versi

```bash
bash apply.sh --list                         # lihat tag sing-box terbaru
bash build.sh --force --ver v1.12.0 all     # naik versi
bash verify.sh
./dist/sing-box.linux.amd64.onering version
```

---

## ⚙️ Config sing-box

### VLESS + WebSocket + TLS

```json
{
  "outbounds": [{
    "type": "vless",
    "server": "support.zoom.us",
    "server_port": 443,
    "uuid": "UUID-KAMU",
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

### Trojan + TLS

```json
{
  "outbounds": [{
    "type": "trojan",
    "server": "support.zoom.us",
    "server_port": 443,
    "password": "PASSWORD",
    "tls": {
      "enabled": true,
      "server_name": "onering:neva.jhopanstore.my.id:support.zoom.us"
    }
  }]
}
```

| Field | Isi | Keterangan |
|---|---|---|
| `server` | bug domain | TCP dial target |
| `server_name` | `onering:REAL:BUG` | format OneRing |
| WS `Host` | real domain | header WebSocket |

---

## 🚀 Deploy

### VPS / Server Linux

```bash
scp dist/sing-box.linux.amd64.onering root@SERVER:/usr/local/bin/sing-box
ssh root@SERVER 'chmod +x /usr/local/bin/sing-box && sing-box version'
```

### OpenWrt ARM64

```bash
scp dist/sing-box.linux.arm64.onering root@192.168.1.1:/tmp/sing-box
ssh root@192.168.1.1 '
  cp /usr/bin/sing-box /usr/bin/sing-box.bak
  mv /tmp/sing-box /usr/bin/sing-box && chmod +x /usr/bin/sing-box
  sing-box version
'
```

### Windows

```bat
dist\sing-box.windows.amd64.onering.exe run -c config.json
```

---

## 🔄 Update ke Versi Baru

```bash
bash apply.sh --list
bash build.sh --force --ver v1.x.y all
bash verify.sh
```

**Jika patch conflict:**

```bash
cd sing-box
git apply --reject ../onering.patch
# edit manual common/tls/std_client.go + utls_client.go
# tambah ParseOneRing call setelah serverName di-set
git add common/tls/
git commit -m "OneRing"
git diff HEAD~1 common/tls/std_client.go common/tls/utls_client.go > ../onering.patch
cd .. && bash build.sh all
```

---

## 🌐 Ekosistem OneRing

| Repo | Engine | Config key |
|---|---|---|
| [xray-onering](https://github.com/jhopan/xray-onering) | Xray-core | `serverName` |
| **[singbox-onering](https://github.com/jhopan/singbox-onering)** ← kamu di sini | sing-box | `server_name` |
| [clash-onering](https://github.com/jhopan/clash-onering) | Mihomo/Clash | `servername` / `sni` |

---

## 📜 Credits & Lisensi

| | |
|---|---|
| 👨‍💻 Developer kit | **JhopanStore** |
| 💡 Metode OneRing | [dharak36/xray-onering](https://github.com/dharak36/xray-onering) |
| ⚙️ Engine | [SagerNet/sing-box](https://github.com/SagerNet/sing-box) — GPL-3.0 |

**Kit ini** (patch, script, docs): **MIT License** © JhopanStore  
**Binary hasil build**: mengandung sing-box (GPL-3.0 upstream)
