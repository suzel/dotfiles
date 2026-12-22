-- Rex config. Apply the settings below with: rex do apply_settings

-- Splits
rex.bind("ctrl+shift+z", "pane.zoom")
rex.bind("ctrl+shift+=", "pane.balance")

-- App settings, as in Settings
local settings = {
	-- Theme, closest built-ins to Cursor Light and Cursor Dark Midnight
	{ "setting.themes.light.palette", { value = "ivory-gallery" } },
	{ "setting.themes.dark.palette", { value = "ink-meridian" } },
	{ "setting.interface.appearance.scheme", { value = "auto" } },

	-- Font
	{ "setting.terminal.typography.font", { value = "Ioskeley Mono" } },
	{ "setting.terminal.typography.style", { value = "Medium" } },
	{ "setting.terminal.typography.size", { value = 14 } },

	-- Cursor
	{ "setting.terminal.cursor.blink", { value = "normal" } },
	{ "setting.terminal.cursor.shaders", { value = true } },
	{ "setting.terminal.cursor.shader", { value = "warp" } },

	-- Animation
	{ "setting.interface.animation.style", { value = "natural" } },
	{ "setting.interface.active_panes.active_border_animation", { value = "move" } },
	{ "setting.terminal.scrolling.smooth", { value = true } },
	{ "setting.terminal.selection.play_animation_on_copy", { value = true } },

	-- Keyboard, padding, selection
	{ "setting.terminal.keyboard.option", { value = "left_sends_alt" } },
	{ "setting.interface.pane_padding.horizontal", { value = 16 } },
	{ "setting.interface.pane_padding.vertical", { value = 16 } },
	{ "setting.terminal.selection.copy_on_select", { value = true } },

	-- App icon, updates
	{ "setting.interface.app_icon.selection", { value = "shell" } },
	{ "update.set_automation", { level = "install" } },
}

-- Settings without an action, written to the app's defaults (apply on relaunch)
local defaults = {
	-- Remote Control, so rex commands can run the app's actions
	{ "rex.client.remoteControl", "-bool", "true" },

	-- Italic face
	{ "Workspace.terminalItalicFaceStyle", "-string", "Medium Italic" },

	-- Translucent, blurred windows (advanced appearance)
	{ "Workspace.experiments.isAdvancedAppearanceEnabled", "-bool", "true" },
	{ "Workspace.usesAdvancedCustomization", "-bool", "true" },
	{ "Workspace.windowTransparencyPercent", "-float", "12" },
	{ "Workspace.windowBlurPercent", "-float", "100" },
}

rex.action({
	name = "apply_settings",
	title = "Apply Settings",
	run = function()
		for _, d in ipairs(defaults) do
			rex.exec({ "defaults", "write", "com.superlogical.rex", d[1], d[2], d[3] })
		end
		for _, s in ipairs(settings) do
			rex.client.queue("client." .. s[1], s[2])
		end
	end,
})
