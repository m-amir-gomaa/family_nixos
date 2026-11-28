# Family Desktop (`noha`) — Engineering & Troubleshooting Notes

**Host**: HP EliteDesk 705 G4 SFF · **OS**: NixOS 26.05 (Yarara) · **Desktop**: GNOME 50 (Wayland)
**Live NixOS Config**: `/home/noha/nixos` (`git@github.com:m-amir-gomaa/family_nixos.git`, symlinked from `/etc/nixos`)
**Rebuild Command**: `sudo nixos-rebuild switch --flake 'path:/home/noha/nixos#nixos'` (Zsh alias: `nr`)
**Neovim Repo**: `/home/noha/nvim` (`git@github.com:m-amir-gomaa/nvim.git`, symlinked from `~/.config/nvim`)

---

## 1. Exact Ubuntu 24.04 LTS LibreOffice Writer (`24.2.7.2`) — Single-Instance Setup

### Why We Run Ubuntu 24.04's Exact `LibreOffice Writer 24.2.7.2`
- The organic Qira'at and Tajweed documents in `/home/noha/Desktop/noha_backup_الفلاشة/أصحاب الصلة` and `/home/noha/Desktop/noha_backup_الفلاشة/الاتقان` were authored on **Ubuntu 24.04 LTS (`LibreOffice 24.2`)** using Ubuntu 24.04's static `.deb` Noto Arabic fonts (`fonts-noto-ui-core_20201225-2build1_all.deb` and `fonts-noto-core_20201225-2build1_all.deb`), `Amiri`, `Liberation`, and `Noto Nastaliq Urdu`.
- NixOS `26.05` ships `LibreOffice 26.2` and a newer Variable `NotoSansArabicUI.ttf` (`2026.05.01`) whose slightly taller vertical metrics caused ultra-tight 1-page landscape tables (`١٢-د- تابع المتقاربان .docx` and `١٦- حكم التقاء الساكنين.docx`) to wrap onto 2 pages.
- Running Ubuntu 24.04's exact `libreoffice-writer` (`4:24.2.7-0ubuntu0.24.04.7` -> `LibreOffice 24.2.7.2 420(Build:2)`) together with Ubuntu 24.04's exact `.deb` font stack gives 100% layout, margin, glyph, and page-count parity.

### Single-Instance Architecture (Zero Version or Lock Conflicts)
1. **No Host NixOS LibreOffice & No Extra LibreOffice Apps**:
   - Host `pkgs.libreoffice` is intentionally omitted from `/home/noha/nixos/configuration.nix` so two different LibreOffice builds (`host=nixos` vs `host=ubuntu-24-04`) never compete over `/home/noha/.config/libreoffice/4/.lock`.
   - Inside the `ubuntu-24-04` Distrobox container (`docker.io/library/ubuntu:24.04`), `libreoffice-calc`, `libreoffice-impress`, `libreoffice-draw`, and `libreoffice-math` are purged — **only `libreoffice-writer` is installed**.
2. **Seamless Host Integration**:
   - `/run/current-system/sw/bin/libreoffice` and `/run/current-system/sw/bin/soffice` are thin wrappers in `configuration.nix` forwarding directly to `distrobox-enter -n ubuntu-24-04 -- libreoffice/soffice`.
   - `/home/noha/.local/share/applications/ubuntu-24-04-libreoffice-writer.desktop` (`Name=LibreOffice Writer`) is the **only** LibreOffice `.desktop` launcher on the system and is registered in `xdg.mime.defaultApplications` and `~/.config/mimeapps.list` as the default handler for `.docx`, `.odt`, `.doc`, and `.rtf`.
3. **Arabic, Qira'at & Profile Configuration**:
   - Installed inside `ubuntu-24-04` and/or `/home/noha/nixos/modules/arabic-fonts.nix`: Ubuntu 24.04 `.deb` Noto/Amiri/Liberation/DejaVu/Scheherazade/KACST/Arabeyes fonts, 13 hash-pinned King Fahd Quran Printing Complex (`KFGQPC`) Qira'at & Arabic Symbols fonts, `libreoffice-gtk3`, `libreoffice-l10n-ar`, `hunspell-ar`, `default-jre`, and `CiteQuran-v3.0.oxt` (`Quran` menu; `.oxt` saved at `~/Documents/CiteQuran-v3.0.oxt`).
   - `~/.config/libreoffice` and the `/run/current-system/sw/bin/{libreoffice,soffice}` wrappers set **Arabic (`ar` / `ar_EG.UTF-8`) navigation/UI exclusively inside LibreOffice Writer** (while the rest of NixOS/GNOME remains in English `en_US.UTF-8`), enable Complex Text Layout (`ar-EG`), and use centimeter (`cm`) horizontal and vertical rulers.
4. **Calibre & ArtCraft**:
   - `ebook-convert` is pure upstream `pkgs.calibre` (no custom wrapper).
   - All 13 `ArtCraft` apps (`wordcraft`, `pdfcraft`, etc.) remain installed on the side with full system fonts mounted.

---

## 2. Font & Icon Guardrails (`/home/noha/nixos/modules/arabic-fonts.nix`)

### Critical Rule: Never Use Nerd Font `Propo` as Primary `sans-serif` or `serif`
- **What broke Wikipedia**: Putting `NotoSans Nerd Font Propo` / `NotoSerif Nerd Font Propo` first in `defaultFonts.sansSerif` / `serif` caused ragged word and digit spacing (`From  Wikipedia`, `1 9 t h`, `2 4 languages`) on web pages because Nerd Fonts' `--variable-width-glyphs` patcher alters space/kern tables in proportional fonts.
- **Correct Standardized Setup**:
  - Primary proportional fonts MUST remain **unpatched** `Noto Sans` and `Noto Serif` (paired with Ubuntu 24.04's static `Noto Sans Arabic` / `Noto Sans Arabic UI`, `Noto Naskh Arabic`, `Amiri`, `Scheherazade New`).
  - Primary monospace font is `JetBrainsMono Nerd Font` (paired with `Kawkab Mono` and `Symbols Nerd Font Mono`).
  - `Symbols Nerd Font` (`pkgs.nerd-fonts.symbols-only`) is appended in Fontconfig `<prefer>` / `<match>` rules so GTK/Qt/Pango/terminal UIs get every Nerd Font v3 icon without touching proportional Latin kerning.
  - Do **not** alias `Traditional Arabic` to `Amiri` or inject `IBM Plex Sans Arabic` into generic `sans-serif`/`serif` ahead of Noto, as doing so alters line heights in existing Ubuntu 24.04 LibreOffice documents.

---

## 3. Terminal & Neovim Arabic + Icons (`~/nvim` & WezTerm / Kitty / GNOME Console)

- **Why terminal-wide `bidi_enabled = true` must stay OFF for Neovim splits**:
  Terminal emulators apply BiDi across the entire terminal row, unaware of Neovim vertical window splits (such as `Neo-tree` on the left `|` code buffer on the right). Turning on `bidi_enabled = true` in `~/.config/wezterm/wezterm.lua` scrambles lines containing Arabic across the split border.
- **Correct Neovim Setup (`~/nvim/init.lua` & `lua/custom/plugins/neo-tree.lua`)**:
  - `vim.o.arabicshape = true` shapes Arabic letters, while `<leader>ta` (`:set invarabic`) toggles full RTL editing mode **per Neovim window** without disturbing `Neo-tree` or adjacent splits.
  - `lazy.setup` preserves `/run/current-system/sw/share/nvim/site` in `performance.rtp.paths` so NixOS-compiled Treesitter parsers are always found.
  - `neo-tree.lua` explicitly sets Nerd Fonts v3 `git_status.symbols` (`unstaged = "󰄱"`, `modified = ""`, etc.) because Neo-tree's default `U+F630` was removed in Nerd Fonts v3.

---

## 4. NetworkManager & Blocky DNS Resilience (`/home/noha/nixos/blocky.nix`)

- **Why DNS failed on an earlier generation**:
  1. Switching between `systemd-resolved` and `resolvconf` restarted `NetworkManager` mid-session.
  2. Bootstrapping DoH hostnames (`dns.google`, `cloudflare-dns.com`) over unencrypted UDP/TCP port `53` timed out on Egyptian ISP / mobile USB tethering (`enp2s0f0u6`).
  3. By default, `openresolv` (`resolv_conf_local_only=YES`) truncates `/etc/resolv.conf` after `127.0.0.1`, dropping NetworkManager's DHCP router/tether fallback DNS.
- **Permanent Fix in `blocky.nix`**:
  - `services.resolved.enable = false;` + `systemd.services.NetworkManager.restartIfChanged = false;` (`reloadIfChanged = true`).
  - Blocky uses literal-IP HTTPS `:443` DoH upstreams (`https://1.1.1.1/dns-query`, `https://8.8.8.8/dns-query`, `https://9.9.9.9/dns-query`) and HTTPS `:443` `bootstrapDns` — zero reliance on port `53`.
  - `networking.resolvconf.extraConfig = "resolv_conf_local_only=NO";` keeps `nameserver 127.0.0.1` first AND retains the active link's DHCP DNS second in `/etc/resolv.conf` as a fail-safe fallback.

---

## 5. Everyday Commands & Shortcuts Reference

- **Rebuild NixOS**: `nr` (`sudo nixos-rebuild switch --flake 'path:/home/noha/nixos#nixos'`)
- **Switch Keyboard Layout (English / Arabic)**: `Alt + Shift` or `Super + Space`
- **LibreOffice Writer (Ubuntu 24.04 LTS `24.2.7.2`)**: Launch `LibreOffice Writer` from GNOME / Files, or run `libreoffice --writer`
- **Default PDF Viewer**: GNOME Document Viewer (`org.gnome.Papers.desktop`); `sioyek` and `pdfcraft` remain installed.
- **Calibre CLI**: `ebook-convert` (pure upstream Calibre)
- **User Screenshot Shortcuts**:
  - `Print` / `Super + Shift + S` / `Super + Shift + A` -> Interactive region / window / screen screenshot UI
  - `Shift + Print` / `Super + Print` -> Instant full-screen screenshot to `~/Pictures/Screenshots`
  - `Alt + Print` -> Instant active-window screenshot
  - `Ctrl + Shift + Alt + R` -> Screen recording UI
- **Agent / CLI Screenshot Tool**: `take-screenshot out.png` (live Wayland desktop), `take-screenshot --crop X Y W H out.png`, or `take-screenshot --url https://... --browser firefox out.png`
