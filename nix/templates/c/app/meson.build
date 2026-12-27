project(
  'app',
  'c',
  version: '0.1.0',
  meson_version: '>= 1.4.0',
  default_options: [
    'c_std=gnu23',
    'warning_level=3',
  ],
)

dependencies = [
]

sources = [
  'lib/greet.c',
]

inc = include_directories('include')

lib = static_library(
  meson.project_name(),
  sources,
  dependencies: dependencies,
  include_directories: inc,
)

bin = executable(
  meson.project_name(),
  'src/main.c',
  dependencies: declare_dependency(
    dependencies: dependencies,
    include_directories: inc,
    link_with: lib,
  ),
  install: true,
)