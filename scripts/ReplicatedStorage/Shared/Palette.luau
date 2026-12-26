-- The only colors allowed in the game. See the art rules in CLAUDE.md.
local Palette = {
	Ink = Color3.fromHex("#121214"),
	Charcoal = Color3.fromHex("#1E1F23"),
	Slate = Color3.fromHex("#2E3036"),
	Ash = Color3.fromHex("#5A5D66"),
	Fog = Color3.fromHex("#A9ABB3"),
	Bone = Color3.fromHex("#E6E4E0"),
	DuskBlue = Color3.fromHex("#4C5768"),
	FadedSage = Color3.fromHex("#5C6660"),
	DustyMauve = Color3.fromHex("#6B5B6E"),
	DriedRose = Color3.fromHex("#3D0F15"), -- reserved: only things the house has touched
}

return table.freeze(Palette)
