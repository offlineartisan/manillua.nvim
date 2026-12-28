#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT/rattle_opt"

bazel test \
  --disk_cache="${RATTLE_BAZEL_DISK_CACHE:-$HOME/.cache/rattle-bazel-disk-cache}" \
  --local_resources=cpu=4 \
  --nocache_test_results \
  //base:manillua_base_test //opt:manillua_opt_test

bazel build \
  --disk_cache="${RATTLE_BAZEL_DISK_CACHE:-$HOME/.cache/rattle-bazel-disk-cache}" \
  --local_resources=cpu=4 \
  //:manillua_bridge //:libmanillua_rattle.so

mkdir -p build
cp -f bazel-bin/libmanillua_rattle.so build/

cd "$ROOT"
luajit rattle_opt/harness/verify_and_bench.lua rattle_opt/build/libmanillua_rattle.so
echo "CHECK PASS: manillua.nvim"
