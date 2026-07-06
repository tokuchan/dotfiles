{ lib
, stdenvNoCC
, fetchurl
, dpkg
, autoPatchelfHook
}:

stdenvNoCC.mkDerivation rec {
  pname = "openport";
  version = "2.2.3";

  src = fetchurl {
    url = "https://openport.io/download/openport_${version}-1_amd64.deb";
    hash = "sha256-/5DVz6s/i1MNledC1hwfZzgBEIyKh8PC7hidSgqetrg=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
  ];

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb -x "$src" .
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/bin"
    cp -v usr/bin/openport "$out/bin/"

    runHook postInstall
  '';

  meta = with lib; {
    description = "Openport reverse SSH tunneling client";
    homepage = "https://openport.io/";
    license = licenses.mit;
    platforms = platforms.linux;
    mainProgram = "openport";
  };
}
