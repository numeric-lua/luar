-- diff/string_pack.lua -- pack/unpack byte layout.
local out = {}
local function add (fmt, ...) out[#out + 1] = string.format(fmt, ...) end
local function hex (s)
  local parts = {}
  for i = 1, #s do parts[#parts + 1] = string.format("%02x", s:byte(i)) end
  return table.concat(parts, " ")
end

add("i4 %s", hex(string.pack("<i4", 0x01020304)))
add("i4be %s", hex(string.pack(">i4", 0x01020304)))
add("i2 %s", hex(string.pack("<i2", -2)))
add("size %d", string.packsize("<i4i2"))
local a, b = string.unpack("<i4i2", string.pack("<i4i2", 7, -3))
add("round %d %d", a, b)
add("z %s", hex(string.pack("z", "hi")))
add("z-read %s", string.unpack("z", "hi\0rest"))
add("c1 %s", string.unpack("c2", "AB"))
add("f %s", hex(string.pack("<f", 1.5)))
add("d %s", tostring(string.unpack("<d", string.pack("<d", 2.5))))
add("align %d", string.packsize("!4i1i4"))
add("x %s", hex(string.pack("<i2x", 1)))
local ok, err = pcall(string.pack, "<i4", 2 ^ 40)
add("overflow %s", tostring((tostring(err):gsub("^.-:%d+: ", ""))))

print(table.concat(out, "\n"))
