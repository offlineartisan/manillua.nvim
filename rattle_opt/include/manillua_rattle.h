#ifndef MANILLUA_RATTLE_H
#define MANILLUA_RATTLE_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/*
 * Classify a Lua source line by first-byte prefix class for manillua.foldexpr:
 *   0 = empty or non-prefix-matching line
 *   1 = exact "end"
 *   2 = "--" prefix (comment_level / docstring / comment_start)
 *   3 = "%" prefix (function_start / object_property_start[1])
 *   4 = "local " prefix (object_start)
 *   5 = "function " prefix (object_property_start[2])
 *   6 = "return" prefix (module_return)
 */
uint32_t manillua_rattle_classify_base(const uint8_t *line_ptr, size_t line_len);
uint32_t manillua_rattle_classify_opt(const uint8_t *line_ptr, size_t line_len);

/*
 * Sub-classify "--" lines: 0 = none, 1 = docstring ("---"), 2 = comment_start ("--[^-]").
 */
uint32_t manillua_rattle_dash2_base(const uint8_t *line_ptr, size_t line_len);
uint32_t manillua_rattle_dash2_opt(const uint8_t *line_ptr, size_t line_len);

#ifdef __cplusplus
}
#endif

#endif /* MANILLUA_RATTLE_H */
