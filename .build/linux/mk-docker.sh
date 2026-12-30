#!/bin/bash
set -eo pipefail
cd -- "$(realpath -- "$(dirname -- "${BASH_SOURCE[0]}")")"

readonly IMAGE_SPEC="lordmulder/rust-xbuild:1.101-trixie-r1"

unset RUSTFLAGS
unset RUSTC_BOOTSTRAP

set -x
exec docker run --rm -v "${PWD}/../..":/workspace:ro -v "${PWD}/out":/workspace/.build/linux/out --tmpfs /tmp/rust-build:rw,exec -w /workspace "${IMAGE_SPEC}" make -C .build/linux
