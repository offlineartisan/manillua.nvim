# Flow Ledger: `tjdevries/manillua.nvim`

## Upstream Audit (Step 1)
- Base commit: `upstream/master` (`822d42f`)
- License: MIT (root `LICENSE`, all source files MIT; permissive only, `rattle-opt` publishable)
- AI policy: none declared
- Open PRs touching target files: none

## Proved Rattle Kernels (Steps 2-3)
- `//base:manillua_base` (`#![total]`, `proved = True`, 0 axioms): sequential prefix/keyword line classifier (`classify_line_class_base`, `classify_dash2_base`).
- `//opt:manillua_opt` (`#![total]`, `proved = True`, 0 axioms): first-byte dispatched line classifier (`classify_line_class_opt`, `classify_dash2_opt`).
- Bridge: `//:manillua_bridge` -> `//:libmanillua_rattle.so`.
- Planted-bug check (Rattle): mutated `line[5] == 32` to `33` in `opt/src/lib.rt` -> rejected by `bazel test //opt:manillua_opt_test`; restored and re-passed.

## Optimization Triage (Step 4)
- **Bucket A (backported to Lua):**
  1. Pure-Lua first-byte dispatched matchers replacing up to 9 `vim.fn.match` Vimscript bridge calls per line (matching the exact behavior of every upstream pattern).
  2. Lazy `next_line` fetch via `vim.api.nvim_buf_get_lines` (only fetched for `end` and `--[^-]`), plus `vim.v.lnum` / `vim.v.foldstart` / `vim.v.foldend` / `vim.v.foldlevel`.
  3. Precomputed constant fold strings (`'='`, `'>1'`, `'>2'`, `'a1'`, `'s1'`) avoiding `string.format` per line.
- **Bucket B (Rattle-only):** machine-verified x86-64 slice bounds elimination.

## Pinned CPU-0 Benchmarks (`taskset -c 0`, AMD Ryzen 9 7900X3D, Linux x86-64)
- Runtime: Neovim v0.12.6 (LuaJIT 2.1.1795877850), 25 interleaved rounds after 3 warm-up rounds.
- `small_lua_500` (506 lines): upstream `5.121 ms` -> backport `0.072 ms` (**71.58x**).
- `large_lua_3000` (3,035 lines): upstream `26.935 ms` -> backport `0.443 ms` (**60.82x**).
- Parity: 0 differences across all 3,035 lines and all edge-case specs.
