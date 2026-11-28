{
  lib,
  fetchurl,
  appimageTools,
  buildFHSEnv,
  makeDesktopItem,
  makeWrapper,
  symlinkJoin,
  extraFonts ? [ ],
}:
let
  releases = builtins.fromJSON (builtins.readFile ./releases.json);
  runtimeDeps = pkgs:
    (with pkgs; [
      wayland
      libxkbcommon
      vulkan-loader
      libglvnd
      dbus
      fontconfig
      freetype
      harfbuzz
    ]) ++ extraFonts;

  applications = lib.mapAttrs (pname: release:
    let
      src = fetchurl { inherit (release) url hash; };
      extracted = appimageTools.extract {
        inherit pname src;
        inherit (release) version;
      };
      wrapped = appimageTools.wrapType2 {
        inherit pname src;
        inherit (release) version;
        # Supplies windowing/Vulkan libs plus the full system Arabic & Latin font suite
        # at /usr/share/fonts inside the FHS sandbox for pure-Rust font loaders (fontdb).
        extraPkgs = runtimeDeps;
      };
      cli = buildFHSEnv (appimageTools.defaultFhsEnvArgs // {
        pname = "${pname}-cli";
        inherit (release) version;
        runScript = "${extracted}/usr/bin/${pname}-cli";
        targetPkgs = pkgs: appimageTools.defaultFhsEnvArgs.targetPkgs pkgs ++ (runtimeDeps pkgs);
      });
      desktop = makeDesktopItem {
        name = pname;
        desktopName = release.title;
        exec = pname;
        icon = "ai.storyteller.${pname}";
        startupWMClass = release.startupWMClass;
        terminal = false;
        categories = [ release.category ];
      };
    in symlinkJoin {
      name = "${pname}-${release.version}";
      paths = [ wrapped cli desktop ];
      nativeBuildInputs = [ makeWrapper ];
      postBuild = ''
        cp -r ${extracted}/usr/share/icons $out/share/
        wrapProgram $out/bin/${pname} \
          --set FONTCONFIG_FILE /etc/fonts/fonts.conf \
          --set XDG_CACHE_HOME /home/noha/Projects/ArtCraft/cache \
          --set XDG_CONFIG_HOME /home/noha/Projects/ArtCraft/config \
          --set XDG_DATA_HOME /home/noha/Projects/ArtCraft/data \
          ${lib.optionalString (pname == "photocraft") "--set PHOTOCRAFT_NO_DESKTOP_INTEGRATION 1"}
        wrapProgram $out/bin/${pname}-cli \
          --set FONTCONFIG_FILE /etc/fonts/fonts.conf \
          --set XDG_CACHE_HOME /home/noha/Projects/ArtCraft/cache \
          --set XDG_CONFIG_HOME /home/noha/Projects/ArtCraft/config \
          --set XDG_DATA_HOME /home/noha/Projects/ArtCraft/data
      '';
      passthru = { inherit (release) version; inherit pname; };
      meta = {
        description = "${release.title}, official Linux AppImage with NixOS runtime and full Arabic typography";
        homepage = release.website;
        license = [ lib.licenses.asl20 lib.licenses.mit ];
        platforms = [ "x86_64-linux" ];
        mainProgram = pname;
        sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
      };
    }
  ) releases;
in applications // {
  artcraft-suite = symlinkJoin {
    name = "artcraft-suite-2026-11-28";
    paths = builtins.attrValues applications;
    passthru = { apps = applications; };
    meta = {
      description = "All 13 ArtCraft applications, pinned to official Linux releases with full Arabic font support";
      platforms = [ "x86_64-linux" ];
    };
  };
}
