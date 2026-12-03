-- diff/math.lua -- integer/float arithmetic and conversions.
local out = {}
local function add (fmt, ...) out[#out + 1] = string.format(fmt, ...) end

add("type %s %s", math.type(1), math.type(1.0))
add("maxint %d", math.maxinteger)
add("minint %d", math.mininteger)
add("wrap %d", math.maxinteger + 1)
add("div %d %d", 7 // 2, -7 // 2)
add("mod %d %d", 7 % 2, -7 % 2)
add("float-div %s", tostring(7 / 2))
add("modf %d %s", math.modf(3.75))
add("fmod %s", tostring(math.fmod(-7.5, 2)))
add("tointeger %s %s", tostring(math.tointeger(3.0)), tostring(math.tointeger(3.5)))
add("floor %d %d", math.floor(2.9), math.floor(-2.1))
add("ceil %d %d", math.ceil(2.1), math.ceil(-2.9))
add("abs %d", math.abs(-5))
add("huge %s", tostring(math.huge))
add("min %d max %d", math.min(3, 1, 2), math.max(3, 1, 2))
add("ult %s", tostring(math.ult(0, -1)))
add("int-div-zero %s", tostring((pcall(function () return 1 // 0 end))))
add("int-rem-zero %s", tostring((pcall(function () return 1 % 0 end))))

local ok, err = pcall(function () return 1.5 | 2 end)
add("bitop-missing %s", tostring(ok))
add("parse %s %s", tostring(tonumber("0x10")), tostring(tonumber("  12  ")))
add("parse-bad %s", tostring(tonumber("nope")))
add("parse-base %d", tonumber("ff", 16))

print(table.concat(out, "\n"))
