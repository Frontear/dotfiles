{
  lib,
  rustPlatform,
}:
let
  srcRoot = ../../../app;
  manifest = (lib.importTOML (srcRoot + /Cargo.toml)).package;
in rustPlatform.buildRustPackage (finalAttrs: {
  pname = manifest.name;
  inherit (manifest) version;

  src = with lib.fileset; toSource {
    root = srcRoot;
    fileset = unions [
      (srcRoot + /src)
      (srcRoot + /Cargo.lock)
      (srcRoot + /Cargo.toml)
    ];
  };

  cargoLock.lockFile = srcRoot + /Cargo.lock;

  meta = with lib; {
    description = "App";
    homepage = "https://github.com/Frontear/<app>";

    license = licenses.agpl3Plus;
    maintainers = with maintainers; [ frontear ];
    platforms = platforms.linux;

    mainProgram = "app";
  };
})