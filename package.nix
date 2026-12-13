{ lib, stdenv, fetchurl, makeWrapper, poppler-utils }:

let
  version = "0.0.4"; 
  owner = "snapsettle";
  repo = "magz";

  arch = if stdenv.hostPlatform.isAarch64 then "arm64" else "amd64";

  url = "https://github.com/${owner}/${repo}/releases/download/v${version}/magz_${version}_linux_${arch}.tar.gz";
in
stdenv.mkDerivation rec {
  pname = "magz";
  inherit version;

  src = fetchurl {
    inherit url;
    hash = "sha256-VLAJRDo0pi7Og9hv7V5opHrUM2FPQDTNqynNPLxvnk8=";
  };

  dontBuild = true;
  dontConfigure = true;
  sourceRoot = ".";

  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    runHook preInstall
    
    mkdir -p $out/bin
    cp magz $out/bin/
    chmod +x $out/bin/magz
    wrapProgram $out/bin/magz --prefix PATH : ${lib.makeBinPath [ poppler-utils ]}
    
    runHook postInstall
  '';

  meta = with lib; {
    description = "Magz - A web-based digital magazine and book library server";
    homepage = "https://github.com/${owner}/${repo}";
    license = licenses.gpl3;
    platforms = [ "x86_64-linux" "aarch64-linux" ];
  };
}
