#!/bin/bash
set -e
mkdir -p build
cd build
cmake ..
make -j2
echo "Build complete. Executable at build/matcher"
