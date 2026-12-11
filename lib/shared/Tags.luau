-- CollectionService tags the kit gives behaviour to. A part's attributes tune it (see each tag).
-- Tag parts in Studio or from a build script; the server and client kits pick them up, streamed in or not.
return table.freeze({
	Kill = "Kill", -- kills a character that touches it (server and client)
	Vanish = "Vanish", -- fades out after a touch and comes back. Delay (s, 0.4), Off (s, 2.5)
	Mover = "Mover", -- slides to Offset (Vector3, world) and back. Period (s, 4), Phase (0-1)
	Spinner = "Spinner", -- turns about its own up axis. Speed (deg/s, 90; negative turns the other way)
	Bounce = "Bounce", -- launches the local character up. Power (studs/s, 80)
	Conveyor = "Conveyor", -- carries what stands on it along its LookVector. Speed (studs/s, 8)
	Float = "Float", -- a part or model that bobs (decoration). Amplitude (studs, 1.5), Period (s, 6), Spin (deg/s, 0)
	Coin = "Coin", -- a pickup the game handles. Value (number, 1)
	Checkpoint = "Checkpoint", -- a stage pad the game handles. Stage (number)
	Finish = "Finish", -- the end of a course the game handles
})
