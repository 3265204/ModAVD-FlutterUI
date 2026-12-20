cmake_minimum_required(VERSION 3.13)
project(runner LANGUAGES CXX)

# Define the application target. To change its name, change BINARY_NAME in the
# top-level CMakeLists.txt, not the value here, or `flutter run` will no longer
# work.
#
# Any new source files that you add to the application should be added here.
add_executable(${BINARY_NAME}
  "main.cc"
  "modavd_bridge.cc"
  "my_application.cc"
  "${FLUTTER_MANAGED_DIR}/generated_plugin_registrant.cc"
)

# Apply the standard set of build settings. This can be removed for applications
# that need different build settings.
apply_standard_settings(${BINARY_NAME})

# Add preprocessor definitions for the application ID.
add_definitions(-DAPPLICATION_ID="${APPLICATION_ID}")

# Add dependency libraries. Add any application-specific dependencies here.
target_link_libraries(${BINARY_NAME} PRIVATE flutter)
target_link_libraries(${BINARY_NAME} PRIVATE PkgConfig::GTK)

target_include_directories(${BINARY_NAME} PRIVATE "${CMAKE_SOURCE_DIR}")

# GTK doesn't expose FlutterProjectArgs. Only use the per-engine proc table
# with the reviewed Linux x64 layout from Flutter 3.50.2 / 3.50.3.
get_directory_property(sdk DIRECTORY "${FLUTTER_MANAGED_DIR}" DEFINITION FLUTTER_ROOT)
set(platform "${sdk}/engine/src/flutter/shell/platform")
set(stamp "${sdk}/bin/cache/engine.stamp")
if(CMAKE_SYSTEM_PROCESSOR MATCHES "^(x86_64|amd64)$" AND
   EXISTS "${platform}/linux/fl_engine.cc" AND
   EXISTS "${platform}/embedder/embedder.h" AND EXISTS "${stamp}")
  set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS
    "${stamp}" "${platform}/linux/fl_engine.cc" "${platform}/embedder/embedder.h")
  file(STRINGS "${stamp}" revision LIMIT_COUNT 1)
  file(SHA256 "${platform}/linux/fl_engine.cc" layout)
  file(SHA256 "${platform}/embedder/embedder.h" api)
  if((revision STREQUAL "243fd893673d44defeb76ee3f6d310a5f386b419" OR
      revision STREQUAL "95122026668d749d712dbdb069255e7385e5029f") AND
     api STREQUAL "e0a9fa7b06957842c18e874ff9da293d6a6f181bf8c8b9c8a7608b12ca4e4596" AND
     layout STREQUAL "f3fff393448069e38e0ee68463d91d38108fba683325932c6cfefa9fc0008d23")
    target_sources(${BINARY_NAME} PRIVATE "monitor_vsync.cc")
    target_include_directories(${BINARY_NAME} PRIVATE "${platform}/embedder")
    target_compile_definitions(${BINARY_NAME} PRIVATE MODAVD_MONITOR_VSYNC)
  endif()
endif()
