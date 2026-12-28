local ffi = require "ffi"

ffi.cdef [[
  uint32_t manillua_rattle_classify_base(const uint8_t *line_ptr, size_t line_len);
  uint32_t manillua_rattle_classify_opt(const uint8_t *line_ptr, size_t line_len);
  uint32_t manillua_rattle_dash2_base(const uint8_t *line_ptr, size_t line_len);
  uint32_t manillua_rattle_dash2_opt(const uint8_t *line_ptr, size_t line_len);
]]

local so_path = arg[1] or "rattle_opt/build/libmanillua_rattle.so"
local lib = ffi.load(so_path)

local samples = {
  "",
  "end",
  "end ",
  " end",
  "local M = {}",
  "local x = 1",
  "local  = {}",
  "function M.foo()",
  "function M.foo(a, b)",
  "function foo()",
  "%function foo()",
  "%sssfunction foo()",
  "%local function foo()",
  "%a.b = function()",
  "--- docstring",
  "-- comment",
  "--[^-] special",
  "-- 1: section",
  "--1: section",
  "-- 12: multi",
  "return M",
  "return",
  "  return M",
  "  -- {{{",
  "  -- }}}",
}

for _, s in ipairs(samples) do
  local p = ffi.cast("const uint8_t*", s)
  local cb = lib.manillua_rattle_classify_base(p, #s)
  local co = lib.manillua_rattle_classify_opt(p, #s)
  assert(cb == co, string.format("classify mismatch on %q: base=%d opt=%d", s, cb, co))
  local db = lib.manillua_rattle_dash2_base(p, #s)
  local do_ = lib.manillua_rattle_dash2_opt(p, #s)
  assert(db == do_, string.format("dash2 mismatch on %q: base=%d opt=%d", s, db, do_))
end
print("FFI PARITY PASS: manillua rattle-base == rattle-opt on all samples")
