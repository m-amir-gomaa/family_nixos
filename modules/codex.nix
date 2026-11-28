{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  installShellFiles,
  alsa-lib,
  libpulseaudio,
}:

stdenv.mkDerivation rec {
  pname = "codex";
  version = "0.172.0";

  # Official complete Linux package (includes codex, codex-exec-server,
  # codex-code-mode-host, codex-package.json, codex-path/rg, and codex-resources).
  src = fetchurl {
    url = "https://github.com/openai/codex/releases/download/rust-v${version}/codex-package-x86_64-unknown-linux-musl.tar.gz";
    sha256 = "63e3b00065ed7f62166d0522e17f663cb866a31d80d03e63365482ed34a1d991";
  };

  sourceRoot = ".";

  nativeBuildInputs = [
    autoPatchelfHook
    installShellFiles
  ];

  # Static musl binaries (codex, codex-exec-server, codex-code-mode-host, rg, bwrap)
  # are untouched by autoPatchelfHook; this patches codex-resources/voice/bin/codex-voice-host.
  buildInputs = [
    stdenv.cc.cc.lib
    alsa-lib
    libpulseaudio
  ];

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    mkdir -p "$out"
    cp -r bin codex-package.json codex-path codex-resources "$out/"
    chmod -R u+w "$out"
    chmod 0755 "$out/bin/codex" "$out/bin/codex-code-mode-host" "$out/bin/codex-exec-server" \
      "$out/codex-path/rg" "$out/codex-resources/bwrap"

    installShellCompletion --cmd codex \
      --bash <($out/bin/codex completion bash) \
      --fish <($out/bin/codex completion fish) \
      --zsh <($out/bin/codex completion zsh)

    runHook postInstall
  '';

  meta = {
    description = "Complete packaged OpenAI Codex CLI with background server, exec server, and resources";
    homepage = "https://github.com/openai/codex";
    changelog = "https://github.com/openai/codex/releases/tag/rust-v${version}";
    license = lib.licenses.asl20;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "codex";
  };
}
