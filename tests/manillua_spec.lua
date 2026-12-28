local manillua = require('manillua')
local eq = assert.are.same

local function set_buf(lines)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_set_current_buf(buf)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  return buf
end

describe('manillua', function()
  describe('foldexpr', function()
    it('classifies standard Lua lines and fold rules', function()
      set_buf({
        'local vim = vim',
        '',
        '-- 3: section header',
        'local M = {}',
        '--- Docstring',
        'function M.foo(a)',
        '  local x = a + 1',
        'end',
        '',
        'function M.bar()',
        '  return 1',
        'end',
        'local y = 2',
        '-- {{{',
        '  local z = 3',
        '-- }}}',
        '--[^-] note',
        'function M.baz()',
        'end',
        '%local function weird()',
        '%obj.fn = function()',
        'return M',
      })

      local expected = {
        '>1',  -- 1: first line
        '=',   -- 2: empty
        '>3',  -- 3: comment_level
        '>1',  -- 4: object_start
        '>2',  -- 5: docstring_start
        '>2',  -- 6: object_property_start
        '=',   -- 7: body
        '=',   -- 8: end followed by blank line
        '=',   -- 9: empty
        '>2',  -- 10: object_property_start
        '=',   -- 11: indented return
        's1',  -- 12: end followed by non-blank
        '=',   -- 13: regular local
        'a1',  -- 14: foldmarker start
        '=',   -- 15: body
        's1',  -- 16: foldmarker end
        's1',  -- 17: comment_start followed by object_property_start
        '>2',  -- 18: object_property_start
        's1',  -- 19: end followed by non-blank
        '>1',  -- 20: function_start (%local function)
        '>2',  -- 21: object_property_start (%obj.fn = function()
        '>1',  -- 22: module_return
      }

      for i, exp in ipairs(expected) do
        eq(exp, manillua.foldexpr(i))
      end
    end)

    it('handles comment_start not followed by object_property_start', function()
      set_buf({
        'local M = {}',
        '--[^-] standalone',
        'local x = 1',
      })
      eq('=', manillua.foldexpr(2))
    end)

    it('ignores multi-digit comment_level patterns matching upstream', function()
      set_buf({
        'local M = {}',
        '-- 12: not matched by \\W*\\d:',
        '--1: matched',
      })
      eq('=', manillua.foldexpr(2))
      eq('>1', manillua.foldexpr(3))
    end)
  end)

  describe('foldtext', function()
    it('formats object and object property fold headers', function()
      set_buf({
        'local M = {}',
        'function M.public_fn(a)',
        'function M._private_fn(a)',
        'local x = 1',
      })
      eq('Object: M', manillua.foldtext(1, 4, 1))
      eq('―→         public   M.public_fn                ', manillua.foldtext(2, 3, 2))
      eq('―→         private  M._private_fn              ', manillua.foldtext(3, 4, 2))
      eq('local x = 1', manillua.foldtext(4, 4, 1))
    end)
  end)
end)
