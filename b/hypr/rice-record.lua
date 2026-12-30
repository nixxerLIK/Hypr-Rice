-- Запоминает все бинды, чтобы программа могла их показывать и переносить
rice_binds = {}
local names = {}
local exec, bind, unbind = hl.dsp.exec_cmd, hl.bind, hl.unbind

local function norm(keys)
    local parts = {}
    for p in tostring(keys):gmatch("[^+]+") do parts[#parts + 1] = p:match("^%s*(.-)%s*$"):upper() end
    return table.concat(parts, " + ")
end

hl.dsp.exec_cmd = function(cmd, ...)
    local action = exec(cmd, ...)
    names[action] = cmd
    return action
end
hl.bind = function(keys, action, opts, ...)
    local label = (type(opts) == "table" and opts.description) or names[action] or "действие Hyprland"
    rice_binds[norm(keys)] = { action = action, opts = opts, label = label }
    return bind(keys, action, opts, ...)
end
hl.unbind = function(keys, ...)
    rice_binds[norm(keys)] = nil
    return unbind(keys, ...)
end
