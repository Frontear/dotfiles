{
  lib,
  rustPlatform,
}:
let
  meta = lib.importTOML ../../app/Cargo.toml;
in rustPlatform.buildRustPackage (finalAttrs: {
  pname = "${meta.package.name}";
  version = "${meta.package.version}";

  src = with lib.fileset; toSource {
    root = ../../app;
    fileset = unions [
      ../../app/src
      ../../app/Cargo.lock
      ../../app/Cargo.toml
    ];
  };

  cargoLock.lockFile = ../../app/Cargo.lock;

  meta = with lib; {
    description = "App";
    homepage = "https://github.com/Frontear/<app>";

    license = licenses.agpl3Plus;
    maintainers = with maintainers; [ frontear ];
    platforms = platforms.linux;

    mainProgram = "app";
  };
})