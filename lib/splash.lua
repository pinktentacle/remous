-- the opening: an eddy in the pool. Specks of the water swirl round it
-- and unwind into the title, while a jellyfish pulses below, a swimmer
-- brushes a stone that rings, and bubbles rise from a vent and break at
-- the surface. Silent; any key skips it.

local Title = include("lib/title")

local S = {}

S.DUR = 3.3
local WORD = "remous"
local SC = 3
local TY = 13                         -- the title's ascender line
local SURF, FLOOR = 6, 57             -- the water's surface, the sand
local CX, CY = 64, 30                 -- the eddy's eye
local UNWIND0, UNWIND1 = 0.75, 1.45   -- the specks leave the eddy between these
local FLY = 0.6
local DUST = 24                       -- specks that stay specks
local JX = 19                         -- the jellyfish
local VENT = 121                      -- the vent the bubbles rise from
local BUBBLES = { 0.15, 0.7, 1.2, 1.75 }
local STONE_X, BRUSH = 92, 2.0        -- a stone on the sand, brushed then
local SUB0 = 2.3

local function ease(x) x = util.clamp(x, 0, 1); return 1 - (1 - x) ^ 3 end
local function smooth(x) x = util.clamp(x, 0, 1); return x * x * (3 - 2 * x) end
local function lv(x) return util.clamp(math.floor(x + 0.5), 0, 15) end

-- the same scatter every time
local function hash(i, k)
  local h = math.sin(i * 12.9898 + k * 78.233) * 43758.5453
  return h - math.floor(h)
end

-- a circle that starts where it is drawn, not joined to the last point
local function ring(x, y, r)
  screen.move(x + r, y)
  screen.circle(x, y, r)
end

-- where a speck of the eddy is: the inner ones turn faster, and the eddy
-- tightens as it spins up
local function whirl(r0, a0, t)
  local r = r0 * (1 - 0.3 * smooth(t / 1.4))
  local a = a0 + t * 5.5 / (1 + r * 0.09)
  return CX + math.cos(a) * r * 1.6, CY + math.sin(a) * r * 0.62
end

-- a speck's starting angle: on one of two arms, which the eddy winds up
local function arm(r0, n)
  return math.floor(hash(n, 2) * 2) * math.pi + r0 * 0.12 + (hash(n, 6) - 0.5) * 0.6
end

local function surface_y(x, t)
  return SURF + math.sin(x * 0.11 + t * 1.5) * 0.7 + math.sin(x * 0.043 - t * 0.6) * 0.6
end

local cells, x0
local function layout()
  if cells then return end
  cells = Title.cell_list(WORD, SC)
  x0 = math.floor(64 - Title.cells(WORD) * SC / 2)
  for n, c in ipairs(cells) do
    c.r0 = 6 + hash(n, 1) * 30
    c.a0 = arm(c.r0, n)
    c.t = UNWIND0 + hash(n, 3) * (UNWIND1 - UNWIND0)
    c.on = hash(n, 4) * 0.35
  end
end

local function water(t, f)
  -- light from above, in slow shafts
  screen.level(lv(1 * f))
  for i = 0, 2 do
    local x = 14 + i * 44 + math.sin(t * 0.23 + i * 2.1) * 9
    screen.move(x, SURF + 1)
    screen.line(x + 9, SURF + 1)
    screen.line(x + 24, FLOOR + 1)
    screen.line(x + 8, FLOOR + 1)
    screen.close()
    screen.fill()
  end
  -- the sand, with its pebbles
  screen.level(lv(2 * f))
  screen.move(0, 64)
  for x = 0, 128, 8 do screen.line(x, FLOOR + 2 + math.sin(x * 0.09) * 1.2) end
  screen.line(128, 64)
  screen.close()
  screen.fill()
  for i = 1, 20 do
    screen.level(lv((3 + math.floor(hash(i, 40) * 3)) * f))
    screen.rect(math.floor(hash(i, 41) * 128), math.floor(FLOOR + 4 + hash(i, 42) * 3), 1, 1)
    screen.fill()
  end
  -- the surface, never still
  screen.level(lv(8 * f))
  screen.move(0, surface_y(0, t))
  for x = 4, 128, 4 do screen.line(x, surface_y(x, t)) end
  screen.stroke()
  screen.level(lv(2 * f))
  screen.move(0, SURF + 2 + math.sin(-t * 1.1) * 0.6)
  for x = 6, 128, 6 do screen.line(x, SURF + 2 + math.sin(x * 0.07 - t * 1.1) * 0.6) end
  screen.stroke()
end

-- a jellyfish rising slowly, its bell beating
local function jelly(t, f)
  local p = (t / 0.6) % 1
  local c = math.exp(-p * 6)
  local y = 50 - t * 1.6
  local w, h = 6 - 1.6 * c, 4 + 1.2 * c
  screen.level(lv(4 * f))
  for k = -1, 1 do
    local x = JX + k * w * 0.55
    screen.move(x, y)
    for j = 1, 4 do screen.line(x + math.sin(t * 4 + j * 1.3 + k) * 1.2, y + j * 2) end
    screen.stroke()
  end
  screen.level(lv(5 * f))
  screen.move(JX - w, y)
  screen.curve(JX - w, y - h * 1.3, JX + w, y - h * 1.3, JX + w, y)
  screen.close()
  screen.fill()
  screen.level(lv(11 * f))
  screen.move(JX - w, y)
  screen.curve(JX - w, y - h * 1.3, JX + w, y - h * 1.3, JX + w, y)
  screen.stroke()
end

-- a stone on the sand: a swimmer brushes it and it rings
local function stone(t, f)
  local a = t - BRUSH
  local glow = (a > 0) and math.exp(-a / 0.35) or 0
  screen.level(lv((3 + 10 * glow) * f))
  screen.rect(STONE_X - 3, FLOOR - 5, 7, 1)
  screen.rect(STONE_X - 4, FLOOR - 4, 9, 3)
  screen.rect(STONE_X - 3, FLOOR - 1, 7, 1)
  screen.fill()
  local l = lv(8 * (1 - a / 0.5) * f)
  if a > 0 and l >= 2 then
    screen.level(l)
    ring(STONE_X + 0.5, FLOOR - 3, 5 + a * 26)
    screen.stroke()
  end
  -- the swimmer: in from the left, down to the stone, away up to the right
  local x = -6 + (t - (BRUSH - 1.1)) * 88
  if x > -6 and x < 134 then
    local y
    if x <= STONE_X then
      y = 41 + 9 * smooth((x - 30) / (STONE_X - 30))
    else
      y = 50 - (x - STONE_X) * 0.35
    end
    x, y = math.floor(x), math.floor(y)
    local wag = (math.sin(t * 22) > 0) and 1 or 0
    screen.level(lv(6 * f))
    screen.rect(x - 2, y - 1 + wag, 1, 1)
    screen.rect(x - 2, y + wag, 1, 1)
    screen.fill()
    screen.level(lv(10 * f))
    screen.rect(x - 1, y, 3, 1)
    screen.fill()
    screen.level(lv(14 * f))
    screen.rect(x + 2, y, 1, 1)
    screen.fill()
  end
end

-- bubbles from the vent, rising faster as they go; each breaks at the
-- surface with a few drops thrown up and a ripple either side
local function bubbles(t, f)
  screen.level(lv(4 * f))
  screen.rect(VENT - 2, FLOOR + 1, 5, 1)
  screen.fill()
  for k, b0 in ipairs(BUBBLES) do
    local a = t - b0
    if a > 0 then
      local v = 32 + hash(k, 20) * 10
      local y = FLOOR - 2 - a * v
      if y > SURF + 1 then
        local x = VENT + math.sin(a * 6 + k) * 1.2
        local r = 1.2 + hash(k, 21) + (FLOOR - y) * 0.012
        screen.level(lv(7 * f))
        ring(x, y, r)
        screen.stroke()
        screen.level(lv(12 * f))
        screen.rect(math.floor(x - r * 0.5), math.floor(y - r * 0.5), 1, 1)
        screen.fill()
      else
        local pa = a - (FLOOR - 3 - SURF) / v
        if pa < 0.35 then
          local l = lv(13 * (1 - pa / 0.35) * f)
          screen.level(l)
          for j = 1, 3 do
            local sx = VENT + ((j - 2) * 14 + (hash(k * 3 + j, 22) - 0.5) * 6) * pa
            local sy = SURF - (22 + hash(k * 3 + j, 23) * 14) * pa + 100 * pa * pa
            if sy <= SURF then screen.rect(math.floor(sx), math.floor(sy), 1, 1) end
          end
          screen.fill()
          -- (a ripple dimmer than the surface would cut it: not drawn)
          local rl = lv(8 * (1 - pa / 0.35) * f)
          for side = -1, 1, 2 do
            local rx = VENT + side * (2 + pa * 30)
            if rl >= 2 then
              screen.level(rl)
              screen.move(rx - 2, SURF + 0.5)
              screen.line(rx, SURF - 1.2)
              screen.line(rx + 2, SURF + 0.5)
              screen.stroke()
            end
          end
        end
      end
    end
  end
end

function S.draw(t)
  layout()
  screen.clear()
  screen.aa(0)
  screen.line_width(1)
  local fade = util.clamp((S.DUR - t) / 0.4, 0, 1)
  water(t, fade)
  -- the specks that stay specks, turning on as the eddy calms
  local calm = 1 - 0.7 * smooth((t - 1.8) / 0.8)
  for k = 1, DUST do
    local r0 = 4 + hash(k, 50) * 38
    local x, y = whirl(r0, arm(r0, k + 500), t)
    local l = lv((2 + 2 * hash(k, 52)) * util.clamp(t / 0.4, 0, 1) * calm * fade)
    if l >= 2 then
      screen.level(l)
      screen.rect(math.floor(x), math.floor(y), 1, 1)
      screen.fill()
    end
  end
  jelly(t, fade)
  stone(t, fade)
  bubbles(t, fade)
  -- the title: each cell a speck of the eddy, unwinding to its place
  for n, c in ipairs(cells) do
    local on = util.clamp((t - c.on) / 0.3, 0, 1)
    if on > 0 then
      local tx, ty = x0 + c[1], TY + c[2]
      local u = (t - c.t) / FLY
      local x, y, sz, l = tx, ty, SC, 15
      if u < 1 then
        local wx, wy = whirl(c.r0, c.a0, t)
        local e = (u > 0) and ease(u) or 0
        x, y = wx + (tx - wx) * e, wy + (ty - wy) * e
        sz = (e > 0.7) and SC or ((e > 0.3) and 2 or 1)
        l = ((5 + 5 * hash(n, 5)) * (1 - e) + 15 * e) * on
      end
      l = lv(l * fade)
      if l >= 2 then
        screen.level(l)
        screen.rect(math.floor(x + 0.5), math.floor(y + 0.5), sz, sz)
        screen.fill()
      end
    end
  end
  -- the line under it
  if t > SUB0 then
    screen.font_face(1)
    screen.font_size(8)
    screen.level(lv(util.clamp((t - SUB0) / 0.35, 0, 1) * 10 * fade))
    screen.move(64, 63)
    screen.text_center("creatures that make music")
  end
end

return S
