-- Применяет изменения из программы и отдаёт ей список биндов
local home = os.getenv("HOME")
local file = io.open(home .. "/.config/hypr/rice-binds.tsv")
if file then
    for line in file:lines() do
        local op, old, new, cmd = line:match("^([^\t]*)\t([^\t]*)\t([^\t]*)\t(.*)$")
        if op == "del" then
            hl.unbind(old)
        elseif op == "move" and rice_binds[old] then
            local b = rice_binds[old]
            hl.unbind(old)
            hl.unbind(new)
            hl.bind(new, b.action, b.opts)
            rice_binds[new].label = b.label
        elseif op == "set" or op == "replace" then
            if op == "replace" then hl.unbind(old) end
            hl.unbind(new)
            hl.bind(new, hl.dsp.exec_cmd(cmd))
        end
    end
    file:close()
end

local out = io.open(home .. "/.cache/rice-binds.tsv", "w")
if out then
    local keys = {}
    for k in pairs(rice_binds) do keys[#keys + 1] = k end
    table.sort(keys)
    for _, k in ipairs(keys) do
        out:write(k, "\t", (tostring(rice_binds[k].label):gsub("[\t\n]", " ")), "\n")
    end
    out:close()
end
