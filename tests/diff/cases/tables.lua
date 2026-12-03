-- diff/tables.lua -- array library behaviour.
local out = {}
local function add (fmt, ...) out[#out + 1] = string.format(fmt, ...) end

local t = { 3, 1, 2 }
table.sort(t)
add("sort %s", table.concat(t, ","))
table.sort(t, function (a, b) return a > b end)
add("sort> %s", table.concat(t, ","))

table.insert(t, 4)
table.insert(t, 1, 0)
add("insert %s", table.concat(t, ","))
add("remove %d %s", table.remove(t, 1), table.concat(t, ","))
add("remove-last %d", table.remove(t))

local src = { 10, 20, 30 }
local dst = { 1, 2, 3 }
table.move(src, 1, 3, 2, dst)
add("move %s", table.concat(dst, ","))

add("unpack %d %d %d", table.unpack({ 7, 8, 9 }))
add("unpack-range %d %d", table.unpack({ 7, 8, 9 }, 2, 3))
add("concat-empty [%s]", table.concat({}, ","))
add("concat-sep %s", table.concat({ "a", "b" }, "-", 1, 2))

local holes = { 1, 2, 3 }
holes[5] = 5
add("length %d", #holes)
local r = { pcall(table.concat, holes) }
add("concat-hole %s %s", tostring(r[1]), tostring((tostring(r[2]):gsub("^.-:%d+: ", ""))))

print(table.concat(out, "\n"))
