// Director autoload. If another addon already owns this file, merge in
// IncludeScript("csgo_movement") plus the three event functions.

IncludeScript("csgo_movement")

function OnGameEvent_player_say(params)
{
	if ("CSGOMove" in getroottable())
		::CSGOMove.OnSay(params)
}

function OnGameEvent_round_start(params)
{
	if ("CSGOMove" in getroottable())
	{
		::CSGOMove.States = {}
		::CSGOMove.LastTime = 0.0
		::CSGOMove.ApplyEngineCvars()
		::CSGOMove.EnsureTimer()
	}
}

function OnGameEvent_player_spawn(params)
{
	if (!("CSGOMove" in getroottable()))
		return
	if (!("userid" in params))
		return
	local player = GetPlayerFromUserID(params.userid)
	if (player == null)
		return
	local id = player.GetEntityIndex()
	if (id in ::CSGOMove.States)
		::CSGOMove.States[id].wasDead = true
}
