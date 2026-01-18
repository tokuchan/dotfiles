{ lib
, stdenvNoCC
, dpkg
, fetchurl
, driverUrl? null
, driverSha256? null
}:

let
  theDriverUrl =
    if driverUrl != null then driverUrl else
    throw "Westinghouse driver URL is required (set driverUrl= \"...\" )";

  theDriverSha256 = 
    if driverSha256 != null then driverSha256 else
    throw "Westinghouse driver SHA256 is required (set driverSha256= \"...\" )";

  src = fetchurl {
    url = theDriverUrl;
    sha256 = theDriverSha256;
  };
in
stdenvNoCC.mkDerivation {
  pname= "westinghouse-whtp203e-cups-driver";
  version= "2024-03-04";

  inherit src;

  nativeBuildInputs= [ dpkg ];

  unpackPhase= ''
    dpkg-deb -x "$src" .
  '';

  installPhase= ''
    runHook preInstall

    # PPD
    mkdir -p "$out/share/cups/model/westinghouse"
    cp -v "usr/share/cups/model/westinghouse/Westinghouse-WHTP203e.ppd" \
      "$out/share/cups/model/westinghouse/"

    # CUPS filter
    mkdir -p "$out/lib/cups/filter"

    echo "hostPlatform.system=${stdenvNoCC.hostPlatform.system}"
    case "${stdenvNoCC.hostPlatform.system}" in
      x86_64-linux)
        filterSrc="opt/westinghouse/printer-driver-westinghouse/bin/rastertosnailtspl-x64"
        ;;
      i686-linux)
        filterSrc="opt/westinghouse/printer-driver-westinghouse/bin/rastertosnailtspl-x86"
        ;;
      aarch64-linux)
        filterSrc="opt/westinghouse/printer-driver-westinghouse/bin/rastertosnailtspl-aarch64"
        ;;
      armv7l-linux)
        filterSrc="opt/westinghouse/printer-driver-westinghouse/bin/rastertosnailtspl-armv7l"
        ;;
      *)
        echo "Unsupported platform: ${stdenvNoCC.hostPlatform.system}" >&2
        exit 1
        ;;
    esac

    test -x "$filterSrc"
    cp -v "$filterSrc" "$out/lib/cups/filter/rastertosnailtspl-westinghouse"
    chmod 0755 "$out/lib/cups/filter/rastertosnailtspl-westinghouse"

    runHook postInstall
  '';

  meta= {
    description= "CUPS driver (PPD + raster filter) for Westinghouse WHTP203e thermal printer";
    # You can tighten this to just your platform if you prefer
    platforms= [ "x86_64-linux" "i686-linux" "aarch64-linux" "armv7l-linux" ];
    license= lib.licenses.unfreeRedistributable;
  };
}

