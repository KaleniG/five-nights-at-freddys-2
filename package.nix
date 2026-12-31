{ lib
, stdenv
, makeWrapper
, makeDesktopItem
, copyDesktopItems
, winePackages
  # Not called "wine", or callPackage would fill in the stable 11.0.
, winePackage ? (if lib.versionAtLeast winePackages.stable.version "11.21" then winePackages.stable else winePackages.unstable)
, coreutils
, findutils
, gnugrep
, gnused
, libx11
, libxrandr
, libnotify
, p7zip
, util-linux
, xdotool
  # Where the game is kept, e.g. "$HOME/Games/FiveNightsAtFreddys2".
  # null: ~/.local/share/five-nights-at-freddys-2
, gameFolder ? null
}:

let
  wrapperArgs = [
    "--set" "FIVENIGHTSATFREDDYS2_PACKAGED" "1"
    "--prefix" "PATH" ":" (lib.makeBinPath [
      winePackage coreutils findutils gnugrep gnused libnotify p7zip util-linux xdotool
    ])
  ] ++ lib.optionals (gameFolder != null) [
    # Double quotes, so that $HOME in it works.
    "--run" ''export FIVENIGHTSATFREDDYS2_DIR="''${FIVENIGHTSATFREDDYS2_DIR:-${gameFolder}}"''
  ];
in
stdenv.mkDerivation {
  pname = "five-nights-at-freddys-2";
  version = "1.0.0";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [ ./five-nights-at-freddys-2 ./icon.png ./bars.c ./cover.c ];
  };

  nativeBuildInputs = [ makeWrapper copyDesktopItems ];
  buildInputs = [ libx11 libxrandr ];
  dontConfigure = true;
  buildPhase = ''
    runHook preBuild
    $CC -O2 -Wall -Wextra -o bars bars.c -lX11
    $CC -O2 -Wall -Wextra -o cover cover.c -lX11 -lXrandr
    runHook postBuild
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "five-nights-at-freddys-2";
      desktopName = "Five Nights at Freddy's 2";
      comment = "A new pizzeria, more mascots, and no doors";
      exec = "five-nights-at-freddys-2";
      icon = "five-nights-at-freddys-2";
      categories = [ "Game" ];
      startupWMClass = "five nights at freddy's 2.exe";
    })
  ];

  installPhase = ''
    runHook preInstall
    install -Dm755 five-nights-at-freddys-2 $out/bin/five-nights-at-freddys-2
    install -Dm644 icon.png $out/share/icons/hicolor/256x256/apps/five-nights-at-freddys-2.png
    install -Dm755 bars $out/libexec/five-nights-at-freddys-2/bars
    install -Dm755 cover $out/libexec/five-nights-at-freddys-2/cover
    runHook postInstall
  '';

  postFixup = ''
    wrapProgram $out/bin/five-nights-at-freddys-2 ${lib.escapeShellArgs wrapperArgs} --set FIVENIGHTSATFREDDYS2_BARS $out/libexec/five-nights-at-freddys-2/bars --set FIVENIGHTSATFREDDYS2_COVER $out/libexec/five-nights-at-freddys-2/cover
  '';

  meta = {
    description = "Setup and launcher for Five Nights at Freddy's 2 (2014) with Wine; the game itself is not included";
    homepage = "https://github.com/KaleniG/five-nights-at-freddys-2";
    license = lib.licenses.mit;
    mainProgram = "five-nights-at-freddys-2";
    platforms = [ "x86_64-linux" ];
  };
}
