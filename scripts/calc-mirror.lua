#!/usr/bin/env lua

local function usage()
    print([[
Usage:
  lua scripts/calc-mirror.lua <src_w> <src_h> --w <dst_w>
  lua scripts/calc-mirror.lua <src_w> <src_h> --h <dst_h>
  lua scripts/calc-mirror.lua <src_w> <src_h> --scale <factor>

Contoh:
  lua scripts/calc-mirror.lua 340 221 --w 420
  lua scripts/calc-mirror.lua 340 221 --h 273
  lua scripts/calc-mirror.lua 49 18 --scale 6
]])
end

local function round(n)
    return math.floor(n + 0.5)
end

local src_w = tonumber(arg[1])
local src_h = tonumber(arg[2])
local mode = arg[3]
local val = tonumber(arg[4])

if not src_w or not src_h or src_w <= 0 or src_h <= 0 or not mode or not val or val <= 0 then
    usage()
    os.exit(1)
end

local dst_w, dst_h

if mode == "--w" then
    dst_w = round(val)
    dst_h = round(val * (src_h / src_w))
elseif mode == "--h" then
    dst_h = round(val)
    dst_w = round(val * (src_w / src_h))
elseif mode == "--scale" then
    dst_w = round(src_w * val)
    dst_h = round(src_h * val)
else
    usage()
    os.exit(1)
end

local src_ratio = src_w / src_h
local dst_ratio = dst_w / dst_h
local diff_pct = math.abs(dst_ratio - src_ratio) / src_ratio * 100
local scale_w = dst_w / src_w
local scale_h = dst_h / src_h
local is_pixel_perfect = (dst_w % src_w == 0) and (dst_h % src_h == 0) and (scale_w == scale_h)

print(string.format("src = { w = %d, h = %d }  (rasio: %.4f)", src_w, src_h, src_ratio))
print(string.format("dst = { w = %d, h = %d }  (rasio: %.4f, selisih: %.2f%%, skala: %.2fx)", dst_w, dst_h, dst_ratio, diff_pct, scale_w))

if is_pixel_perfect then
    print(string.format("Status: PIXEL PERFECT (%dx)", scale_w))
else
    local k_low = math.max(1, math.floor(scale_w))
    local k_high = k_low + 1
    print("Status: Tidak pixel perfect (skala pecahan)")
    print(string.format("Saran pixel perfect terdekat: %dx -> { w = %d, h = %d } | %dx -> { w = %d, h = %d }",
        k_low, src_w * k_low, src_h * k_low,
        k_high, src_w * k_high, src_h * k_high
    ))
end
