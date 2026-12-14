-- Zwevende vensters schuiven mee met de camera van het werkblad.
local root = "config/hypr/lua/spatial"
local registered
local moves = {}
local function win(address, extra)
    local w = { address = address, title = "App " .. address, floating = true, mapped = true,
        pinned = false, fullscreen = 0, workspace = { id = 4 }, at = { x = 100, y = 100 }, size = { x = 300, y = 200 } }
    for k, v in pairs(extra or {}) do w[k] = v end
    return w
end
local windows = {
    win("0xA"),
    win("0xB", { pinned = true }),
    win("0xC", { fullscreen = 1 }),
    win("0xD", { workspace = { id = 5 } }),
    win("0xE", { title = "qs-master" }),
}

_G.__hyprscroll2d_layout_registered = nil
_G.__hyprscroll2d_focus_subscription = nil
_G.hl = {
    get_windows = function() return windows end,
    layout = { register = function(name, provider) registered = provider end },
    on = function() return true end,
    dispatch = function(d) if d.kind == "move" then table.insert(moves, d) end end,
    dsp = {
        layout = function(m) return { kind = "layout", message = m } end,
        focus = function(o) return { kind = "focus" } end,
        event = function(e) return { kind = "event" } end,
        window = { move = function(o) o.kind = "move"; return o end },
    },
}
assert(loadfile(root .. "/init.lua"))()
local config = rawget(_G, "__kingstra_spatial_config")

local function target(id)
    return { window = { stable_id = id, address = "0x" .. id, workspace = { id = 4 }, layout = { name = "lua:hyprscroll2d" } },
        place = function(self, box) self.placed = box end }
end
local ctx = { area = { x = 0, y = 0, w = 1000, h = 800 }, targets = { target("T1") } }

registered.recalculate(ctx)
assert(#moves == 0, "first layout must only set a baseline")

registered.layout_msg(ctx, "panby 150 -40")
registered.recalculate(ctx)
assert(#moves == 1, "expected exactly one floating window to move, got " .. #moves)
local m = moves[1]
assert(m.window == "address:0xA" and m.relative == true and m.x == -150 and m.y == 40,
    string.format("wrong move: %s %s %s", tostring(m.window), tostring(m.x), tostring(m.y)))
print("ok - floating window follows the camera; pinned, fullscreen, shell and other workspaces stay")

registered.recalculate(ctx)
assert(#moves == 1, "an unchanged camera must not move windows again")
print("ok - unchanged camera does not move floating windows")

-- Hele pagina verschuiven: precies één pitch.
moves = {}
registered.layout_msg(ctx, "settle")
registered.recalculate(ctx)
moves = {}
registered.layout_msg(ctx, "pan right")
registered.recalculate(ctx)
assert(#moves == 1 and moves[1].y == 0 and moves[1].x < -500, "page pan should move the float one page left")
print("ok - page pan moves floating windows one page")

-- Uitgezet: camera schuift, vensters blijven staan, en weer aan geeft geen inhaalsprong.
moves = {}
config.float_follow = false
registered.layout_msg(ctx, "pan left")
registered.recalculate(ctx)
assert(#moves == 0, "float_follow=false must keep floating windows fixed")
config.float_follow = true
registered.recalculate(ctx)
assert(#moves == 0, "turning it back on must not jump")
print("ok - float_follow=false keeps floating windows on the screen")
