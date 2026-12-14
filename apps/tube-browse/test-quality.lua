-- Run from this directory with LuaJIT or Lua: luajit test-quality.lua
local player_streams, selected, slot, dialog, saved, last_toast
local store = { save = function() saved = (saved or 0) + 1 end }
local hook, ready
app = {
  hook = function(k, f) assert(k == "streams.resolve"); hook = f end,
  on = function(k, f) assert(k == "app.ready"); ready = f end,
  storage = function(k) assert(k == "cheip-sirius-quality"); return store end,
  api = { player = { streams = function() return player_streams end } },
  dialog = function(child, opts) assert(opts.width == 300); dialog = child end,
  run = function(cmd, args)
    if cmd == "player.set_quality" then selected = args.index
    else assert(cmd == "app.close_dialog") end
  end,
  toast = function(text) last_toast = text end,
  slot = function(k, fn) assert(k == "player.controls.end"); slot = fn end,
  window = function()
    return {
      set_default_size = function(_, x, y) assert(x == 390 and y == 760) end,
      set_title = function(_, t) assert(t == "Cheip Tube") end,
    }
  end,
}
ui = {
  button = function(name, callback)
    return { name = name, click = callback, set_tooltip_text = function() end }
  end,
  box = function(props) return props.children end,
}
dofile("phone.lua")
ready()
local original = { label = "480p", height = 480, fps = 30, vcodec = "avc1" }
local a = { label = "1080p", height = 1080, fps = 30, vcodec = "vp9" }
local b = { label = "1080p60", height = 1080, vcodec = "avc1" }
local c = { label = "1080p", height = 1080, fps = 30, vcodec = "avc1" }
local ultra = { label = "2160p60", height = 2160, fps = 60, vcodec = "av01" }
local tall = { label = "1440p", height = 1000, fps = 30, vcodec = "avc1" }
local shapes = { ultra, b, a, original, c, tall }
local function resolve(video, qualities)
  return hook({}, function() return { audio = "same audio", video = video, qualities = qualities } end)
end

local defaults = resolve(original, shapes)
assert(defaults.video == c and defaults.audio == "same audio" and #defaults.qualities == 6)
assert(resolve(original, { original, a, ultra, b }).video == a)
assert(resolve(ultra, { ultra, tall, b }).video == ultra)
assert(hook({}, function() return nil end) == nil)
player_streams = defaults
local function pick(index) slot().click(); dialog[index].click() end
pick(1)
assert(selected == 3 and store.quality == "light" and last_toast == "480p")
assert(resolve(c, shapes).video == original)
pick(2)
assert(store.quality == "balanced" and resolve(ultra, shapes).video == original)
pick(3)
assert(selected == 4 and store.quality == "high" and last_toast == "1080p")
pick(4)
assert(selected == 0 and store.quality == "max" and resolve(c, shapes).video == ultra)
assert(saved == 4)
player_streams = { video = ultra, qualities = { ultra } }
selected = nil
pick(1)
assert(selected == nil and last_toast:find("Current quality kept", 1, true))
player_streams = nil
pick(3)
assert(selected == nil and last_toast:find("Next video", 1, true))
print("PASS: HD profiles, fps, codec tie-break, max, persisted selection and in-player switching.")
