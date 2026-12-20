# SchemaTern CLI runtime notices

These notices accompany the three bundled executables. They cover the standard library and native runtime components supplied by the Rust distribution. Some notices apply only to other targets or code paths. Retain the notices when redistributing the executables. Run `shasum -a 256 -c SHA256SUMS` from this directory to verify the eight notice files.

## Rust 1.94.0

All three executables contain standard library paths with revision `4a4ef493e3a1488c6e321570238084b38948f6db`. This matches the [Rust 1.94.0 release](https://github.com/rust-lang/rust/releases/tag/1.94.0). The [standard library notices](rust-1.94.0/COPYRIGHT-library.html) come directly from `rustc/share/doc/rust/COPYRIGHT-library.html` in the Apple Silicon compiler archive. They include third-party dependencies of the library. The [copyright statement](rust-1.94.0/COPYRIGHT), [Apache license](rust-1.94.0/LICENSE-APACHE) and [MIT license](rust-1.94.0/LICENSE-MIT) are identical in the three archives verified below.

The archive digests match the [Rust release manifest](https://static.rust-lang.org/dist/channel-rust-1.94.0.toml).

| Archive | SHA-256 |
|---|---|
| [rustc for macOS arm64](https://static.rust-lang.org/dist/2026-03-05/rustc-1.94.0-aarch64-apple-darwin.tar.xz) | `6ba00a4f486af11826335cd7fe405592d959f50afb9489176fc1463cbe75dbf2` |
| [rust-std for Linux arm64](https://static.rust-lang.org/dist/2026-03-05/rust-std-1.94.0-aarch64-unknown-linux-musl.tar.xz) | `3513032b2953d795bd3ac1489de4e8174e72500a31b4e7d1b349a23ab78a7a7b` |
| [rust-std for Linux x86-64](https://static.rust-lang.org/dist/2026-03-05/rust-std-1.94.0-x86_64-unknown-linux-musl.tar.xz) | `b6786b5c490df2dcef76829039177799058f94e17725b42f912a057c0f6224f2` |

## Linux runtime

Both Linux targets use static linking. Their Rust standard library archives contain `self-contained/libc.a` with musl version 1.2.5. The [Rust build recipe](https://github.com/rust-lang/rust/blob/4a4ef493e3a1488c6e321570238084b38948f6db/src/ci/docker/scripts/musl.sh) identifies that version and documents its patches. The [musl copyright and terms](musl-1.2.5/COPYRIGHT) and [individual source notices](musl-1.2.5/SOURCE-NOTICES.txt) come from [musl 1.2.5 on Alpine's mirror](https://distfiles.alpinelinux.org/distfiles/v3.21/musl-1.2.5.tar.gz). The archive SHA-256 is `a9a118bbe84d8764da0ea0d28b3ab3fae8477fc7e4085d90102b8596fc7c75e4`. Both the archive and COPYRIGHT match [Buildroot's checksums](https://github.com/buildroot/buildroot/blob/2025.02/package/musl/musl.hash). Identical source notices are grouped by path.

The [Rust build](https://github.com/rust-lang/rust/blob/4a4ef493e3a1488c6e321570238084b38948f6db/src/bootstrap/src/core/build_steps/compile.rs#L393-L431) supplies LLVM startup objects and the unwind library. The [compiler-rt](llvm/compiler-rt-LICENSE) and [libunwind](llvm/libunwind-LICENSE) terms come from the [LLVM revision pinned by Rust](https://github.com/rust-lang/llvm-project/tree/00d23d10dc48c6bb9d57ba96d4a748d85d77d0c7).

## macOS runtime

The macOS arm64 executable dynamically links to the operating system's `libSystem.B.dylib` and `libiconv.2.dylib`. macOS provides these libraries. The package contains no copies of them.
