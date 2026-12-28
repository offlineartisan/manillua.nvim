local vim = vim
local str_util = require('str_util')
local nvim_buf_get_lines = vim.api.nvim_buf_get_lines
local byte = string.byte
local find = string.find
local sub = string.sub

local SAME = '='
local START_1 = '>1'
local START_2 = '>2'
local ADD_1 = 'a1'
local SUB_1 = 's1'

local l = {}
l.same = SAME
l.subtract = function(amount) return string.format("s%s", amount) end
l.add      = function(amount) return string.format("a%s", amount) end
l.start    = function(level)  return string.format(">%s", level)  end
l.finish   = function(level)  return string.format("<%s", level)  end

local patterns = {}

patterns.object_start = '^local .* = {}'
patterns.object_property_start = {
  [[^%.*\..* = function(]],
  [[^function .*\..*(]],
}

patterns.function_start = [[^%s*\%[local ]function]]
patterns.comment_start = "^--\\[^-]"
patterns.docstring_start = [[^---]]
patterns.end_only = '^end$'

patterns.module_return= '^return'

patterns.comment_level = [[^--\W*\d:]]

_, patterns.fold_marker_start = pcall(function() return vim.split(vim.wo.foldmarker, ",")[1] end)
_, patterns.fold_marker_end = pcall(function() return vim.split(vim.wo.foldmarker, ",")[2] end)

local fold_marker_start = patterns.fold_marker_start
local fold_marker_end = patterns.fold_marker_end
local fold_marker_start_plain = type(fold_marker_start) == 'string'
  and find(fold_marker_start, '[%(%)%.%%%+%-%*%?%[%]%^%$]') == nil
local fold_marker_end_plain = type(fold_marker_end) == 'string'
  and find(fold_marker_end, '[%(%)%.%%%+%-%*%?%[%]%^%$]') == nil

local function get_line(line_num)
  if line_num < 1 then
    return ''
  end
  return nvim_buf_get_lines(0, line_num - 1, line_num, false)[1] or ''
end

local function is_object_start(str)
  return sub(str, 1, 6) == 'local ' and find(str, ' = {}', 7, true) ~= nil
end

local function is_object_property_pct(str)
  local dot = find(str, '.', 2, true)
  return dot ~= nil and find(str, ' = function(', dot + 1, true) ~= nil
end

local function is_object_property_fn(str)
  if sub(str, 1, 9) ~= 'function ' then
    return false
  end
  local dot = find(str, '.', 10, true)
  return dot ~= nil and find(str, '(', dot + 1, true) ~= nil
end

local function is_object_property_start(str)
  local b0 = byte(str, 1)
  if b0 == 37 then
    return is_object_property_pct(str)
  elseif b0 == 102 then
    return is_object_property_fn(str)
  end
  return false
end

local local_prefixes = { 'l', 'lo', 'loc', 'loca', 'local', 'local ' }
local function is_function_start_pct(str)
  local i = 2
  while byte(str, i) == 115 do
    i = i + 1
  end
  if sub(str, i, i + 7) == 'function' then
    return true
  end
  for _, prefix in ipairs(local_prefixes) do
    local p_len = #prefix
    if sub(str, i, i + p_len - 1) == prefix and sub(str, i + p_len, i + p_len + 7) == 'function' then
      return true
    end
  end
  return false
end

--- Match `str` to `patterns`
-- @param str string - The string to match
-- @param patterns table|string - A single or list of patterns to match upon
local function matches(str, pat)
  if type(pat) == 'string' then
    return vim.fn.match(str, pat) ~= -1
  else
    for _, v in ipairs(pat) do
      if vim.fn.match(str, v) > -1 then
        return true
      end
    end

    return false
  end
end

local manillua = {}

--- Fold Expression Function
-- Handles all of the folding logic.
--
-- TODO: Make it possible to turn off / on docstring folding into next funcion, not folded, etc.
function manillua.foldexpr(line_num)
  if line_num == nil then
    line_num = vim.v.lnum
  end

  if line_num == 1 then
    return START_1
  end

  local line = get_line(line_num)

  if line == '' then
    -- TODO: Better 'import' catching and maybe make it level 2
    return SAME
  end

  local b0 = byte(line, 1)

  if b0 == 45 and byte(line, 2) == 45 and find(line, '^%-%-[^%w_]*%d:') then
    local start, finish = find(line, '[0-9]+')

    return '>' .. sub(line, start, finish)
  end

  if b0 == 101 and line == 'end' then
    if get_line(line_num + 1) == '' then
      return SAME
    end

    return SUB_1
  end

  if fold_marker_start and find(line, fold_marker_start, 1, fold_marker_start_plain) then
    return ADD_1
  end

  if fold_marker_end and find(line, fold_marker_end, 1, fold_marker_end_plain) then
    return SUB_1
  end

  if b0 == 37 then
    if is_function_start_pct(line) then
      return START_1
    end
    if is_object_property_pct(line) then
      return START_2
    end
  elseif b0 == 108 then
    if is_object_start(line) then
      return START_1
    end
  elseif b0 == 102 then
    if is_object_property_fn(line) then
      return START_2
    end
  elseif b0 == 45 then
    if sub(line, 1, 3) == '---' then
      return START_2
    end
    if sub(line, 1, 6) == '--[^-]' then
      if is_object_property_start(get_line(line_num + 1)) then
        return SUB_1
      else
        return SAME
      end
    end
  elseif b0 == 114 then
    if sub(line, 1, 6) == 'return' then
      return START_1
    end
  end

  -- TODO: "spec" files
  _ = [[
  " Old vimscript code
  if s:matches(line, s:test_start)
    return ">1"
  endif
  if s:matches(line, s:nested_test_start)
    return "a1"
  endif

  if s:matches(line, s:test_case_start)
    return "a1"
  endif

  if s:matches(line, '^\s*end)$')
    return "s1"
  endif

  if s:matches(line, '^\s*before_each')
    return "a1"
  endif
  ]]

  return SAME
end

--- Fold text
-- blah
function manillua.foldtext(line_start, line_end, fold_level)
  if line_start == nil then
    line_start = vim.v.foldstart
  end

  if line_end == nil then
    line_end = vim.v.foldend
  end

  if fold_level == nil then
    fold_level = vim.v.foldlevel
  end

  local start_line = get_line(line_start)

  if fold_level == 1 and is_object_start(start_line) then
    return string.format('Object: %s', vim.split(start_line, ' ')[2])
  end

  if fold_level >= 1 and is_object_property_start(start_line) then
    local object_props = manillua._get_object_property_attributes(start_line)

    -- TODO: Add back in the args, but I don't really like them usually.
    --  object_props.args
    return string.format(
      '―→ %7s %-8s %s%s%-25s',
      object_props.prefix,
      object_props.scope,
      object_props.object,
      object_props.separator,
      object_props.name
    )
  end

  return start_line
end

function manillua._get_object_property_attributes(text)
  local object, name, args
  if matches(text, '^function') then
    local temp = vim.fn.matchlist(text, [[^function \(.*\)(]])
    local intermediate = vim.split(temp[2], '.', true)
    object = intermediate[1]
    name = intermediate[2]

    args = '...'
  else
    return 'that way'
  end

  local prefix = ''
  local scope
  if str_util.startswith(name, '_') then
    scope = 'private'
  else
    scope = 'public'
  end


  local separator = '.'

  return {
    prefix=prefix,
    scope=scope,
    object=object,
    separator=separator,
    name=name,
    args=args
  }
end


--[[
function! s:is_self_function(line)
  if s:matches(a:line, 'self')
    return v:true
  end

  return v:false
endfunction

function! LuaFoldText(...) abort
  let start = get(a:000, 0, v:foldstart)
  let end = get(a:000, 1, v:foldend)

  let start_line = getline(start)

  if start == 1 && s:matches(start_line, 'require')
    return '-- Includes'
  endif

  if v:foldlevel == 1 && s:matches(start_line, s:object_start)
    return printf('Object: %s', split(start_line, ' ')[1])
  endif

  if s:matches(start_line, s:object_property_start)
    call add(g:lua_folds, start_line)

    if s:matches(start_line, '^function')
      let important = matchlist(start_line, '^function \(.*\)(')[1]
      let object = split(important, '\.')[0]
      let name = split(important, '\.')[1]
      let args = "...)"
    else
      let object = split(start_line, '\.')[0]
      let name = join(split(split(start_line, ' ')[0], '\.')[1:], '.')
      let args = split(split(start_line, 'function(')[1], ' return')[0]
    endif

    let self_function = s:is_self_function(start_line)
    let prefix = self_function ? '' : 'static'
    let scope = s:matches(start_line, '^\S*\._') ? 'private' : 'public'
    let separator = self_function ? ':' : '.'

    return printf('―→ %7s %-8s %s%s%-25s (%s', prefix, scope, object, separator, name, args)
  endif

  if s:matches(start_line, '^---')
    return '===== ' . strpart(start_line, 4) . ' ====='
  endif

  if s:matches(start_line, '^\s*--')
    return repeat('  ', v:foldlevel) . substitute(start_line, '^\s*--', '', '')
  endif

  if s:matches(start_line, s:test_start) || s:matches(start_line, s:nested_test_start)
    let briefcase = std#os#has_windows() ? '[]' : '🗄'
    let match_list = matchlist(tr(start_line, "'", '"'), 'describe("\(.*\)"')
    return len(match_list) > 0 ?
          \ printf('%s%s Describe => %s', repeat(' ', v:foldlevel), briefcase, match_list[1])
          \ : start_line
  endif

  if s:matches(start_line, s:test_case_start)
    let emoji_character = std#os#has_windows() ? '>>' : '💼'
    let match_list = matchlist(tr(start_line, "'", '"'), 'it("\(.*\)"')
    return len(match_list) > 0 ?
          \ printf('%s%s It %s', repeat(' ', v:foldlevel), emoji_character, match_list[1])
          \ : start_line
  endif


  return getline(start)
endfunction
--]]

return manillua
