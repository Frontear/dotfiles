{
  lib,
  python3Packages,
}:
let
  srcRoot = ../../../app;
  manifest = (lib.importTOML (srcRoot + /pyproject.toml)).project;
in python3Packages.buildPythonApplication (finalAttrs: {
  pname = manifest.name;
  inherit (manifest) version;

  src = with lib.fileset; toSource {
    root = srcRoot;
    fileset = unions [
      (srcRoot + /src)
      (srcRoot + /pyproject.toml)
    ];
  };

  pyproject = true;

  build-system = with python3Packages; [
    hatchling
  ];

  dependencies = with python3Packages; [
  ];

  meta = with lib; {
    description = "App";
    homepage = "https://github.com/Frontear/<app>";

    license = licenses.agpl3Plus;
    maintainers = with maintainers; [ frontear ];
    platforms = platforms.linux;

    mainProgram = "app";
  };
})