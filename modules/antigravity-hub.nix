{
  lib,
  stdenv,
  fetchurl,
  asar,
  jq,
  autoPatchelfHook,
  makeWrapper,
  makeDesktopItem,
  copyDesktopItems,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  atk,
  cairo,
  cups,
  dbus,
  expat,
  glib,
  gtk3,
  libdrm,
  libgbm,
  libglvnd,
  libnotify,
  libsecret,
  libuuid,
  libxkbcommon,
  nspr,
  nss,
  pango,
  systemdLibs,
  udev,
  vulkan-loader,
  libX11,
  libXScrnSaver,
  libXcomposite,
  libXcursor,
  libXdamage,
  libXext,
  libXfixes,
  libXi,
  libXrandr,
  libXrender,
  libXtst,
  libxcb,
  libxshmfence,
  libxkbfile,
  xdg-utils,
  zlib,
}:

let
  pname = "antigravity";
  version = "2.35.0";
  executionId = "6394266482769920";

  runtimeLibs = [
    alsa-lib
    at-spi2-atk
    at-spi2-core
    atk
    cairo
    cups
    dbus
    expat
    glib
    gtk3
    libdrm
    libgbm
    libglvnd
    libnotify
    libsecret
    libuuid
    libxkbcommon
    nspr
    nss
    pango
    stdenv.cc.cc.lib
    systemdLibs
    udev
    vulkan-loader
    libX11
    libXScrnSaver
    libXcomposite
    libXcursor
    libXdamage
    libXext
    libXfixes
    libXi
    libXrandr
    libXrender
    libXtst
    libxcb
    libxshmfence
    libxkbfile
    zlib
  ];

  desktopItem = makeDesktopItem {
    name = "antigravity";
    desktopName = "Antigravity";
    comment = "Agent command center for orchestrating autonomous coding tasks";
    exec = "antigravity %U";
    icon = "antigravity";
    categories = [
      "Development"
      "IDE"
    ];
    startupNotify = true;
    startupWMClass = "Antigravity";
    mimeTypes = [ "x-scheme-handler/antigravity" ];
  };
in
stdenv.mkDerivation {
  inherit pname version;

  src = fetchurl {
    url = "https://storage.googleapis.com/antigravity-public/antigravity-hub/${version}-${executionId}/linux-x64/Antigravity.tar.gz";
    sha256 = "b88719cbd5f408c0121ee77d2974011a2748306b2591d346eb488a20bc51ec29";
  };

  sourceRoot = "Antigravity-x64";

  nativeBuildInputs = [
    autoPatchelfHook
    asar
    copyDesktopItems
    makeWrapper
  ];

  buildInputs = runtimeLibs;
  runtimeDependencies = runtimeLibs;
  autoPatchelfIgnoreMissingDeps = [
    "libcurl-gnutls.so.4"
    "libcurl.so.4"
    "libffmpeg.so"
  ];

  dontBuild = true;
  dontConfigure = true;
  dontStrip = true;

  desktopItems = [ desktopItem ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib/antigravity $out/bin
    cp -r . $out/lib/antigravity

    # autoPatchelfHook + runtimeDependencies already embed runtimeLibs into each
    # ELF binary's RUNPATH. Do NOT export LD_LIBRARY_PATH here: leaking Antigravity's
    # pinned libraries (e.g. nss) into child processes breaks xdg-open -> firefox
    # (XPCOMGlueLoad NSS version mismatch) when clicking OAuth / Sign-In links.
    mkdir -p asar-tmp
    (cd asar-tmp && asar extract-file "$out/lib/antigravity/resources/app.asar" package.json)
    actualVersion=$(${jq}/bin/jq -er 'select(.name == "antigravity") | .version' asar-tmp/package.json)
    test "$actualVersion" = "${version}"
    printf '%s\n' "$actualVersion" > "$out/lib/antigravity/VERSION"

    makeWrapper $out/lib/antigravity/antigravity $out/bin/antigravity \
      --run "if [ \"\$#\" = 1 ] && [ \"\$1\" = --version ]; then echo '$actualVersion'; exit 0; fi" \
      --suffix PATH : ${lib.makeBinPath [ xdg-utils ]}

    mkdir -p $out/share/pixmaps $out/share/icons/hicolor/1024x1024/apps
    # asar >= 3 writes extract-file output to CWD (not stdout), so extract into a temp dir.
    (cd asar-tmp && asar extract-file $out/lib/antigravity/resources/app.asar icon.png)
    cp asar-tmp/icon.png $out/share/pixmaps/antigravity.png
    cp $out/share/pixmaps/antigravity.png $out/share/icons/hicolor/1024x1024/apps/antigravity.png

    runHook postInstall
  '';

  meta = {
    description = "Standalone agent command center for Google Antigravity 2.0";
    homepage = "https://antigravity.google";
    downloadPage = "https://antigravity.google/download";
    changelog = "https://antigravity.google/changelog";
    license = lib.licenses.unfree;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "antigravity";
  };
}
