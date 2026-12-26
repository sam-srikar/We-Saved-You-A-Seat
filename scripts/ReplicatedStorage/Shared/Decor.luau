-- The six kitchen spots and their three options. The pieces themselves are in
-- ReplicatedStorage.DecorPieces, one folder per spot, one model per style.
local Decor = {}

Decor.Styles = { "warm", "plain", "bare" }

-- "Anchor" is the point the player looks at to pick the spot.
Decor.Spots = {
	{
		Name = "Ceiling",
		Label = "Ceiling light",
		Anchor = Vector3.new(-12.25, 7, 34),
		Options = { warm = "Paper lantern", plain = "Simple shade", bare = "Single bulb" },
	},
	{
		Name = "Window",
		Label = "Window",
		Anchor = Vector3.new(-21.1, 5, 34),
		Options = { warm = "Heavy curtains", plain = "Thin blind", bare = "Nothing" },
	},
	{
		Name = "Table",
		Label = "Table",
		Anchor = Vector3.new(-12.25, 3.05, 34),
		Options = { warm = "Cloth and small vase", plain = "Cloth", bare = "Bare table" },
	},
	{
		Name = "Wall",
		Label = "Wall",
		Anchor = Vector3.new(-9.6, 5.4, 24.4),
		Options = { warm = "Round clock", plain = "Empty frame", bare = "Blank wall" },
	},
	{
		Name = "Shelf",
		Label = "Shelf",
		Anchor = Vector3.new(-12.2, 5.8, 43.3),
		Options = { warm = "Stacked bowls", plain = "Three cups", bare = "One cup" },
	},
	{
		Name = "Floor",
		Label = "Floor",
		Anchor = Vector3.new(-12.25, 0.1, 39.4),
		Options = { warm = "Large rug", plain = "Small mat", bare = "Bare floor" },
	},
}

-- Ren's room, on day 2. The pieces are in ReplicatedStorage.RenPieces. None of this counts
-- toward the kitchen's style. "Look" is where the view turns, if that isn't the anchor.
Decor.RenRoom = {
	Styles = { "first", "second", "third" },
	Spots = {
		{
			Name = "Case",
			Label = "Display case",
			Anchor = Vector3.new(12.6, 3.8, 25.6),
			Options = { first = "Tall", second = "Wide", third = "Wall-mounted" },
		},
		{
			Name = "Cards",
			Label = "Trading cards",
			Anchor = Vector3.new(7.3, 2, 21.6),
			Options = { first = "Neat grid", second = "In a row", third = "One stack" },
		},
		{
			Name = "Light",
			Label = "Case light",
			Anchor = Vector3.new(13, 7.3, 25.6),
			Look = Vector3.new(12.6, 4.2, 25.6),
			Options = { first = "Soft, from above", second = "Soft, from below", third = "None" },
		},
	},
}

function Decor.spot(name: any)
	for _, spot in Decor.Spots do
		if spot.Name == name then
			return spot
		end
	end
	return nil
end

-- The style picked most. `order` lists spots from first to last placed: on a tie, the
-- tied style that was picked most recently wins.
function Decor.mostChosen(chosen: { [string]: string }, order: { string }): string?
	local counts, best = {}, 0
	for _, style in chosen do
		counts[style] = (counts[style] or 0) + 1
		best = math.max(best, counts[style])
	end
	for i = #order, 1, -1 do
		local style = chosen[order[i]]
		if counts[style] == best then
			return style
		end
	end
	return nil
end

return Decor
