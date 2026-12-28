# Target Sheet: `tjdevries/manillua.nvim`

## 1. Repository & Upstream Policy

- **Upstream:** `https://github.com/tjdevries/manillua.nvim`
- **Fork:** `https://github.com/offlineartisan/manillua.nvim`
- **Base branch:** `master` (`822d42f`)
- **License:** MIT (`LICENSE` at repo root, Copyright (c) 2020 TJ DeVries). All Lua source files (`lua/manillua.lua`, `lua/str_util.lua`) are MIT with no copyleft headers or dependencies.
- **Formatting & conventions:** 2-space indentation, single quotes common in `lua/manillua.lua`.
- **AI policy / CONTRIBUTING:** None in repository.
- **Open PRs:** None.
- **Author TODO:** `lua/manillua.lua` lines 4-6 and 59 explicitly ask to move `foldexpr` matching from Vim regex (`vim.fn.match`) to pure Lua.

## 2. Execution Environments & Build Matrix

| Target | Hot-Path Backend | Runtime / Arch | Verification Method |
|---|---|---|---|
| Neovim (Linux x86-64) | LuaJIT 2.1 (`nvim v0.12.6`) | x86-64 Linux (AMD Ryzen 9 7900X3D) | Native run (`nvim --headless`) |
| Standalone LuaJIT | LuaJIT 2.1.1795877850 | x86-64 Linux | Native FFI parity |
| Neovim (macOS / ARM64 / Windows) | LuaJIT / Lua 5.1 | Not tested on this host | Not tested |

## 3. Configuration Options

`vim.wo.foldmarker` (default `"{{{,}}}"`) is read once at module load to populate `patterns.fold_marker_start` and `patterns.fold_marker_end`. Both default and custom foldmarker strings are preserved.

## 4. Shipped-Build Impact Truth Table

| File / Function | Callers | Reached in shipped builds? |
|---|---|---|
| `lua/manillua.lua`: `manillua.foldexpr` | `after/ftplugin/lua.vim` (`setlocal foldexpr=v:lua.manillua.foldexpr(v:lnum)`) | Yes (every line on fold evaluation) |
| `lua/manillua.lua`: `manillua.foldtext` | `after/ftplugin/lua.vim` (`foldtext`) | Yes (every visible closed fold) |

## 5. Exactness Contract

- **Regime A (Exact discrete equivalence):** For every buffer line and `line_num`, `manillua.foldexpr(line_num)` and `manillua.foldtext(...)` must return the exact same string as unmodified `master` (`822d42f`), including every Vim regex quirk of the existing patterns (`function_start`, `object_property_start`, `comment_start`, `comment_level`).

## 6. Role of Rattle

- x86-64 Linux (`rattle-opt` branch): proves total equivalence (`#![total]`, `0` axioms) between sequential prefix/keyword classification (`manillua_base`) and first-byte dispatched classification (`manillua_opt`), and exports `libmanillua_rattle.so` for LuaJIT FFI parity.
- Upstream PR branch: clean pure-Lua patch in `lua/manillua.lua` + plenary test suite with zero Rattle artifacts.
