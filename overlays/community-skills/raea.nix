{
  pkgs,
  src,
  pin,
  license,
}:
pkgs.stdenv.mkDerivation {
  pname = "raea";
  inherit (pin) version;
  src = pkgs.fetchurl {
    url = "https://github.com/${pin.repo}/releases/download/${pin.ref}/raea-${pin.version}-linux-x86_64.tar.gz";
    hash = pin.binaryHash;
  };
  sourceRoot = "raea";
  nativeBuildInputs = [pkgs.autoPatchelfHook];
  buildInputs = [pkgs.stdenv.cc.cc.lib pkgs.udev pkgs.fontconfig pkgs.alsa-lib];
  runtimeDependencies = [pkgs.vulkan-loader pkgs.wayland pkgs.libxkbcommon pkgs.libx11];
  dontBuild = true;
  dontStrip = true;
  installPhase = ''
    mkdir -p "$out/libexec/raea" "$out/bin" "$out/share/doc/raea" "$out/nix-support"
    cp -a bin/. "$out/libexec/raea/"
    cp -a share/. "$out/share/"
    cp -r ${src}/{LICENSE,NOTICE,LICENSES} "$out/share/doc/raea/"
    touch "$out/nix-support/badwater-local-only"
    substitute ${../../pkgs/community-skills/raea.sh} "$out/bin/raea" \
      --replace-fail @bash@ ${pkgs.bash}/bin/bash --replace-fail @core@ ${pkgs.coreutils} \
      --replace-fail @ffmpeg@ ${pkgs.ffmpeg} --replace-fail @tar@ ${pkgs.gnutar}/bin/tar --replace-fail @out@ "$out"
    chmod +x "$out/bin/raea"
  '';
  doInstallCheck = true;
  installCheckPhase = ''
    export HOME="$TMPDIR/home"
    mkdir -p "$HOME"
    grep -Fx '${pin.version}' "$out/share/raea/VERSION"
    "$out/bin/raea" --version | grep -F '${pin.version}'
    "$out/bin/raea" skill > skill.md
    grep -Fx 'name: raea' skill.md
    grep -Fx 'version: ${pin.version}' skill.md
    "$out/bin/raea" skill --reference cli >/dev/null
  '';
  meta = {
    inherit license;
    homepage = "https://github.com/shinyobjectz/raea";
    description = "Local Render Anything Engine and release-matched assets";
    platforms = ["x86_64-linux"];
    mainProgram = "raea";
  };
}
