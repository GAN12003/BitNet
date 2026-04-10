Patch bundle for local `3rdparty/llama.cpp` changes
===================================================

Created from:
- Submodule path: `3rdparty/llama.cpp`
- Base commit: `1f86f058`
- Modified file(s): `ggml/src/CMakeLists.txt`

Patch file:
- `patches/llama.cpp-local-cmakelists-dotprod-guard.patch`

Apply on a clean submodule checkout:
1) `git -C 3rdparty/llama.cpp checkout 1f86f058`
2) `git -C 3rdparty/llama.cpp apply ../../patches/llama.cpp-local-cmakelists-dotprod-guard.patch`

Verify:
- `git -C 3rdparty/llama.cpp status --short`
- Should show: `M ggml/src/CMakeLists.txt`
