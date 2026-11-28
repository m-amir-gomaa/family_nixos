# Deep Arabic & Multilingual Typography, Fontconfig Shaping, and Browser Preferences
{ config, lib, pkgs, ... }:

{
  # Compile full English + Egyptian Arabic UTF-8 locales in glibc for proper
  # collation, bidi character classification, and HarfBuzz shaping across all apps.
  i18n.supportedLocales = [
    "en_US.UTF-8/UTF-8"
    "ar_EG.UTF-8/UTF-8"
    "C.UTF-8/UTF-8"
  ];

  # ── Comprehensive Arabic + Latin Font Suite ───────────────────────────────
  fonts.packages = with pkgs; [
    # Exact Ubuntu 24.04 LTS (Noble) static Noto Arabic UI, Naskh & Nastaliq .deb fonts
    (runCommand "ubuntu-24-04-noto-arabic-fonts" {
      nativeBuildInputs = [ bintools gnutar zstd xz ];
      notoUiDeb = fetchurl {
        url = "http://archive.ubuntu.com/ubuntu/pool/main/f/fonts-noto/fonts-noto-ui-core_20201225-2build1_all.deb";
        sha256 = "dd53ec41b246ecfffb802e8bcd02318bc0be5698916edb8f3960a018b942cd82";
      };
      notoCoreDeb = fetchurl {
        url = "http://archive.ubuntu.com/ubuntu/pool/main/f/fonts-noto/fonts-noto-core_20201225-2build1_all.deb";
        sha256 = "25999af6e6665266b1f055d351fc5008534e65c9f7bdda1e7fb5a7574c42372f";
      };
    } ''
      mkdir -p work "$out/share/fonts/truetype/ubuntu-noto"
      for deb in "$notoUiDeb" "$notoCoreDeb"; do
        ar p "$deb" data.tar.zst | tar --zstd -xf - -C work
      done
      find work/usr/share/fonts -type f \( -iname "*Arabic*.ttf" -o -iname "*Nastaliq*.ttf" \) \
        -exec install -m644 {} "$out/share/fonts/truetype/ubuntu-noto/" \;
    '')

    # Core Noto families
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji

    # Harmonized Latin + Arabic UI & reading superfamilies
    ibm-plex          # IBM Plex Sans Arabic, IBM Plex Sans, IBM Plex Serif, IBM Plex Mono
    readexpro         # Readex Pro (designed specifically for high-legibility Arabic UI)
    vazir-fonts       # Vazirmatn / Vazir modern Arabic UI sans

    # Top modern Egyptian & Arabic web typefaces (~1.4 MB pinned TTFs instead of 1.2 GiB monorepo)
    (runCommand "arabic-google-webfonts" {
      fonts = [
        (fetchurl { name = "Cairo-Variable.ttf"; url = "https://raw.githubusercontent.com/google/fonts/main/ofl/cairo/Cairo%5Bslnt%2Cwght%5D.ttf"; hash = "sha256-ZnyYcYI5HJH05XovRVsXlPtePubKTvM4Poa7aQ+pyWQ="; })
        (fetchurl { name = "Tajawal-Regular.ttf"; url = "https://raw.githubusercontent.com/google/fonts/main/ofl/tajawal/Tajawal-Regular.ttf"; hash = "sha256-aIKJLaPgNSfV2yu6s7SL3m7y6HikP1ItGk7r2pABChk="; })
        (fetchurl { name = "Tajawal-Medium.ttf"; url = "https://raw.githubusercontent.com/google/fonts/main/ofl/tajawal/Tajawal-Medium.ttf"; hash = "sha256-H/i9lDomHJ3XkGvbGZPKuHttklp/tfhIzbUe0wFTEJA="; })
        (fetchurl { name = "Tajawal-Bold.ttf"; url = "https://raw.githubusercontent.com/google/fonts/main/ofl/tajawal/Tajawal-Bold.ttf"; hash = "sha256-A0Kra3S2vRtLW/e+2kWpc0orMUejHoo6RbajQXpS2dc="; })
        (fetchurl { name = "Almarai-Regular.ttf"; url = "https://raw.githubusercontent.com/google/fonts/main/ofl/almarai/Almarai-Regular.ttf"; hash = "sha256-W1ytM8jlkiCDco0nHNzakflropHxMH7MxPTvcy3BliI="; })
        (fetchurl { name = "Almarai-Bold.ttf"; url = "https://raw.githubusercontent.com/google/fonts/main/ofl/almarai/Almarai-Bold.ttf"; hash = "sha256-BkATkbWzn7zyvAxqbgP6+ZJDXnsBEYOhhhc36ROvhhM="; })
        (fetchurl { name = "Changa-Variable.ttf"; url = "https://raw.githubusercontent.com/google/fonts/main/ofl/changa/Changa%5Bwght%5D.ttf"; hash = "sha256-fE96FNS3CsiBbqjfOgsSeu5MX1r3I5rKKv7MhN3H9NM="; })
        (fetchurl { name = "ElMessiri-Variable.ttf"; url = "https://raw.githubusercontent.com/google/fonts/main/ofl/elmessiri/ElMessiri%5Bwght%5D.ttf"; hash = "sha256-XVjVJZ0qzMy6Oc/+EuEiboi2r8UVDjYF6yqcL+BsyrA="; })
        (fetchurl { name = "ReemKufi-Variable.ttf"; url = "https://raw.githubusercontent.com/google/fonts/main/ofl/reemkufi/ReemKufi%5Bwght%5D.ttf"; hash = "sha256-M+rRmGzUjBOMTZBsnlpjQYdyaEYfl2I0CaIBTeHNSqQ="; })
      ];
    } ''
      mkdir -p "$out/share/fonts/truetype"
      for f in $fonts; do
        cp "$f" "$out/share/fonts/truetype/$(stripHash "$f")"
      done
    '')

    # Classical, literary, and fully vocalized (tashkeel/harakat) Naskh serifs
    amiri             # Bulaq Press Egyptian Naskh standard
    (runCommand "kfgqpc-qiraat-fonts" {
      fonts = [
        (fetchurl { name = "bazzi.7.ttf"; url = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/bazzi/font/bazzi.7.ttf"; sha256 = "7a34ffeef98b57f19e36ed2bea00a2d9dd3bbf7b330c3a6602808ecbef828791"; })
        (fetchurl { name = "doori.9.ttf"; url = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/doori/font/doori.9.ttf"; sha256 = "8a3c14c522ba4ef99d2ece6711ea45c5d7994568d98cf862c448e025592bf746"; })
        (fetchurl { name = "hafs.18.ttf"; url = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/hafs/font/hafs.18.ttf"; sha256 = "a0636e68e375af9552470d67773936f54d536e6586ce2608311b2fe7f9cbec3a"; })
        (fetchurl { name = "hafssmart.8.ttf"; url = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/hafs-smart/font/hafssmart.8.ttf"; sha256 = "18c5641d1a9433499660122eccc6388bf89b9c8b752e5957aff41a2bed2c976b"; })
        (fetchurl { name = "qaloon.10.ttf"; url = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/qaloon/font/qaloon.10.ttf"; sha256 = "95e7f9268fd4ab9f8b79d2ed3827e0c8a78f80195c02c6cbadb97c90d837b1e3"; })
        (fetchurl { name = "qumbul.7.ttf"; url = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/qumbul/font/qumbul.7.ttf"; sha256 = "a9ca4c7b40a7c295236271dd8559caa4ae45cc226c14ab039b5c1021cbc10c9d"; })
        (fetchurl { name = "shouba.8.ttf"; url = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/shouba/font/shouba.8.ttf"; sha256 = "9d13404a4a309f2d08501a15fed39d05baf83d3fa5e77bf43f0aac8c8614e118"; })
        (fetchurl { name = "soosi.9.ttf"; url = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/soosi/font/soosi.9.ttf"; sha256 = "8aaaa595cb13faf1d5f3232d60e74fe7a52a07b4ef84e3570f21b57472dbffcf"; })
        (fetchurl { name = "warsh.10.ttf"; url = "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/warsh/font/warsh.10.ttf"; sha256 = "e6347a1b4cf0ca32e9cb187a7db8c9ecee0d5e384269ca6a943373a34ff747fb"; })
        (fetchurl { name = "Symbols1_Ver02.otf"; url = "https://raw.githubusercontent.com/nuqayah/qpc-fonts/master/various/Symbols1_Ver02.otf"; sha256 = "3f7746014ff9e4124882e66b4f0e2c11629bbc99f3c42be4ea324988f7572809"; })
        (fetchurl { name = "UthmanTN1-Ver10.otf"; url = "https://raw.githubusercontent.com/nuqayah/qpc-fonts/master/various/UthmanTN1%20Ver10.otf"; sha256 = "db229c0b427bd24bbc2aee0b6bd5629c019cbd1b1e1540672d2bc62bff3e53cd"; })
        (fetchurl { name = "UthmanTN1B-Ver10.otf"; url = "https://raw.githubusercontent.com/nuqayah/qpc-fonts/master/various/UthmanTN1B%20Ver10.otf"; sha256 = "33c36b85103d7ffc9191e13244971a0c6b790f559135cd460b464121a564a959"; })
        (fetchurl { name = "UthmanicHafs1-Ver09.otf"; url = "https://raw.githubusercontent.com/nuqayah/qpc-fonts/master/various/UthmanicHafs1%20Ver09.otf"; sha256 = "59e20b2403687a67854fd199861abed3528068c035d2689898465d5faf39bb31"; })
      ];
    } ''
      mkdir -p "$out/share/fonts/kfgqpc"
      for font in $fonts; do
        install -m644 "$font" "$out/share/fonts/kfgqpc/$(stripHash "$font")"
      done
    '')
    scheherazade-new  # SIL OpenType full-diacritic Arabic serif

    # Dedicated Arabic developer & terminal monospace fonts
    kawkab-mono-font  # Kawkab Mono
    vazir-code-font   # Vazir Code

    # Clean Latin UI, Ubuntu 24.04 default fonts & MS Office metric-compatible families
    inter
    roboto
    cantarell-fonts
    liberation_ttf
    dejavu_fonts      # Ubuntu fonts-dejavu-core
    freefont_ttf      # Ubuntu fonts-freefont-ttf (LibreOffice symbol/arrow fallback)
    ubuntu-classic    # Ubuntu fonts-ubuntu
    ubuntu-sans       # Ubuntu 24.04 UI font
    carlito           # Ubuntu fonts-crosextra-carlito (Calibri metric match)
    caladea           # Ubuntu fonts-crosextra-caladea (Cambria metric match)
    kacst             # Ubuntu fonts-kacst (KacstQurn, KacstBook, KacstOffice)

    # Developer Nerd Fonts
    nerd-fonts.jetbrains-mono
    nerd-fonts.noto
    nerd-fonts.hack
    nerd-fonts.symbols-only
  ];

  # ── Fontconfig Rendering & Arabic Fallback Architecture ───────────────────
  fonts.fontconfig = {
    enable = true;

    # Slight hinting is essential for Arabic: full hinting snaps horizontal
    # cursive baseline connections (kashida/ligature joins) onto uneven pixel rows.
    antialias = true;
    hinting = {
      enable = true;
      style = "slight";
      autohint = false;
    };
    subpixel = {
      rgba = "rgb";
      lcdfilter = "default";
    };

    defaultFonts = {
      sansSerif = [
        "Noto Sans"
        "Noto Sans Arabic"
        "Noto Sans Arabic UI"
        "Noto Nastaliq Urdu"
        "Amiri"
        "Symbols Nerd Font"
        "Noto Color Emoji"
      ];
      serif = [
        "Noto Serif"
        "Noto Naskh Arabic"
        "Amiri"
        "Noto Nastaliq Urdu"
        "Scheherazade New"
        "Symbols Nerd Font"
        "Noto Color Emoji"
      ];
      monospace = [
        "JetBrainsMono Nerd Font"
        "Kawkab Mono"
        "Vazir Code"
        "Noto Sans Arabic"
        "Symbols Nerd Font Mono"
        "Noto Color Emoji"
      ];
      emoji = [ "Noto Color Emoji" ];
    };

    # Match Ubuntu 24.04 LTS Arabic font fallback behavior cleanly
    localConf = ''
      <?xml version="1.0"?>
      <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
      <fontconfig>

        <!-- Generic UI families mapped cleanly for Latin, Nerd Font logos, and Arabic -->
        <alias binding="strong">
          <family>system-ui</family>
          <prefer>
            <family>Noto Sans</family>
            <family>Noto Sans Arabic</family>
            <family>Symbols Nerd Font</family>
            <family>Noto Color Emoji</family>
          </prefer>
        </alias>

        <alias binding="strong">
          <family>ui-sans-serif</family>
          <prefer>
            <family>Noto Sans</family>
            <family>Noto Sans Arabic</family>
            <family>Symbols Nerd Font</family>
            <family>Noto Color Emoji</family>
          </prefer>
        </alias>

        <alias binding="strong">
          <family>ui-serif</family>
          <prefer>
            <family>Noto Serif</family>
            <family>Noto Naskh Arabic</family>
            <family>Amiri</family>
            <family>Symbols Nerd Font</family>
            <family>Noto Color Emoji</family>
          </prefer>
        </alias>

        <alias binding="strong">
          <family>ui-monospace</family>
          <prefer>
            <family>JetBrainsMono Nerd Font</family>
            <family>Kawkab Mono</family>
            <family>Vazir Code</family>
            <family>Noto Sans Arabic</family>
            <family>Symbols Nerd Font Mono</family>
            <family>Noto Color Emoji</family>
          </prefer>
        </alias>

        <!-- Language-specific priority when :lang=ar is requested directly -->
        <match target="pattern">
          <test name="lang" compare="contains">
            <string>ar</string>
          </test>
          <test qual="any" name="family">
            <string>sans-serif</string>
          </test>
          <edit name="family" mode="prepend" binding="strong">
            <string>Noto Sans Arabic</string>
            <string>Noto Sans Arabic UI</string>
            <string>Noto Nastaliq Urdu</string>
            <string>Amiri</string>
          </edit>
        </match>

        <match target="pattern">
          <test name="lang" compare="contains">
            <string>ar</string>
          </test>
          <test qual="any" name="family">
            <string>Arial</string>
          </test>
          <edit name="family" mode="prepend" binding="strong">
            <string>Noto Sans Arabic</string>
            <string>Amiri</string>
          </edit>
        </match>

        <match target="pattern">
          <test name="lang" compare="contains">
            <string>ar</string>
          </test>
          <test qual="any" name="family">
            <string>Calibri</string>
          </test>
          <edit name="family" mode="prepend" binding="strong">
            <string>Noto Sans Arabic</string>
            <string>Amiri</string>
          </edit>
        </match>

        <match target="pattern">
          <test name="lang" compare="contains">
            <string>ar</string>
          </test>
          <test qual="any" name="family">
            <string>Liberation Sans</string>
          </test>
          <edit name="family" mode="prepend" binding="strong">
            <string>Noto Sans Arabic</string>
            <string>Amiri</string>
          </edit>
        </match>

        <match target="pattern">
          <test name="lang" compare="contains">
            <string>ar</string>
          </test>
          <test qual="any" name="family">
            <string>serif</string>
          </test>
          <edit name="family" mode="prepend" binding="strong">
            <string>Noto Naskh Arabic</string>
            <string>Amiri</string>
            <string>Scheherazade New</string>
          </edit>
        </match>

        <match target="pattern">
          <test name="lang" compare="contains">
            <string>ar</string>
          </test>
          <test qual="any" name="family">
            <string>Times New Roman</string>
          </test>
          <edit name="family" mode="prepend" binding="strong">
            <string>Noto Naskh Arabic</string>
            <string>Amiri</string>
            <string>Scheherazade New</string>
          </edit>
        </match>

        <match target="pattern">
          <test name="lang" compare="contains">
            <string>ar</string>
          </test>
          <test qual="any" name="family">
            <string>Cambria</string>
          </test>
          <edit name="family" mode="prepend" binding="strong">
            <string>Noto Naskh Arabic</string>
            <string>Amiri</string>
            <string>Scheherazade New</string>
          </edit>
        </match>

        <match target="pattern">
          <test name="lang" compare="contains">
            <string>ar</string>
          </test>
          <test qual="any" name="family">
            <string>Liberation Serif</string>
          </test>
          <edit name="family" mode="prepend" binding="strong">
            <string>Noto Naskh Arabic</string>
            <string>Amiri</string>
            <string>Scheherazade New</string>
          </edit>
        </match>

        <match target="pattern">
          <test name="lang" compare="contains">
            <string>ar</string>
          </test>
          <test qual="any" name="family">
            <string>monospace</string>
          </test>
          <edit name="family" mode="prepend" binding="strong">
            <string>Kawkab Mono</string>
            <string>Vazir Code</string>
            <string>Noto Sans Arabic</string>
          </edit>
        </match>

        <match target="pattern">
          <test name="lang" compare="contains">
            <string>ar</string>
          </test>
          <test qual="any" name="family">
            <string>Courier New</string>
          </test>
          <edit name="family" mode="prepend" binding="strong">
            <string>Kawkab Mono</string>
            <string>Noto Sans Arabic</string>
          </edit>
        </match>

        <match target="pattern">
          <test name="lang" compare="contains">
            <string>ar</string>
          </test>
          <test qual="any" name="family">
            <string>Liberation Mono</string>
          </test>
          <edit name="family" mode="prepend" binding="strong">
            <string>Kawkab Mono</string>
            <string>Noto Sans Arabic</string>
          </edit>
        </match>

        <!-- DOCX default families (Calibri / Cambria) mapped cleanly for mixed Latin + Arabic -->
        <alias>
          <family>Calibri</family>
          <prefer>
            <family>Noto Sans</family>
            <family>Noto Sans Arabic</family>
            <family>Amiri</family>
          </prefer>
        </alias>

        <alias>
          <family>Cambria</family>
          <prefer>
            <family>Noto Serif</family>
            <family>Noto Naskh Arabic</family>
            <family>Amiri</family>
          </prefer>
        </alias>

        <!-- Common Windows / Web / Office sans-serif families used on Arabic websites & DOCX -->
        <alias>
          <family>Tahoma</family>
          <prefer>
            <family>Noto Sans</family>
            <family>Noto Sans Arabic</family>
          </prefer>
        </alias>

        <alias>
          <family>Segoe UI</family>
          <prefer>
            <family>Noto Sans</family>
            <family>Noto Sans Arabic</family>
          </prefer>
        </alias>

        <alias>
          <family>Arial</family>
          <prefer>
            <family>Liberation Sans</family>
            <family>Noto Sans Arabic</family>
          </prefer>
        </alias>

        <alias>
          <family>Helvetica</family>
          <prefer>
            <family>Liberation Sans</family>
            <family>Noto Sans Arabic</family>
          </prefer>
        </alias>

        <alias>
          <family>Verdana</family>
          <prefer>
            <family>Noto Sans</family>
            <family>Noto Sans Arabic</family>
          </prefer>
        </alias>

        <alias>
          <family>Simplified Arabic</family>
          <prefer>
            <family>Noto Sans Arabic</family>
            <family>Noto Naskh Arabic</family>
          </prefer>
        </alias>

        <alias>
          <family>Dubai</family>
          <prefer>
            <family>Readex Pro</family>
            <family>Noto Sans Arabic</family>
          </prefer>
        </alias>

        <!-- Common Windows / Office Arabic serif families -->
        <alias>
          <family>Times New Roman</family>
          <prefer>
            <family>Liberation Serif</family>
            <family>Noto Naskh Arabic</family>
            <family>Amiri</family>
          </prefer>
        </alias>

        <alias>
          <family>Traditional Arabic</family>
          <prefer>
            <family>Noto Sans Arabic UI</family>
            <family>Noto Naskh Arabic</family>
          </prefer>
        </alias>

        <alias>
          <family>Arabic Typesetting</family>
          <prefer>
            <family>Scheherazade New</family>
            <family>Amiri</family>
          </prefer>
        </alias>

        <alias>
          <family>Sakkal Majalla</family>
          <prefer>
            <family>Noto Naskh Arabic</family>
            <family>Amiri</family>
          </prefer>
        </alias>

        <!-- Monospace aliases with Arabic code support -->
        <alias>
          <family>Courier New</family>
          <prefer>
            <family>Liberation Mono</family>
            <family>Kawkab Mono</family>
            <family>Noto Sans Arabic</family>
          </prefer>
        </alias>

        <alias>
          <family>Consolas</family>
          <prefer>
            <family>JetBrainsMono Nerd Font</family>
            <family>Kawkab Mono</family>
            <family>Noto Sans Arabic</family>
          </prefer>
        </alias>

        <!-- Supplement explicit font requests without changing the primary family. -->
        ${lib.concatMapStringsSep "\n" ({ family, symbols }: ''
          <match target="pattern">
            <test qual="any" name="family" compare="eq">
              <string>${family}</string>
            </test>
            <edit name="family" mode="append" binding="weak">
              <string>${symbols}</string>
              <string>Noto Color Emoji</string>
            </edit>
          </match>
        '') (
          map (family: { inherit family; symbols = "Symbols Nerd Font"; }) [
            "Noto Sans" "Noto Sans Arabic" "Noto Serif" "Noto Naskh Arabic"
            "Amiri" "Liberation Sans" "Liberation Serif"
          ] ++ map (family: { inherit family; symbols = "Symbols Nerd Font Mono"; }) [
            "JetBrainsMono Nerd Font" "Kawkab Mono" "Liberation Mono"
          ]
        )}

        <!-- Prefer outlines for text while allowing bitmap color emoji. -->
        <match target="font">
          <test name="family" compare="not_eq">
            <string>Noto Color Emoji</string>
          </test>
          <edit name="embeddedbitmap" mode="assign">
            <bool>false</bool>
          </edit>
        </match>

      </fontconfig>
    '';
  };

  # ── Firefox Per-Script Arabic Typography & WebRender ──────────────────────
  programs.firefox = {
    enable = true;
    preferences = {
      "font.default.ar" = "sans-serif";
      "font.name.sans-serif.ar" = "Noto Sans Arabic";
      "font.name.serif.ar" = "Noto Naskh Arabic";
      "font.name.monospace.ar" = "Kawkab Mono";
      "font.name-list.sans-serif.ar" = "Noto Sans Arabic, IBM Plex Sans Arabic, Readex Pro, Cairo, Tajawal, Symbols Nerd Font, Noto Color Emoji";
      "font.name-list.serif.ar" = "Noto Naskh Arabic, Amiri, Scheherazade New, Symbols Nerd Font, Noto Color Emoji";
      "font.name-list.monospace.ar" = "Kawkab Mono, Vazir Code, JetBrainsMono Nerd Font, Noto Sans Arabic, Symbols Nerd Font Mono, Noto Color Emoji";
      # Unpatched Noto for body text: Nerd Font "Propo" patched families break word/digit spacing on websites.
      "font.name.sans-serif.x-western" = "Noto Sans";
      "font.name.serif.x-western" = "Noto Serif";
      "font.name.monospace.x-western" = "JetBrainsMono Nerd Font";
      "font.name-list.sans-serif.x-western" = "Noto Sans, Noto Sans Arabic, Symbols Nerd Font, Noto Color Emoji";
      "font.name-list.serif.x-western" = "Noto Serif, Noto Naskh Arabic, Amiri, Symbols Nerd Font, Noto Color Emoji";
      "font.name-list.monospace.x-western" = "JetBrainsMono Nerd Font, Kawkab Mono, Symbols Nerd Font Mono, Noto Color Emoji";
      "font.name.sans-serif.x-unicode" = "Noto Sans";
      "font.name.serif.x-unicode" = "Noto Serif";
      "font.name.monospace.x-unicode" = "JetBrainsMono Nerd Font";
      "font.name-list.sans-serif.x-unicode" = "Noto Sans, Noto Sans Arabic, Symbols Nerd Font, Noto Color Emoji";
      "font.name-list.serif.x-unicode" = "Noto Serif, Noto Naskh Arabic, Amiri, Symbols Nerd Font, Noto Color Emoji";
      "font.name-list.monospace.x-unicode" = "JetBrainsMono Nerd Font, Kawkab Mono, Symbols Nerd Font Mono, Noto Color Emoji";
      "font.size.variable.ar" = 16;
      "font.size.monospace.ar" = 14;
      "font.minimum-size.ar" = 12;
      "gfx.webrender.all" = true;
      "intl.accept_languages" = "en-US, en, ar-EG, ar";
    };
  };
}
