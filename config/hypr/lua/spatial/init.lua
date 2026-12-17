if rawget(_G, "__hyprscroll2d_layout_registered") then return true end

local function current_dir()
    local source = debug and debug.getinfo(1, "S").source
    if type(source) ~= "string" or source:sub(1, 1) ~= "@" then
        error("hyprscroll2d: unable to resolve layout directory")
    end
    return source:sub(2):match("^(.*)/[^/]*$")
end

local function load_relative(filename)
    local chunk, err = loadfile(current_dir() .. "/" .. filename)
    if not chunk then error(err) end
    return chunk()
end

local config = load_relative("config.lua")

-- Kingstra: eigen keuzes uit Instellingen › Overzicht. werkvlak-settings.py
-- past ze live aan via deze globale tabel.
do
    local home = os.getenv("XDG_CONFIG_HOME") or ((os.getenv("HOME") or "") .. "/.config")
    local file = io.open(home .. "/kingstra/werkvlak.json", "r")
    if file then
        local text = file:read("a") or ""
        file:close()
        local snap = tonumber(text:match('"snap"%s*:%s*([%d%.]+)'))
        if snap and snap >= 0 and snap <= 0.45 then config.snap = snap end
        local follow = text:match('"float_follow"%s*:%s*(%a+)')
        if follow == "false" then config.float_follow = false
        elseif follow == "true" then config.float_follow = true end
    end
end
_G.__kingstra_spatial_config = config
local core = load_relative("core.lua")
local storage = load_relative("storage.lua")
local workspaces = {}

local function safe_field(value, field)
    if value == nil then return nil end
    local ok, result = pcall(function() return value[field] end)
    if ok then return result end
end

local function target_id(target, index)
    local window = safe_field(target, "window")
    local stable_id = safe_field(window, "stable_id")
    if stable_id ~= nil then return tostring(stable_id) end
    local address = safe_field(window, "address")
    if address then return "address:" .. tostring(address) end
    return "target:" .. tostring(safe_field(target, "index") or index)
end

local function workspace_key(ctx)
    for _, target in ipairs(ctx.targets or {}) do
        local window = safe_field(target, "window")
        local workspace = safe_field(window, "workspace")
        local id = safe_field(workspace, "id")
        if id ~= nil then return "workspace:" .. tostring(id) end
        local name = safe_field(workspace, "name")
        if name then return "workspace-name:" .. tostring(name) end
    end
    local ok, active = pcall(function() return hl.get_active_workspace() end)
    if ok and active and safe_field(active,"id") then return "workspace:"..tostring(active.id) end
    return "global"
end

local function describe(ctx)
    local descriptors = {}
    local active_id = nil

    for index, target in ipairs(ctx.targets or {}) do
        local window = safe_field(target, "window")
        local id = target_id(target, index)
        descriptors[id] = {
            id = id,
            target = target,
            window = window,
            address = safe_field(window, "address"),
        }
        if safe_field(window, "active") then active_id = id end
    end

    return descriptors, active_id
end

local function cursor()
    local ok, pos = pcall(function() return hl.get_cursor_pos() end)
    if ok and type(pos) == "table" and tonumber(pos.x) and tonumber(pos.y) then
        return { x = tonumber(pos.x), y = tonumber(pos.y) }
    end
end

local function context(ctx)
    local key = workspace_key(ctx)
    local state = workspaces[key]
    if not state then
        state = core.new_state()
        local available = describe(ctx)
        -- Bij reload komen targets één voor één terug. Lees alle levende
        -- vensters, zodat de nog niet aangemelde tegels hun plek behouden.
        local ok, windows = pcall(function() return hl.get_windows() end)
        if ok then
            for _, window in ipairs(windows) do
                local workspace = safe_field(window, "workspace")
                if "workspace:" .. tostring(safe_field(workspace,"id")) == key and not safe_field(window,"floating") then
                    local id = tostring(safe_field(window,"stable_id") or ("address:"..tostring(safe_field(window,"address"))))
                    available[id] = {address=safe_field(window,"address")}
                end
            end
        end
        storage.restore(key, state, available, config)
        workspaces[key] = state
    end

    local descriptors, active_id = describe(ctx)
    local ids = {}
    for _, target in ipairs(ctx.targets or {}) do
        table.insert(ids, target_id(target, #ids + 1))
    end
    core.sync(state, ids, active_id, config, ctx.area, cursor())

    return state, descriptors
end

local function focus_descriptor(descriptor)
    if not descriptor or not descriptor.address then return end
    hl.dispatch(hl.dsp.focus({ window = "address:" .. descriptor.address }))
end


local function json_string(value)
    local escapes = { ['"'] = '\\"', ['\\'] = '\\\\', ['\n'] = '\\n', ['\r'] = '\\r', ['\t'] = '\\t' }
    return '"' .. tostring(value or ""):gsub('[%z\1-\31\\"]', function(c)
        return escapes[c] or string.format("\\u%04x", string.byte(c))
    end) .. '"'
end

local snapshot_cache = {}
local function publish(ctx, state, descriptors, placements)
    storage.save(workspace_key(ctx), state, descriptors)
    local runtime = os.getenv("XDG_RUNTIME_DIR")
    if not runtime then return end
    local key = workspace_key(ctx):match("^workspace:(%d+)$")
    if not key then return end
    local rows = {}
    for _, id in ipairs(state.ids) do
        local d, p = descriptors[id], placements[id]
        if d and p then
            local pos = state.positions[id]
            rows[#rows + 1] = string.format(
                '{"address":%s,"title":%s,"x":%.3f,"y":%.3f,"w":%.3f,"h":%.3f,"col":%d,"row":%d}',
                json_string(d.address), json_string(safe_field(d.window, "title")),
                p.x, p.y, p.w, p.h, pos.col, pos.row)
        end
    end
    local ok, all_windows = pcall(function() return hl.get_windows() end)
    if ok then
        for _, window in ipairs(all_windows) do
            local ws = safe_field(window,"workspace")
            local title = safe_field(window,"title")
            local at, size = safe_field(window,"at"), safe_field(window,"size")
            if tostring(safe_field(ws,"id")) == key and safe_field(window,"floating")
                and safe_field(window,"mapped") ~= false and not safe_field(window,"hidden")
                and title ~= "Kingstra Werkvlak" and title ~= "qs-master"
                and at and size and at.x and at.y and size.x and size.y then
                rows[#rows+1] = string.format(
                    '{"address":%s,"title":%s,"x":%.3f,"y":%.3f,"w":%.3f,"h":%.3f,"col":%d,"row":%d,"floating":true}',
                    json_string(safe_field(window,"address")),json_string(title),at.x,at.y,size.x,size.y,state.camera.col,state.camera.row)
            end
        end
    end
    local a = ctx.area
    local c = state.camera
    local metrics = core.cell_metrics(a, config, state)
    local raw = string.format(
        '{"workspace":%s,"area":{"x":%.3f,"y":%.3f,"w":%.3f,"h":%.3f},'
        .. '"camera":{"col":%d,"row":%d,"x":%.3f,"y":%.3f},"pitch":{"x":%.3f,"y":%.3f},"windows":[%s]}',
        key, a.x, a.y, a.w, a.h, c.col, c.row, c.offset_x or 0, c.offset_y or 0,
        metrics.pitch_x, metrics.pitch_y, table.concat(rows, ","))
    if snapshot_cache[key] == raw then return end
    local path = runtime .. "/kingstra-spatial-" .. key .. ".json"
    local file = io.open(path .. ".tmp", "w")
    if not file then return end
    file:write(raw)
    file:close()
    if os.rename(path .. ".tmp", path) then snapshot_cache[key] = raw end
end

-- Kingstra: meld cameraverschuivingen als Hyprland-IPC-event
-- (custom>>kingstra-pan,<werkruimte>,<dx>,<dy>, in schermbreedtes), zodat
-- de shell een klein wallpaper-effect kan tonen. Puur informatief.
local last_camera = {}
local function announce_pan(ctx, state)
    local key = workspace_key(ctx):match("^workspace:(%d+)$")
    local c = state.camera
    if not key or not c then return end
    local w, h = math.max(ctx.area.w or 1, 1), math.max(ctx.area.h or 1, 1)
    local x = (c.col or 0) + (c.offset_x or 0) / w
    local y = (c.row or 0) + (c.offset_y or 0) / h
    local previous = last_camera[key]
    last_camera[key] = { x = x, y = y }
    if not previous then return end
    local dx, dy = x - previous.x, y - previous.y
    if math.abs(dx) < 0.001 and math.abs(dy) < 0.001 then return end
    pcall(function()
        hl.dispatch(hl.dsp.event(string.format("kingstra-pan,%s,%.4f,%.4f", key, dx, dy)))
    end)
end

local function normalize_address(value)
    return tostring(value or ""):lower():gsub("^0x", "")
end

-- Kingstra: miniaturen voor de werkvlakkaart. Hyprland levert alleen live
-- beeld van vensters die op het scherm staan; daarom bewaren we kort na een
-- wijziging een klein plaatje (grim) van elk venster dat helemaal in beeld
-- is. De kaart toont dat plaatje voor vensters buiten beeld.
local thumbs = { pending = {}, taken = {}, timer = nil }
local THUMB_SCRIPT = (os.getenv("HOME") or "") .. "/.config/hypr/scripts/werkvlak-thumb.sh"

local function thumb_capture()
    if thumbs.timer then pcall(function() thumbs.timer:set_enabled(false) end) end
    local pending = thumbs.pending
    thumbs.pending = {}
    local ok, active = pcall(hl.get_active_window)
    -- Iets zwevends (zoals de kaart zelf) ligt mogelijk over de vensters.
    if ok and active and (safe_field(active, "floating") or safe_field(active, "title") == "Kingstra Werkvlak") then return end
    local now = os.time()
    for address, entry in pairs(pending) do
        local window, area = entry.window, entry.area
        local workspace = safe_field(window, "workspace")
        local at, size = safe_field(window, "at"), safe_field(window, "size")
        if safe_field(window, "mapped") and not safe_field(window, "hidden")
            and safe_field(workspace, "visible") and not safe_field(workspace, "has_fullscreen")
            and at and size and size.x > 40 and size.y > 40
            and at.x >= area.x - 1 and at.y >= area.y - 1
            and at.x + size.x <= area.x + area.w + 1 and at.y + size.y <= area.y + area.h + 1 then
            thumbs.taken[address] = now
            pcall(hl.exec_cmd, string.format("%s %s '%d,%d %dx%d'", THUMB_SCRIPT, address, at.x, at.y, size.x, size.y))
        end
    end
end

local function thumb_schedule(ctx, state, descriptors, placements)
    if state.dragging or not hl.timer or not hl.exec_cmd then return end
    local now = os.time()
    local any = false
    for id, descriptor in pairs(descriptors) do
        local address = normalize_address(descriptor.address)
        local box = placements[id]
        if address ~= "" and address:match("^%x+$") and box
            and core.visible_fraction(box, ctx.area) > 0.98
            and now - (thumbs.taken[address] or 0) >= 15 then
            thumbs.pending[address] = {
                window = descriptor.window,
                area = { x = ctx.area.x, y = ctx.area.y, w = ctx.area.w, h = ctx.area.h },
            }
            any = true
        end
    end
    if not any then return end
    -- Wachten tot animaties klaar zijn; elke nieuwe wijziging schuift dit op.
    if not thumbs.timer then
        local ok, timer = pcall(hl.timer, thumb_capture, { timeout = 900, type = "repeat" })
        if ok then thumbs.timer = timer end
    else
        pcall(function() thumbs.timer:set_enabled(true) end)
    end
end

-- Kingstra: zwevende vensters liggen op het werkblad in plaats van vast op
-- het scherm. Schuift de camera, dan schuiven zij precies even ver mee.
-- Vastgepinde en schermvullende vensters en de shell zelf blijven staan.
-- Noodrem: float_follow = false in werkvlak.json zet het uit.
local float_camera = {}
local FLOAT_FIXED_TITLES = { ["Kingstra Werkvlak"] = true, ["qs-master"] = true }

local function follow_floats(ctx, state)
    local key = workspace_key(ctx)
    local workspace_id = key:match("^workspace:(%-?%d+)$")
    if not workspace_id or not ctx.area then return end
    local metrics = core.cell_metrics(ctx.area, config, state)
    local c = state.camera
    local x = (c.col or 0) * metrics.pitch_x + (c.offset_x or 0)
    local y = (c.row or 0) * metrics.pitch_y + (c.offset_y or 0)
    local previous = float_camera[key]
    -- Eerste keer of andere schermmaat: alleen een nieuw nulpunt.
    if not previous or math.abs(previous.pitch_x - metrics.pitch_x) > 0.5
        or math.abs(previous.pitch_y - metrics.pitch_y) > 0.5 then
        float_camera[key] = { x = x, y = y, pitch_x = metrics.pitch_x, pitch_y = metrics.pitch_y }
        return
    end
    local dx = math.floor(x - previous.x + 0.5)
    local dy = math.floor(y - previous.y + 0.5)
    if dx == 0 and dy == 0 then return end
    -- Alleen de hele pixels verrekenen, zodat er geen afwijking opbouwt.
    previous.x, previous.y = previous.x + dx, previous.y + dy
    if config.float_follow == false or not hl.dsp.window or not hl.dsp.window.move then return end
    local ok, windows = pcall(function() return hl.get_windows() end)
    if not ok or type(windows) ~= "table" then return end
    for _, window in ipairs(windows) do
        local workspace = safe_field(window, "workspace")
        local address = safe_field(window, "address")
        local fullscreen = tonumber(safe_field(window, "fullscreen")) or 0
        if address and tostring(safe_field(workspace, "id")) == workspace_id
            and safe_field(window, "floating") and not safe_field(window, "pinned")
            and fullscreen == 0 and safe_field(window, "mapped") ~= false
            and not FLOAT_FIXED_TITLES[tostring(safe_field(window, "title") or "")] then
            pcall(function()
                hl.dispatch(hl.dsp.window.move({
                    x = -dx, y = -dy, relative = true, window = "address:" .. tostring(address),
                }))
            end)
        end
    end
end

local function recalculate(ctx)
    local state, descriptors = context(ctx)
    local zooms = rawget(_G, "__kingstra_native_zoom_workspaces")
    local id = workspace_key(ctx):match("^workspace:(.+)$")
    if zooms and zooms[id] then
        -- Clicking a visible app on a neighbouring page must not move it.
        state.pending_follow = false
    else
        core.resolve_follow(state, ctx.area, config)
    end
    local placements = core.placements(state, ctx.area, config)
    follow_floats(ctx, state)
    publish(ctx, state, descriptors, placements)
    announce_pan(ctx, state)
    thumb_schedule(ctx, state, descriptors, placements)

    for id, descriptor in pairs(descriptors) do
        local placement = placements[id]
        if placement then descriptor.target:place(placement) end
    end
end

local function layout_msg(ctx, message)
    local state, descriptors = context(ctx)

    local selected_address = message:match("^select%s+(%S+)$")
    if selected_address then
        for id, descriptor in pairs(descriptors) do
            if normalize_address(descriptor.address) == normalize_address(selected_address) then
                -- Ook een aangrenzende pagina met een zichtbare rand moet
                -- volledig in beeld komen. Eerst verplaatsen, dan focus geven.
                state.focused_id = id
                core.follow(state)
                local boxes = core.placements(state,ctx.area,config)
                for other, d in pairs(descriptors) do if boxes[other] then d.target:place(boxes[other]) end end
                focus_descriptor(descriptor)
                state.focused_id = id
                core.follow(state)
                return true
            end
        end
        return "hyprscroll2d: unknown selected window"
    end

    -- Native zoom supplies inverse-transformed coordinates, including pages
    -- outside the ordinary screen. Preserve camera and Dwindle tree.
    local drop_address, drop_x, drop_y = message:match("^dropat%s+(%S+)%s+(%S+)%s+(%S+)$")
    if drop_address then
        local x, y = tonumber(drop_x), tonumber(drop_y)
        if not x or not y or x~=x or y~=y or math.abs(x)>10000000 or math.abs(y)>10000000 then
            return "hyprscroll2d: dropat expects finite world coordinates"
        end
        for id, descriptor in pairs(descriptors) do
            if normalize_address(descriptor.address)==normalize_address(drop_address) then
                local spot=core.spot_at(state,ctx.area,config,x,y,id,true)
                if spot.target then core.tile_place(state,id,spot.target,spot.edge,ctx.area,config)
                else core.place(state,id,spot.col,spot.row,config,spot.slot) end
                state.pending_follow=false
                return true
            end
        end
        return "hyprscroll2d: unknown drop window"
    end

    local moving, target, edge = message:match("^tileplace%s+(%S+)%s+(%S+)%s+(%S+)$")
    if moving then
        local moving_id, target_id
        for id, descriptor in pairs(descriptors) do
            if normalize_address(descriptor.address) == normalize_address(moving) then moving_id = id end
            if normalize_address(descriptor.address) == normalize_address(target) then target_id = id end
        end
        if not moving_id or not target_id then return "hyprscroll2d: unknown drop window" end
        if edge ~= "center" and edge ~= "left" and edge ~= "right" and edge ~= "up" and edge ~= "down" then
            return "hyprscroll2d: invalid drop edge"
        end
        core.tile_place(state, moving_id, target_id, edge, ctx.area, config)
        return true
    end

    -- place <adres> <kolom> <rij> [tegelplek]: vanuit de werkvlakkaart.
    local address, col, row, slot = message:match("^place%s+(%S+)%s+(%-?%d+)%s+(%-?%d+)%s*(%d*)$")
    if address then
        local wanted = normalize_address(address)
        for id, descriptor in pairs(descriptors) do
            if normalize_address(descriptor.address) == wanted then
                core.place(state, id, tonumber(col), tonumber(row), config, tonumber(slot))
                return true
            end
        end
        return "hyprscroll2d: unknown window " .. address
    end
    local command, argument, extra = message:match("^(%S+)%s*(%S*)%s*(%S*)$")

    if command == "snapshot" then
        -- Hyprland roept recalculate niet aan als alle targets zweven.
        if #(ctx.targets or {}) == 0 then recalculate(ctx) end
        return true
    elseif command == "panby" then
        local dx, dy = tonumber(argument), tonumber(extra)
        if not dx or not dy then return "hyprscroll2d: panby expects two numbers" end
        core.pan_by(state, dx, dy, ctx.area, config)
    elseif command == "togglesplit" then
        core.toggle_split(state, ctx.area, config)
    elseif command == "resizestart" then
        state.resize_id = state.focused_id
        state.dragging = true
        state.pending_follow = false
    elseif command == "resizeend" then
        state.resize_id = nil
        state.dragging = false
        state.pending_follow = false
    elseif command == "resizeby" then
        local dx, dy = tonumber(argument), tonumber(extra)
        if not dx or not dy or dx ~= dx or dy ~= dy or math.abs(dx) > 10000 or math.abs(dy) > 10000 then
            return "hyprscroll2d: resizeby expects finite pixel deltas"
        end
        core.resize_by(state, dx, dy, ctx.area, config, state.resize_id)
    elseif command == "focus" then
        local id = core.focus(state, argument)
        focus_descriptor(id and descriptors[id])
    elseif command == "move" then
        core.move(state, argument, config)
    elseif command == "pan" then
        core.pan(state, argument)
    elseif command == "follow" then
        -- Focuswissel van buitenaf (muis, klik): alleen volgen als het
        -- venster grotendeels buiten beeld staat.
        if not state.dragging then state.pending_follow = true end
    elseif command == "center" then
        core.follow(state)
    elseif command == "dragstart" then
        state.dragging = true
        state.pending_follow = false
    elseif command == "dragend" or command == "settle" then
        core.settle(state, ctx.area, config)
    elseif command == "resize" and argument == "width" then
        if extra ~= "grow" and extra ~= "shrink" then
            return "hyprscroll2d: resize width expects grow or shrink"
        end
        core.resize_width(state, config, extra == "grow" and 1 or -1, ctx.area)
    elseif command == "resize" and argument == "height" then
        if extra ~= "grow" and extra ~= "shrink" then
            return "hyprscroll2d: resize height expects grow or shrink"
        end
        core.resize_height(state, config, extra == "grow" and 1 or -1, ctx.area)
    else
        return "hyprscroll2d: expected focus/move/pan <direction>, panby dx dy, resize width/height grow/shrink, dragstart, dragend or center"
    end

    -- Zonder tegels roept Hyprland recalculate niet aan; dan schuiven de
    -- zwevende vensters hier mee.
    if #(ctx.targets or {}) == 0 then follow_floats(ctx, state) end
    return true
end

local function window_layout_name(window)
    local layout = safe_field(window, "layout")
    return safe_field(layout, "name")
end

-- Hyprland geeft bij window.active een reden mee (Desktop::eFocusReason in
-- src/desktop/state/FocusState.hpp). Dat zijn BITVLAGGEN (1 << n), geen
-- volgnummers: 11/12/14 waren nooit juist. Als focus alleen terugkeert,
-- blijft de camera staan; anders springt hij van een lege plek terug naar het
-- oude venster:
-- * FFM (1 << 0): o.a. als een launcher/menu (layer) sluit, geeft Hyprland
--   de focus terug aan het vorige venster (refocusLastWindow). Gewone
--   muisfocus raakt nooit een volledig onzichtbaar venster, dus dit verliest
--   niets.
-- * werkruimte wisselen, scratchpad dicht, zwevend venster dicht.
local CAMERA_KEEPING_FOCUS_REASONS = {
    1,          -- FOCUS_REASON_FFM (o.a. terug na launcher/menu)
    2048,       -- FOCUS_REASON_WORKSPACE_CHANGE
    4096,       -- FOCUS_REASON_TOGGLE_SPECIAL_WORKSPACE
    16384,      -- FOCUS_REASON_UNMAP_WINDOW_FLOATING
}

local function has_flag(value, flag)
    return math.floor(value / flag) % 2 == 1
end

local last_active_address = nil

local function on_window_active(window, reason)
    local address = safe_field(window, "address")
    local same = address ~= nil and address == last_active_address
    last_active_address = address
    local r = tonumber(reason) or 0
    -- Focus die terugkomt bij hetzelfde venster (launcher dicht) verschuift
    -- de camera niet; alleen bewust kiezen (toets, focuswindow) wel.
    local explicit = r > 0 and (has_flag(r, 2) or has_flag(r, 4))
    if same and not explicit then return end
    for _, flag in ipairs(CAMERA_KEEPING_FOCUS_REASONS) do
        if r > 0 and has_flag(r, flag) then return end
    end
    if window_layout_name(window) == "lua:hyprscroll2d" then
        hl.dispatch(hl.dsp.layout("follow"))
    end
end
_G.__hyprscroll2d_on_window_active = on_window_active

if not rawget(_G, "__hyprscroll2d_focus_subscription") then
    local ok, subscription = pcall(function()
        -- Via de globale naam, zodat een herladen config de nieuwe versie
        -- gebruikt als het abonnement blijft staan.
        return hl.on("window.active", function(window, reason)
            return _G.__hyprscroll2d_on_window_active(window, reason)
        end)
    end)
    if ok then _G.__hyprscroll2d_focus_subscription = subscription or true end
end

hl.layout.register("hyprscroll2d", {
    recalculate = recalculate,
    layout_msg = layout_msg,
})

_G.__hyprscroll2d_layout_registered = true
return true
