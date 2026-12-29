echo "Install CMake for building Fristad-style apps"

# The fristad-app agent skill now builds apps with CMake, Qt 6's own build
# system, as Folio does, rather than qmake6.
fristad-pkg-add cmake
