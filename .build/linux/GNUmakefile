# [Prerequisites]
# Please see: https://github.com/lordmulder/rust-xbuild/blob/master/Dockerfile

SHELL = /bin/bash
.SHELLFLAGS = -eo pipefail -c

ifneq (Linux,$(shell uname -s))
$(error Error: This script is supposed to run on a Linux system!)
endif

ifneq (x86_64,$(shell uname -m))
$(error Error: This script is supposed to run on the 'x86_64' architecture!)
endif

ifneq (,$(shell git status --porcelain))
$(error Git: Uncommitted changes detected. Cowardly refusing to build!)
endif

VERS_CHECK_APP := $(strip $(shell grep -Pom1 '^version\s*=\s*"\K[^"]+' ../../app/Cargo.toml))
VERS_CHECK_LIB := $(strip $(shell grep -Pom1 '^version\s*=\s*"\K[^"]+' ../../lib/Cargo.toml))
ifeq (,$(and $(VERS_CHECK_APP),$(VERS_CHECK_LIB)))
$(error Error: Inconsistent version specification detected!)
endif
ifneq ($(VERS_CHECK_APP),$(VERS_CHECK_LIB))
$(error Error: Inconsistent version specification detected!)
endif

unexport RUSTFLAGS
unexport RUSTC_BOOTSTRAP

.ONESHELL:
.PHONY: all build vbuild wbuild xbuild doc dist pkg clean

all: clean pkg

build:
	mkdir -p out/target/release /tmp/rust-build
	export CARGO_TARGET_DIR="$$(mktemp --tmpdir=/tmp/rust-build -d)"
	for t in x86_64 i686 aarch64; do
		RUSTFLAGS="-Dwarnings -Clinker=$$t-linux-gnu-gcc -Clinker-plugin-lto=/usr/lib/llvm-23/lib/LLVMgold.so -Ctarget-feature=+crt-static -Copt-level=3 -Cdebuginfo=none -Ccodegen-units=1 -Clto=fat -Cpanic=abort -Clink-arg=-s -Clink-arg=-flto=fat -Clink-arg=-Ofast" \
		TARGET_CC=/usr/local/musl/$$t/bin/musl-gcc \
		cargo build --release --target $$t-unknown-linux-musl --features with-mimalloc --verbose
		[ "$$t" = "i686" ] && suffix=i686+sse2 || suffix=$$t
		install -v --mode 555 $${CARGO_TARGET_DIR}/$$t-unknown-linux-musl/release/sponge256sum out/target/release/sponge256sum-$$suffix
		rm -rf $${CARGO_TARGET_DIR}
	done

vbuild:
	mkdir -p out/target/release /tmp/rust-build
	export CARGO_TARGET_DIR="$$(mktemp --tmpdir=/tmp/rust-build -d)"
	for t in x86_64 i686; do
		RUSTFLAGS="-Dwarnings -Clinker=$$t-linux-gnu-gcc -Clinker-plugin-lto=/usr/lib/llvm-23/lib/LLVMgold.so -Ctarget-feature=+crt-static,+aes -Copt-level=3 -Cdebuginfo=none -Ccodegen-units=1 -Clto=fat -Cpanic=abort -Clink-arg=-s -Clink-arg=-flto=fat -Clink-arg=-Ofast" \
		TARGET_CC=/usr/local/musl/$$t/bin/musl-gcc \
		cargo build --release --target $$t-unknown-linux-musl --features with-mimalloc --verbose
		[ "$$t" = "i686" ] && suffix=i686+sse2+aes || suffix=$$t+aes
		install -v --mode 555 $${CARGO_TARGET_DIR}/$$t-unknown-linux-musl/release/sponge256sum out/target/release/sponge256sum-$$suffix
		rm -rf $${CARGO_TARGET_DIR}
	done

wbuild:
	mkdir -p out/target/release /tmp/rust-build
	export CARGO_TARGET_DIR="$$(mktemp --tmpdir=/tmp/rust-build -d)"
	for a in '' aes; do
		RUSTFLAGS="-Dwarnings -Clinker=x86_64-linux-gnu-gcc -Clinker-plugin-lto=/usr/lib/llvm-23/lib/LLVMgold.so -Ctarget-feature=+crt-static$${a:+,+}$$a -Copt-level=3 -Cdebuginfo=none -Ccodegen-units=1 -Clto=fat -Cpanic=abort -Clink-arg=-s -Clink-arg=-flto=fat -Clink-arg=-Ofast -Ctarget-cpu=x86-64-v3" \
		TARGET_CC=/usr/local/musl/x86_64/bin/musl-gcc \
		cargo build --release --target x86_64-unknown-linux-musl --features with-mimalloc --verbose
		[ "$$a" = "aes" ] && suffix=v3+aes || suffix=v3
		install -v --mode 555 $${CARGO_TARGET_DIR}/x86_64-unknown-linux-musl/release/sponge256sum out/target/release/sponge256sum-x86_64$$suffix
		rm -rf $${CARGO_TARGET_DIR}
	done

xbuild:
	mkdir -p out/target/release /tmp/rust-build
	export CARGO_TARGET_DIR="$$(mktemp --tmpdir=/tmp/rust-build -d)"
	for p in i586:i686 riscv64gc:riscv64 powerpc64le:powerpc64le; do
		IFS=":" read -r -a q <<< "$$p"
		RUSTFLAGS="-Dwarnings -Clinker=$${q[1]}-linux-gnu-gcc -Ctarget-feature=+crt-static -Copt-level=3 -Cdebuginfo=none -Ccodegen-units=1 -Clto=fat -Cpanic=abort -Clink-arg=-s -Clink-arg=-flto=fat -Clink-arg=-Ofast" \
		cargo build --release --target $${q[0]}-unknown-linux-musl --verbose
		install -v --mode 555 $${CARGO_TARGET_DIR}/$${q[0]}-unknown-linux-musl/release/sponge256sum out/target/release/sponge256sum-$${q[0]}
		rm -rf $${CARGO_TARGET_DIR}
	done

doc:
	mkdir -p out/target/release /tmp/rust-build
	export CARGO_TARGET_DIR="$$(mktemp --tmpdir=/tmp/rust-build -d)"
	RUSTFLAGS=-Dwarnings cargo doc --no-deps --package sponge256sum --package sponge-hash-aes256
	cp -rf $${CARGO_TARGET_DIR}/doc out/target/release/
	sed '/shields.io/d;/codecov.io/d' ../../README.md | pandoc --standalone --embed-resources --resource-path=../.. -t html5 -M title="sponge256sum - README" -V maxwidth=48em -o out/target/release/README.html
	RUSTFLAGS=-Dwarnings cargo pkgid --package sponge256sum | grep -Eo '[^@]+$$' | sed 's/^[[:space:]]*//;s/[-+].*$$//;s/[[:space:]]*$$//' > out/target/.PKG_VERSION
	printf '%s\n\n' "$$(RUSTFLAGS=-Dwarnings cargo --version --verbose)" > out/target/.RUSTC_VERSION
	printf '%s\n' "$$(RUSTFLAGS=-Dwarnings cargo rustc --manifest-path ../common/blank-project/Cargo.toml -- --version --verbose)" >> out/target/.RUSTC_VERSION
	rm -rf $${CARGO_TARGET_DIR}

dist: build vbuild wbuild xbuild doc
	cp -f ../../.assets/html/index.html out/target/release/doc/index.html
	cp -f ../../LICENSE out/target/release/LICENSE
	printf 'Revision: %s\n' "$$(git describe --long --tags --always --dirty)" > out/target/release/BUILD_INFO
	printf 'Platform: %s\n' "$$(uname -mrsvo)" >> out/target/release/BUILD_INFO
	printf 'Built at: %s\n\n' "$$(date +'%Y-%m-%d %H:%M:%S')" >> out/target/release/BUILD_INFO
	cat out/target/.RUSTC_VERSION >> out/target/release/BUILD_INFO
	find out/target/release -type f -not -name 'sponge256sum-*' -exec chmod 444 {} \;
	find out/target/release -type d -exec chmod 755 {} \;

pkg: dist
	IFS= read -r PKG_VERSION < out/target/.PKG_VERSION
	( cd out/target/release && XZ_OPT=-9e tar --owner=0 --group=0 -cJvf ../sponge256sum-$${PKG_VERSION}-linux.tar.xz * )
	./bin/mk-appimage.sh $${PKG_VERSION} x86_64 out/target/sponge256sum-$${PKG_VERSION}-linux-x86_64.AppImage out/target/release/sponge256sum-x86_64*
	./bin/mk-appimage.sh $${PKG_VERSION} i686 out/target/sponge256sum-$${PKG_VERSION}-linux-i686.AppImage out/target/release/sponge256sum-i586 out/target/release/sponge256sum-i686*
	./bin/mk-appimage.sh $${PKG_VERSION} aarch64 out/target/sponge256sum-$${PKG_VERSION}-linux-aarch64.AppImage out/target/release/sponge256sum-aarch64
	chmod 444 out/target/sponge256sum-$${PKG_VERSION}-linux.*

clean:
	rm -rf out/target
