{
  lib,
  rustPlatform,
}:
let
  meta = lib.importTOML ../Cargo.toml;
in rustPlatform.buildRustPackage {
  pname = "${meta.package.name}";
  version = "${meta.package.version}";

  src = with lib.fileset; toSource {
    root = ../.;
    fileset = unions [
      ../src
      ../Cargo.lock
      ../Cargo.toml
    ];
  };

  cargoLock.lockFile = ../Cargo.lock;

  postInstall = ''
    for applet in nixos-clean nixos-rollback; do
      ln -s nixos-utils $out/bin/$applet
    done
  '';

  meta = with lib; {
    description = "All-in-one utility program to service NixOS systems";

    license = licenses.agpl3Plus;
    maintainers = with maintainers; [ frontear ];
    platforms = platforms.linux;
  };
}