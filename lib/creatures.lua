-- how the creatures look.
--
-- Swimmers have a spine: each joint follows the one before, so the body
-- bends into a turn, and a wave runs down it to the tail, faster as they
-- go faster. Four kinds: a tetra with its bright stripe, an angelfish, an
-- eel, an anglerfish with its lamp; the angelfish and the anglerfish keep
-- upright, and turn about on themselves. Well fed, they are longer and
-- brighter.
--
-- A jellyfish's bell closes and opens; its arms and tentacles are strings
-- that follow it late. The beads on its rim are its count: one more lit at
-- each sixteenth, and all of them when it pulses.
--
-- Shells breathe out the bubbles: one grows in the mouth of the shell
-- through its count, and the shell opens to let it go.

local C = {}

local sin, cos, floor, pi = math.sin, math.cos, math.floor, math.pi
local function lv(x) return util.clamp(floor(x + 0.5), 0, 15) end

-- a circle that starts where it is drawn, not joined to the last point
local function ring(x, y, r)
  screen.move(x + r, y)
  screen.circle(x, y, r)
end

local function dot(x, y, l)
  screen.level(l)
  screen.rect(floor(x), floor(y), 1, 1)
  screen.fill()
end

-- ---------------------------------------------------------------- swimmers

-- n joints, length, half width along the body from the snout to the root of
-- the tail, how far the wave swings the tail; stiff: upright
local KINDS = {
  tetra = { n = 6, len = 8.5, w = { 0.5, 1.5, 1.7, 1.3, 0.8, 0.4 }, swing = 1.5 },
  angel = { n = 6, len = 8, w = { 0.3, 1.7, 3, 2.9, 1.5, 0.5 }, swing = 0.6, stiff = 0.35 },
  eel = { n = 11, len = 16.5, w = { 0.6, 1.1, 1.2, 1.2, 1.1, 1.1, 1, 0.9, 0.8, 0.6, 0.3 }, swing = 2.6 },
  angler = { n = 6, len = 9, w = { 1.5, 2.8, 3.2, 2.5, 1.2, 0.6 }, swing = 0.8, stiff = 0.45 },
}

-- which one comes: the tetra more often than the others
local DRAW = { "tetra", "tetra", "tetra", "angel", "angler", "eel", "angel", "tetra" }
function C.kind() return DRAW[math.random(#DRAW)] end

-- the spine: its joints pulled along behind the snout, then swung
local function spine(m, K, t, speed, grow)
  local seg = K.len * grow / (K.n - 1)
  local s = m.spine
  local hx, hy = m.vx / speed, m.vy / speed
  if K.stiff then
    -- the way it faces, from -1 to 1: it turns about through 0
    m.face = m.face or (hx >= 0 and 1 or -1)
    if math.abs(hx) > 0.15 then m.face = m.face + ((hx > 0 and 1 or -1) - m.face) * 0.14 end
    m.tilt = (m.tilt or 0) + (hy * K.stiff - (m.tilt or 0)) * 0.12
  elseif not s or math.abs(s[1][1] - m.x) + math.abs(s[1][2] - m.y) > 20 then
    s = {}
    for k = 1, K.n do s[k] = { m.x - hx * seg * (k - 1), m.y - hy * seg * (k - 1) } end
    m.spine = s
  end
  if not K.stiff then s[1][1], s[1][2] = m.x, m.y end
  for k = 2, K.stiff and 1 or K.n do
    local a, b = s[k - 1], s[k]
    local dx, dy = b[1] - a[1], b[2] - a[2]
    local d = math.sqrt(dx * dx + dy * dy)
    if d < 1e-3 then dx, dy, d = -hx, -hy, 1 end
    b[1], b[2] = a[1] + dx / d * seg, a[2] + dy / d * seg
  end
  -- (kept in tables of its own: this runs thirty times a second)
  local p = m.pts
  if not p then
    p = {}
    for k = 1, K.n do p[k] = { 0, 0, 0, 0 } end
    m.pts = p
  end
  -- (the wave's own clock: a change of speed does not make it jump)
  m.wave = (m.wave or m.ph) + (9 + speed * 7) * util.clamp(t - (m.seen or t), 0, 0.1)
  m.seen = t
  local f = m.wave
  if K.stiff then
    local way = m.face >= 0 and 1 or -1
    local d = math.sqrt(1 + m.tilt * m.tilt)
    local tx, ty = way / d, m.tilt / d
    local short = math.max(0.3, math.abs(m.face))
    for k = 1, K.n do
      local u = (k - 1) / (K.n - 1)
      local w = sin(f - u * 3) * K.swing * u * u
      local back = seg * (k - 1)
      local q = p[k]
      q[1], q[2], q[3], q[4] = m.x - tx * back * short, m.y - ty * back + w, tx, ty
    end
    return p
  end
  for k = 1, K.n do
    local a, b = s[math.max(1, k - 1)], s[math.min(K.n, k + 1)]
    local tx, ty = a[1] - b[1], a[2] - b[2]
    local d = math.sqrt(tx * tx + ty * ty) + 1e-6
    tx, ty = tx / d, ty / d
    local u = (k - 1) / (K.n - 1)
    local w = sin(f - u * (K.n > 8 and 6.5 or 3)) * K.swing * u * u * (0.45 + 0.55 * math.min(speed, 1.2))
    if K.n > 8 then w = w * 0.7 + sin(f - u * 6.5) * u * 0.8 end
    local q = p[k]
    -- a joint: where it is, and which way is forward there
    q[1], q[2], q[3], q[4] = s[k][1] - ty * w, s[k][2] + tx * w, tx, ty
  end
  return p
end

-- the outline, widened by w along the spine
local function body(p, K, grow, extra)
  local n = K.n
  local q = p[1]
  screen.move(q[1] + q[3] * 0.8, q[2] + q[4] * 0.8)
  for k = 1, n do
    q = p[k]
    local w = K.w[k] * grow + extra
    screen.line(q[1] - q[4] * w, q[2] + q[3] * w)
  end
  for k = n, 1, -1 do
    q = p[k]
    local w = K.w[k] * grow + extra
    screen.line(q[1] + q[4] * w, q[2] - q[3] * w)
  end
  screen.close()
  screen.fill()
end

-- a forked tail behind the last joint
local function tail(q, size, spread, l)
  screen.level(l)
  local x, y, tx, ty = q[1], q[2], q[3], q[4]
  screen.move(x + tx * 0.6, y + ty * 0.6)
  screen.line(x - tx * size - ty * spread, y - ty * size + tx * spread)
  screen.line(x - tx * size * 0.55, y - ty * size * 0.55)
  screen.line(x - tx * size + ty * spread, y - ty * size - tx * spread)
  screen.close()
  screen.fill()
end

-- m: x, y, vx, vy, energy, ph, kind, fade (0 alive, then frames), lit (when
-- it last made a note); f: how much of it shows
function C.fish(m, t, f)
  local K = KINDS[m.kind] or KINDS.tetra
  local e = util.clamp(m.energy, 0, 1)
  local speed = math.sqrt(m.vx * m.vx + m.vy * m.vy) + 1e-6
  local grow = 0.8 + 0.35 * e
  local rung = m.lit and math.exp(-(t - m.lit) / 0.22) or 0
  local b = (0.55 + 0.45 * e) * (f or 1)
  local p = spine(m, K, t, speed, grow)
  -- up: which side of the body is its back
  local up = p[1][3] >= 0 and 1 or -1
  local function at(k, side, out)
    local q = p[k]
    return q[1] + q[4] * up * side * out, q[2] - q[3] * up * side * out
  end
  local function L(x) return math.max(1, lv((x + rung * 7) * b)) end
  -- a dark edge, so that it stands out on what it crosses
  screen.level(0)
  body(p, K, grow, m.kind == "eel" and 1.4 or 0.9)
  if m.kind == "angel" then
    -- long fins swept back from the back and the belly, then one dark bar
    for side = -1, 1, 2 do
      local x1, y1 = at(3, side, K.w[3] * grow - 0.6)
      local x2, y2 = at(5, side, K.w[5] * grow - 0.4)
      local x3, y3 = at(6, side, 5 * grow + sin(t * 2.6 + m.ph + side) * 0.6)
      screen.level(L(5))
      screen.move(x1, y1)
      screen.line(x3, y3)
      screen.line(x2, y2)
      screen.close()
      screen.fill()
    end
    tail(p[6], 2.8 * grow, 1.7 * grow, L(5))
    screen.level(L(10))
    body(p, K, grow, 0)
    screen.level(L(3))
    local x1, y1 = at(4, 1, K.w[4] * grow)
    local x2, y2 = at(4, -1, K.w[4] * grow)
    screen.move(x1, y1)
    screen.line(x2, y2)
    screen.stroke()
  elseif m.kind == "eel" then
    -- a frill along the back, darker than the body
    screen.level(L(3))
    body(p, K, grow, 0.8)
    screen.level(L(8))
    body(p, K, grow, 0)
    for k = 3, K.n - 2, 2 do dot(p[k][1], p[k][2], L(13)) end
  elseif m.kind == "angler" then
    tail(p[6], 2.6 * grow, 2 * grow, L(4))
    screen.level(L(6))
    body(p, K, grow, 0)
    -- the belly, paler, and a small fin that fans
    local q = p[1]
    local bx1, by1 = at(2, -1, K.w[2] * grow * 0.75)
    local bx2, by2 = at(4, -1, K.w[4] * grow * 0.75)
    screen.level(L(9))
    screen.move(bx1, by1)
    screen.line(bx2, by2)
    screen.stroke()
    local fx, fy = at(4, -1, 0.6 + sin(t * 6 + m.ph) * 0.7)
    dot(fx, fy, L(2))
    dot(fx - q[3], fy, L(2))
    -- the mouth, wide open, with a tooth
    screen.level(0)
    screen.move(q[1] + q[3] * 1.4, q[2] + q[4] * 1.4 - 0.4)
    local mx, my = at(2, -1, 0.9)
    screen.line(mx, my)
    local jx, jy = at(1, -1, 1.9 * grow)
    screen.line(jx + q[3] * 1.2, jy)
    screen.close()
    screen.fill()
    dot(jx + q[3] * 0.4, jy - 0.4, L(13))
    -- the lamp, on its stalk: it swings, and flares with a note
    local sx, sy = at(2, 1, K.w[2] * grow)
    local lx = q[1] + q[3] * 3.4 + sin(t * 3 + m.ph) * 0.5
    local ly = q[2] + q[4] * 3.4 - 3.2
    screen.level(L(4))
    screen.move(sx, sy)
    screen.curve(sx, sy - 2.5, lx - q[3] * 1.5, ly - 1.5, lx, ly)
    screen.stroke()
    local glow = (0.65 + 0.35 * sin(t * 2.3 + m.ph * 3)) * (f or 1)
    screen.level(lv(3 * glow + 6 * rung))
    ring(lx, ly, 1.6 + rung)
    screen.fill()
    dot(lx, ly, lv(9 + 6 * math.max(glow, rung)))
  else
    tail(p[6], 2.8 * grow, 1.9 * grow, L(5))
    screen.level(L(6))
    body(p, K, grow, 0)
    -- the stripe
    screen.level(L(14))
    screen.move(p[2][1], p[2][2])
    for k = 3, 5 do screen.line(p[k][1], p[k][2]) end
    screen.stroke()
  end
  -- the eye
  local ex, ey = at(2, 1, m.kind == "angler" and 1.3 or 0.5)
  if m.kind == "eel" then ex, ey = p[1][1], p[1][2] end
  dot(ex, ey, (m.kind == "angel" or m.kind == "eel") and 0 or lv(15 * (f or 1)))
end

-- ---------------------------------------------------------------- jellyfish

-- a string hung from x, y: each joint goes where the one above was
local function follow(s, x, y, n, seg, t, ph, sway)
  if #s ~= n or math.abs(s[1][1] - x) + math.abs(s[1][2] - y) > 24 then
    for k = 1, n do s[k] = { x, y + (k - 1) * seg } end
    for k = n + 1, #s do s[k] = nil end
  end
  s[1][1], s[1][2] = x, y
  for k = 2, n do
    local a, b = s[k - 1], s[k]
    b[1] = b[1] + (a[1] + sin(t * 2.1 - k * 0.8 + ph) * sway - b[1]) * 0.3
    b[2] = b[2] + (a[2] + seg - b[2]) * 0.3
  end
end

local function string_of(s, l, last)
  local n = #s
  for k = 1, n - 1 do
    screen.level(lv(l + (last - l) * (k - 1) / math.max(1, n - 2)))
    screen.move(s[k][1], s[k][2])
    screen.line(s[k + 1][1], s[k + 1][2])
    screen.stroke()
  end
end

-- j: x, y, vx, size, pulse (1 to 0), count, ph; period: its count's length;
-- f: how much of it shows
function C.jelly(j, t, period, f)
  f = f or 1
  local c = j.pulse * j.pulse * (3 - 2 * j.pulse)
  local breath = sin(t * 1.4 + j.ph) * 0.04
  local w = j.size * (1.2 - 0.4 * c + breath) + 0.6
  local h = j.size * (0.95 + 0.4 * c - breath) + 0.8
  local lean = util.clamp((j.vx or 0) * 0.9, -0.35, 0.35)
  -- a point of the bell, leaning into the current
  local function at(x, y) return j.x + x - y * lean, j.y + y + x * lean * 0.5 end
  -- tentacles at the rim and arms in the middle, late behind the bell
  local nt = util.clamp(2 + j.size // 2, 3, 6)
  local joints = util.clamp(3 + j.size // 2, 4, 7)
  j.strings = j.strings or {}
  for k = 1, nt do
    j.strings[k] = j.strings[k] or {}
    local u = (k - 1) / (nt - 1) * 2 - 1
    local x, y = at(u * w * 0.86, 0.5)
    follow(j.strings[k], x, y, joints, j.size * 0.42 + 0.4, t, j.ph + k * 1.7, 0.45)
    string_of(j.strings[k], 5 * f, 2 * f)
  end
  for k = #j.strings, nt + 1, -1 do j.strings[k] = nil end
  j.arms = j.arms or { {}, {} }
  for k, s in ipairs(j.arms) do
    local x, y = at((k * 2 - 3) * w * 0.22, 0)
    follow(s, x, y, 4, j.size * 0.42 + 0.3, t, j.ph + k * 2.4, 0.7)
    screen.line_width(j.size >= 6 and 2 or 1)
    string_of(s, (7 + 4 * c) * f, 4 * f)
  end
  screen.line_width(1)
  -- the bell: clear, its edge brighter
  local function bell(k)
    local x1, y1 = at(-w * k, 0)
    local x2, y2 = at(-w * 1.02 * k, -h * 1.36 * k)
    local x3, y3 = at(w * 1.02 * k, -h * 1.36 * k)
    local x4, y4 = at(w * k, 0)
    screen.move(x1, y1)
    screen.curve(x2, y2, x3, y3, x4, y4)
  end
  screen.level(lv((3 + 5 * c) * f))
  bell(1)
  local lx, ly = at(0, 1.4)
  local rx, ry = at(w, 0)
  local qx, qy = at(-w, 0)
  screen.curve(rx, ry + 1, lx + w * 0.4, ly, lx, ly)
  screen.curve(lx - w * 0.4, ly, qx, qy + 1, qx, qy)
  screen.close()
  screen.fill()
  if j.size >= 5 then
    -- ribs from the crown to the rim
    screen.level(lv((5 + 5 * c) * f))
    local tx, ty = at(0, -h)
    for k = -1, 1, 2 do
      local x1, y1 = at(k * w * 0.42, -h * 0.5)
      local x2, y2 = at(k * w * 0.5, 0)
      screen.move(tx, ty)
      screen.curve(tx + k * w * 0.2, ty, x1, y1, x2, y2)
      screen.stroke()
    end
  end
  -- the heart of it, four petals that light with the pulse
  local l = lv((8 + 7 * c) * f)
  local hy = -h * 0.5
  local r = util.clamp(j.size * 0.16, 0.5, 1.3)
  for k = 0, 3 do
    local a = k * pi / 2 + pi / 4
    local x, y = at(cos(a) * w * 0.2, hy + sin(a) * h * 0.15)
    if r < 0.8 then
      dot(x, y, l)
    else
      screen.level(l)
      ring(x, y, r)
      screen.fill()
    end
  end
  screen.level(lv((9 + 6 * c) * f))
  bell(1)
  screen.stroke()
  -- the rim's beads: its count
  for k = 1, period do
    local u = (k - 0.5) / period * 2 - 1
    local x, y = at(u * w, 0.8 * (1 - u * u))
    dot(x, y, lv(((k <= j.count or c > 0.25) and 15 or 4) * f))
  end
end

-- ---------------------------------------------------------------- shells and bubbles

-- a bubble: hardly there but for its edge, lit from above
function C.bubble(x, y, r, f)
  f = f or 1
  if r < 1.3 then
    dot(x, y, lv(11 * f))
    return
  end
  screen.level(lv(1 * f))
  ring(x, y, r)
  screen.fill()
  screen.level(lv(6 * f))
  ring(x, y, r)
  screen.stroke()
  screen.level(lv(13 * f))
  screen.arc(x, y, r, pi * 1.02, pi * 1.62)
  screen.stroke()
  if r >= 3 then
    screen.level(lv(4 * f))
    screen.arc(x, y, r - 1.4, pi * 0.05, pi * 0.5)
    screen.stroke()
  end
  dot(x - r * 0.42, y - r * 0.45, lv(15 * f))
end

-- half of a shell: a low dome, way -1 up or 1 down, its lip in waves that
-- fit the other half's
local function lip(x, y, w, from, to, by)
  for k = from, to, by do
    screen.line(x + k / 4 * w, y + ((k % 2 == 0) and 0.8 or -0.8) * (1 - math.abs(k) / 5))
  end
end
local function valve(x, y, w, h, way, l, edge)
  screen.level(l)
  screen.move(x - w, y)
  screen.curve(x - w * 0.9, y + way * h * 1.3, x + w * 0.9, y + way * h * 1.3, x + w, y)
  lip(x, y, w, 3, -3, -1)
  screen.close()
  screen.fill()
  screen.level(edge)
  screen.move(x - w, y)
  lip(x, y, w, -3, 3, 1)
  screen.line(x + w, y)
  screen.stroke()
end

-- v: x, period, count, puff (1 to 0 after a bubble); ground: the sand
function C.shell(v, ground, f)
  f = f or 1
  local x = floor(v.x) + 0.5
  local ready = v.count / v.period
  local open = math.max(v.puff, ready * ready * 0.5)
  local y = ground + 1
  local gap = 1.6 + open * 3.6
  -- the dark of the mouth
  screen.level(0)
  screen.rect(x - 6, y - gap, 12, gap)
  screen.fill()
  valve(x, y, 7, 3, 1, lv((4 + 2 * v.puff) * f), lv((8 + 4 * v.puff) * f))
  -- the upper half, with three ribs
  valve(x, y - gap, 7, 3.4, -1, lv((5 + 3 * v.puff) * f), lv((10 + 5 * v.puff) * f))
  screen.level(lv(2 * f))
  for k = -1, 1 do
    screen.move(x + k * 3.6, y - gap - 1.2)
    screen.line(x + k * 1.8, y - gap - 2.8)
  end
  screen.stroke()
  -- and the bubble that grows in it
  if v.puff < 0.4 and v.count > 0 then
    C.bubble(x, y - gap * 0.5, 0.6 + ready * 1.3, f)
  end
end

return C
