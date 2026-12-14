-- Cheip Tube phone profile for yt-rs 1.1.0. No account or network hooks.
local presets = {
  { id = "light", label = "480p · Light", height = 480, fps = 30 },
  { id = "balanced", label = "720p · HD", height = 720, fps = 30 },
  { id = "high", label = "1080p · Full HD", height = 1080, fps = 30 },
  { id = "max", label = "Maximum available", height = math.huge, fps = math.huge },
}
local store = app.storage("cheip-sirius-quality")

local function preset()
  for _, mode in ipairs(presets) do
    if mode.id == store.quality then return mode end
  end
  return presets[3]
end

local function label_height(s)
  return tonumber(type(s.label) == "string" and s.label:match("^(%d+)p"))
      or tonumber(s.height)
end

local function frame_rate(s)
  return tonumber(s.fps)
      or tonumber(type(s.label) == "string" and s.label:match("^%d+p(%d+)$"))
end

local function is_avc(s)
  return type(s.vcodec) == "string" and s.vcodec:lower():match("^avc") ~= nil
end

local function choose(choices, mode)
  if type(choices) ~= "table" then return end
  local best, best_index, best_height, best_fps
  for i, s in ipairs(choices) do
    local height = label_height(s)
    local fps = frame_rate(s)
    if height and height > 0 and height <= mode.height and (not fps or fps <= mode.fps) then
      local rate = fps or 0
      local prefer_avc = mode.id ~= "max"
      local tie = best and height == best_height
      local higher_refresh = tie and rate > best_fps
      local better_tie = prefer_avc and tie and is_avc(s) ~= is_avc(best) and is_avc(s)
          or (not prefer_avc or (tie and is_avc(s) == is_avc(best))) and higher_refresh
      if not best or height > best_height or better_tie then
        best, best_index, best_height, best_fps = s, i - 1, height, rate
      end
    end
  end
  return best, best_index
end

app.hook("streams.resolve", function(args, next)
  local set = next(args)
  if type(set) ~= "table" then return set end
  local video = choose(set.qualities, preset())
  if video then set.video = video end
  -- Keep the resolver's original stream when no choice fits. The normal
  -- Quality menu, audio stream and other metadata remain untouched.
  return set
end)

local function select_mode(mode)
  store.quality = mode.id
  local saved = pcall(function() store:save() end)
  app.run("app.close_dialog")
  local streams = app.api.player.streams()
  local video, index = choose(streams and streams.qualities, mode)
  if video then
    -- yt-rs uses a zero-based index and preserves position, pause and captions.
    local switched = pcall(app.run, "player.set_quality", { index = index })
    if not switched then
      app.toast("Could not change this video. Try the player's Quality menu.")
      return
    end
    app.toast((video.label or (label_height(video) .. "p")) .. (saved and "" or " · Preference not saved"))
  elseif streams then
    app.toast("This video has no matching format. Current quality kept.")
  else
    app.toast(saved and ("Next video: " .. mode.label) or "Preference not saved")
  end
end

local function open_quality()
  local buttons = {}
  for _, mode in ipairs(presets) do
    local choice = mode
    local selected = preset().id == choice.id
    buttons[#buttons + 1] = ui.button(
      (selected and "✓ " or "") .. choice.label,
      function() select_mode(choice) end,
      { class = selected and "suggested-action" or nil }
    )
  end
  app.dialog(ui.box({ orientation = "vertical", spacing = 8, children = buttons }), {
    title = "Video quality",
    width = 300,
  })
end

app.slot("player.controls.end", function()
  local button = ui.button("HD", open_quality, { class = "control" })
  button:set_tooltip_text("Video quality: 480p, 720p, 1080p or maximum")
  return button
end)

app.on("app.ready", function()
  local window = app.window()
  if window then
    window:set_default_size(390, 760)
    window:set_title("Cheip Tube")
  end
end)
