-- Cheip Tube profile for yt-rs 1.1.0; no account or network hooks.
-- The official streams.resolve hook returns stream choices including height,
-- fps and codec. Prefer 480p/30 fps; keep the full manual quality menu.
local function choose(streams)
  local best
  for _, s in ipairs(streams or {}) do
    if s.height and s.height <= 480 and (not s.fps or s.fps <= 30) then
      local avc = (s.vcodec or ""):match("^avc") ~= nil
      local prior_avc = best and (best.vcodec or ""):match("^avc") ~= nil
      if not best or (avc and not prior_avc)
          or (avc == prior_avc and s.height > best.height) then
        best = s
      end
    end
  end
  return best
end

app.hook("streams.resolve", function(args, next)
  local set = next(args)
  if type(set) ~= "table" then return set end
  local stream = choose(set.qualities)
  if stream then set.video = stream end
  return set
end)

app.on("app.ready", function()
  local window = app.window()
  if window then
    window:set_default_size(390, 760)
    window:set_title("Cheip Tube")
  end
end)
