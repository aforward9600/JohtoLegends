#!/bin/sh
# Build the uncompressed-text reference ROM that test_all_text.py compares
# against: the same code as johtolegendsv0.1.gbc, with no text compressed.
# It goes to build/raw/; the normal ROM is rebuilt afterwards.
set -e
cd "$(dirname "$0")/../.."
make HUFFMAN_FLAGS=--raw johtolegendsv0.1.gbc
mkdir -p build/raw
cp johtolegendsv0.1.gbc build/raw/johtolegendsv0.1.gbc
cp johtolegendsv0.1.sym build/raw/johtolegendsv0.1.sym
make johtolegendsv0.1.gbc
