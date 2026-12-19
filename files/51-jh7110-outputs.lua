-- Installed by jh7110-desktop-ubuntu install-desktop.sh
-- Both sound cards of the VisionFive 2 report themselves as "Built-in Audio". Name them after
-- their connectors, and prefer HDMI as the default output when it is there (it needs a kernel
-- with HDMI audio, see jh7110-hdmi-ubuntu-24.04). A choice made in the volume control still wins.
local function set_props(match_key, match_value, props)
  table.insert(alsa_monitor.rules, {
    matches = { { { match_key, "equals", match_value } } },
    apply_properties = props,
  })
end

set_props("device.name", "alsa_card.platform-hdmi-sound", { ["device.description"] = "HDMI" })
set_props("device.name", "alsa_card.platform-sound", { ["device.description"] = "Headphone jack" })

set_props("node.name", "alsa_output.platform-hdmi-sound.stereo-fallback", {
  ["node.description"] = "HDMI",
  ["node.nick"] = "HDMI",
  ["priority.session"] = 1100,
  ["priority.driver"] = 1100,
})
set_props("node.name", "alsa_output.platform-sound.stereo-fallback", {
  ["node.description"] = "Headphone jack",
  ["node.nick"] = "Headphone jack",
})
