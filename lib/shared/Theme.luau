-- The look every kit UI shares. A game can change these values at startup, before building its UI.
return {
	font = Font.fromEnum(Enum.Font.FredokaOne),
	fontBody = Font.fromEnum(Enum.Font.GothamBold),

	ink = Color3.fromRGB(28, 24, 40), -- text on bright buttons
	text = Color3.fromRGB(255, 255, 255),
	muted = Color3.fromRGB(176, 182, 210),
	panel = Color3.fromRGB(34, 38, 58),
	panelDark = Color3.fromRGB(20, 22, 34),
	outline = Color3.fromRGB(0, 0, 0),

	accent = Color3.fromRGB(255, 198, 52),
	good = Color3.fromRGB(86, 224, 124),
	bad = Color3.fromRGB(255, 84, 96),
	info = Color3.fromRGB(96, 176, 255),
	gold = Color3.fromRGB(255, 205, 64),

	radius = UDim.new(0, 12),
}
