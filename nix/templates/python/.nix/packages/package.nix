{
  lib,
  python3Packages,
}:
let
  meta = lib.importTOML ../../app/pyproject.toml;
in python3Packages.buildPythonApplication (finalAttrs: {
  pname = "${meta.project.name}";
  version = "${meta.project.version}";

  src = with lib.fileset; toSource {
    root = ../../app;
    fileset = unions [
      ../../app/src
      ../../app/pyproject.toml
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