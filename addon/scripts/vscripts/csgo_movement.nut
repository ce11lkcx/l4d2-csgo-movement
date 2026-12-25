// CS:GO movement for L4D2 survivors.
// Rules from CS:GO CCSGameMovement (the same ruleset as GMod workshop
// 3682269827 / march-15 build 3760744116):
//   run 250, walk x0.52, duck x0.34
//   ground accel 5.5, friction 5.2, stopspeed 80
//   air accel 12 with a 30 u/s wish cap (Source AirAccelerate)
//   jump impulse 301.993377, stamina max 80 / range 100
//   jump cost 0.08, land cost 0.05, recover 60/s
//   bunnyhop crop 1.1x horizontal speed, applied before the impulse
// Ladders, noclip, deep water, pins and incaps stay on the engine.
//
// L4D2 is 30 tick. CS:GO applies the 30 wish cap once per command, and at
// 64 tick that is about 1920 u/s of redirect, enough to jump-peek and
// come back. A raw cap of 30 here only turns half that fast, so the arc
// feels stiff. AirStep scales the cap by dt*64. The acceleration term
// stays 12 * wishspeed * dt, so holding one key still cannot surf.

if (!("CSGOMove" in getroottable()))
{
	::CSGOMove <- {
		Enabled = true,
		Bunnyhopping = false,
		RespectLimp = false,
		GroundSim = true,
		EngineNeutral = false,
		JumpImpulse = 301.993377,
		StaminaMax = 80.0,
		StaminaRange = 100.0,
		JumpCost = 0.080,
		LandCost = 0.050,
		RecoverRate = 60.0,
		RunSpeed = 250.0,
		AdrenalineSpeed = 260.0,
		WalkMod = 0.52,
		DuckMod = 0.34,
		BhopFactor = 1.1,
		AirAccel = 12.0,
		AirWishCap = 30.0,
		TickRef = 64.0,
		GroundAccel = 5.5,
		Friction = 5.2,
		StopSpeed = 80.0,
		AccelReference = 250.0,
		LastTime = 0.0,
		CvarsReady = false,
		SavedCvars = {},
		States = {},

		Boot = function()
		{
			this.ApplyEngineCvars()
			this.EnsureTimer()
			printl("[CSGO Movement] active. air accel 12, wish cap 30 scaled to 64-tick, ground 5.5 / friction 5.2. chat: !csgo")
			EntFire("worldspawn", "RunScriptCode", "::CSGOMove.Welcome()", 2.5)
		},

		Welcome = function()
		{
			this.EnsureTimer()
			local ground = "engine ground (friction was locked)"
			if (this.EngineNeutral)
				ground = "script ground, friction detached"
			Say(null, "[CSGO Movement] ON. Air strafe is CS:GO. " + ground + ". Chat: !csgo", false)
		},

		Capture = function(name)
		{
			if (name in this.SavedCvars)
				return
			try
			{
				this.SavedCvars[name] <- Convars.GetFloat(name)
			}
			catch (errGet)
			{
				this.SavedCvars[name] <- null
			}
		},

		ReadCvar = function(name)
		{
			try
			{
				return Convars.GetFloat(name)
			}
			catch (errRead)
			{
				return null
			}
		},

		WriteCvar = function(name, value)
		{
			this.Capture(name)
			try
			{
				Convars.SetValue(name, value)
				local after = this.ReadCvar(name)
				printl("[CSGO Movement] " + name + " -> " + after)
				return after
			}
			catch (errSet)
			{
				printl("[CSGO Movement] cvar " + name + " unavailable")
				return null
			}
		},

		RestoreCvar = function(name)
		{
			if (!(name in this.SavedCvars))
				return
			local saved = this.SavedCvars[name]
			if (saved == null)
				return
			try
			{
				Convars.SetValue(name, "" + saved)
				printl("[CSGO Movement] restore " + name + " -> " + saved)
			}
			catch (errRes)
			{
			}
		},

		NearZero = function(value)
		{
			if (value == null)
				return false
			if (value < 0.0)
				value = -value
			return value < 0.05
		},

		ApplyEngineCvars = function()
		{
			this.WriteCvar("sv_gravity", "800")
			this.WriteCvar("sv_maxvelocity", "3500")

			if (!this.GroundSim)
			{
				this.RestoreCvar("sv_friction")
				this.RestoreCvar("sv_accelerate")
				this.RestoreCvar("sv_stopspeed")
				this.RestoreCvar("sv_airaccelerate")
				this.EngineNeutral = false
				this.CvarsReady = true
				return
			}

			local friction = this.WriteCvar("sv_friction", "0")
			local accel = this.WriteCvar("sv_accelerate", "0")
			local stops = this.WriteCvar("sv_stopspeed", "0")
			local air = this.WriteCvar("sv_airaccelerate", "0")
			if (this.NearZero(friction) && this.NearZero(accel))
			{
				this.EngineNeutral = true
				printl("[CSGO Movement] engine friction/accel detached, script owns ground")
			}
			else
			{
				this.EngineNeutral = false
				this.RestoreCvar("sv_friction")
				this.RestoreCvar("sv_accelerate")
				this.RestoreCvar("sv_stopspeed")
				this.RestoreCvar("sv_airaccelerate")
				printl("[CSGO Movement] engine would not release friction; air strafe only, ground gets turn bleed")
			}
			this.CvarsReady = true
		},

		EnsureTimer = function()
		{
			if (Entities.FindByName(null, "csgo_move_timer") == null)
			{
				SpawnEntityFromTable("logic_timer", {
					targetname = "csgo_move_timer",
					RefireTime = 0.01,
					StartDisabled = 0,
					OnTimer = "!self,RunScriptCode,::CSGOMove.Think()"
				})
				EntFire("csgo_move_timer", "Enable", "", 0.0)
				EntFire("csgo_move_timer", "FireTimer", "", 0.05)
			}

			local ws = Entities.FindByClassname(null, "worldspawn")
			if (ws == null)
				return
			ws.ValidateScriptScope()
			local sc = ws.GetScriptScope()
			if (!("CSGO_WorldThink" in sc))
			{
				sc.CSGO_WorldThink <- function()
				{
					if ("CSGOMove" in getroottable())
						::CSGOMove.Think()
				}
				AddThinkToEnt(ws, "CSGO_WorldThink")
			}
		},

		Think = function()
		{
			if (!this.Enabled)
				return

			local now = Time()
			local dt = now - this.LastTime
			if (this.LastTime <= 0.0)
				dt = 0.033
			if (dt < 0.0)
				dt = 0.0
			if (dt > 0.1)
				dt = 0.1
			this.LastTime = now

			local n = MaxClients()
			for (local i = 1; i <= n; i = i + 1)
			{
				local player = PlayerInstanceFromIndex(i)
				if (player == null)
					continue
				try
				{
					this.UpdatePlayer(player, dt)
				}
				catch (errTick)
				{
				}
			}
		},

		StateFor = function(player)
		{
			local id = player.GetEntityIndex()
			if (!(id in this.States))
			{
				this.States[id] <- {
					stamina = 0.0,
					onGround = true,
					prevZ = 0.0,
					lastJumpFix = -999.0,
					wasDead = true,
					auth = false,
					lastX = 0.0,
					lastY = 0.0
				}
			}
			return this.States[id]
		},

		IsOnGround = function(player)
		{
			try
			{
				local h = NetProps.GetPropInt(player, "m_hGroundEntity")
				if (h == -1 || h == 4294967295)
					return false
				return true
			}
			catch (errGround)
			{
				local f = NetProps.GetPropInt(player, "m_fFlags")
				return (f & 1) != 0
			}
		},

		ShouldLeaveEngine = function(player)
		{
			if (!player.IsSurvivor())
				return true
			if (player.IsDead() || player.IsIncapacitated() || player.IsHangingFromLedge())
				return true
			try
			{
				if (player.IsDominatedBySpecialInfected())
					return true
			}
			catch (errPin)
			{
			}
			try
			{
				local mt = NetProps.GetPropInt(player, "movetype")
				if (mt != 2)
					return true
			}
			catch (errMove)
			{
			}
			try
			{
				if (NetProps.GetPropInt(player, "m_nWaterLevel") >= 2)
					return true
			}
			catch (errWater)
			{
			}
			return false
		},

		SpeedScale = function(stamina)
		{
			if (stamina <= 0.0)
				return 1.0
			local s = 1.0 - (stamina / this.StaminaRange)
			if (s < 0.0)
				s = 0.0
			if (s > 1.0)
				s = 1.0
			return s * s
		},

		JumpScale = function(stamina)
		{
			if (stamina <= 0.0)
				return 1.0
			local s = 1.0 - (stamina / this.StaminaRange)
			if (s < 0.0)
				s = 0.0
			if (s > 1.0)
				s = 1.0
			return s
		},

		DesiredSpeed = function(player, buttons, flags)
		{
			local base = this.RunSpeed
			try
			{
				if (NetProps.GetPropInt(player, "m_bAdrenalineActive") != 0)
					base = this.AdrenalineSpeed
			}
			catch (errAdren)
			{
			}

			local duck = ((buttons & 4) != 0) || ((flags & 2) != 0)
			if (duck)
				base = base * this.DuckMod

			if (this.RespectLimp)
			{
				try
				{
					if (player.GetHealth() < 40 && base > 150.0)
						base = 150.0
				}
				catch (errHp)
				{
				}
			}
			return base
		},

		SetSpeed = function(player, speed)
		{
			if (speed < 1.0)
				speed = 1.0
			NetProps.SetPropFloat(player, "m_flMaxspeed", speed)
		},

		WriteVelocity = function(player, vel)
		{
			try
			{
				player.SetVelocity(vel)
			}
			catch (errVel)
			{
				NetProps.SetPropVector(player, "m_vecVelocity", vel)
			}
		},

		YawBasis = function(player)
		{
			local yaw = null
			try
			{
				yaw = player.EyeAngles().y
			}
			catch (errEye)
			{
			}
			if (yaw == null)
			{
				try
				{
					yaw = NetProps.GetPropVector(player, "m_angEyeAngles").y
				}
				catch (errAng)
				{
					return null
				}
			}
			local rad = yaw * 0.01745329251
			local sy = sin(rad)
			local cy = cos(rad)
			return {
				fx = cy,
				fy = sy,
				rx = sy,
				ry = -cy
			}
		},

		Wish = function(buttons, basis, maxspeed)
		{
			local fm = 0.0
			local sm = 0.0
			if ((buttons & 8) != 0)
				fm = fm + 450.0
			if ((buttons & 16) != 0)
				fm = fm - 450.0
			if ((buttons & 1024) != 0)
				sm = sm + 450.0
			if ((buttons & 512) != 0)
				sm = sm - 450.0

			local wx = basis.fx * fm + basis.rx * sm
			local wy = basis.fy * fm + basis.ry * sm
			local spd = sqrt((wx * wx) + (wy * wy))
			if (spd < 0.001)
				return null
			if (maxspeed < 1.0)
				maxspeed = 1.0
			if (spd > maxspeed)
			{
				local ratio = maxspeed / spd
				wx = wx * ratio
				wy = wy * ratio
				spd = maxspeed
			}
			return {
				sx = wx / spd,
				sy = wy / spd,
				speed = spd
			}
		},

		MoveCap = function(base, stamina, walk, duck, incoming)
		{
			local maxspeed = base * this.SpeedScale(stamina)
			if (walk && !duck)
			{
				if (incoming < ((base * this.WalkMod) + 25.0))
					maxspeed = maxspeed * this.WalkMod
			}
			if (maxspeed < 1.0)
				maxspeed = 1.0
			return maxspeed
		},

		AirStep = function(hx, hy, wish, dt)
		{
			local budget = dt * this.TickRef
			if (budget < 0.0)
				budget = 0.0
			if (budget > 4.0)
				budget = 4.0
			local cap = wish.speed
			local wishCap = this.AirWishCap * budget
			if (cap > wishCap)
				cap = wishCap
			local dot = (hx * wish.sx) + (hy * wish.sy)
			local add = cap - dot
			if (add <= 0.0)
				return {x = hx, y = hy}
			local acc = this.AirAccel * wish.speed * dt
			if (acc > add)
				acc = add
			return {
				x = hx + (acc * wish.sx),
				y = hy + (acc * wish.sy)
			}
		},

		GroundStep = function(hx, hy, wish, dt, duck, walk)
		{
			local spd = sqrt((hx * hx) + (hy * hy))
			if (spd >= 0.1)
			{
				local control = spd
				if (control < this.StopSpeed)
					control = this.StopSpeed
				local drop = control * this.Friction * dt
				local news = spd - drop
				if (news < 0.0)
					news = 0.0
				local scale = news / spd
				hx = hx * scale
				hy = hy * scale
			}

			if (wish == null)
				return {x = hx, y = hy}

			local dot = (hx * wish.sx) + (hy * wish.sy)
			local add = wish.speed - dot
			if (add <= 0.0)
				return {x = hx, y = hy}

			local accelScale = this.AccelReference
			if (wish.speed > accelScale)
				accelScale = wish.speed
			if (duck)
				accelScale = accelScale * this.DuckMod
			else if (walk)
				accelScale = accelScale * this.WalkMod

			local acc = this.GroundAccel * dt * accelScale
			if (acc > add)
				acc = add
			return {
				x = hx + (acc * wish.sx),
				y = hy + (acc * wish.sy)
			}
		},

		// Engine still owns ground. Bleed only the leftover sideways
		// component so a turn lets go of the old direction instead of
		// dragging. Straight lines are untouched, top speed is not raised.
		Unstick = function(hx, hy, wish, dt)
		{
			local dot = (hx * wish.sx) + (hy * wish.sy)
			local px = hx - (dot * wish.sx)
			local py = hy - (dot * wish.sy)
			local bleed = this.Friction * dt
			if (bleed > 0.35)
				bleed = 0.35
			if (bleed < 0.0)
				bleed = 0.0
			return {
				x = hx - (px * bleed),
				y = hy - (py * bleed)
			}
		},

		CropBunny = function(hx, hy, cap)
		{
			if (this.Bunnyhopping)
				return {x = hx, y = hy}
			local spd = sqrt((hx * hx) + (hy * hy))
			if (cap <= 0.0 || spd <= cap)
				return {x = hx, y = hy}
			local frac = cap / spd
			return {x = hx * frac, y = hy * frac}
		},

		UpdatePlayer = function(player, dt)
		{
			local state = this.StateFor(player)

			if (player.IsDead())
			{
				state.wasDead = true
				state.auth = false
				return
			}

			state.stamina = state.stamina - (dt * this.RecoverRate)
			if (state.stamina < 0.0)
				state.stamina = 0.0

			if (this.ShouldLeaveEngine(player))
			{
				state.auth = false
				state.onGround = this.IsOnGround(player)
				try
				{
					state.prevZ = player.GetVelocity().z
				}
				catch (errZ)
				{
				}
				return
			}

			local justSpawned = state.wasDead
			state.wasDead = false

			local buttons = 0
			local flags = 0
			try
			{
				buttons = player.GetButtonMask()
			}
			catch (errBtn)
			{
			}
			try
			{
				buttons = buttons | NetProps.GetPropInt(player, "m_nButtons")
			}
			catch (errHeld)
			{
			}
			try
			{
				flags = NetProps.GetPropInt(player, "m_fFlags")
			}
			catch (errFlags)
			{
			}

			local duck = ((buttons & 4) != 0) || ((flags & 2) != 0)
			local walk = ((buttons & 131072) != 0) && !duck
			local preMax = this.DesiredSpeed(player, buttons, flags)

			local vel = player.GetVelocity()
			local onGround = this.IsOnGround(player)

			if (justSpawned)
			{
				state.onGround = onGround
				state.prevZ = vel.z
				state.stamina = 0.0
				state.auth = false
				state.lastX = vel.x
				state.lastY = vel.y
				return
			}

			if (!state.onGround && onGround)
			{
				local fall = -state.prevZ
				if (fall > 0.0)
				{
					state.stamina = state.stamina + (this.LandCost * fall)
					if (state.stamina > this.StaminaMax)
						state.stamina = this.StaminaMax
				}
			}

			local hx = vel.x
			local hy = vel.y
			if (this.EngineNeutral && state.auth)
			{
				local dx = vel.x - state.lastX
				local dy = vel.y - state.lastY
				if (((dx * dx) + (dy * dy)) < (110.0 * 110.0))
					{
						hx = state.lastX
						hy = state.lastY
					}
			}

			local jumped = state.onGround && !onGround && ((buttons & 2) != 0) && (vel.z > 120.0)
			if (jumped)
			{
				local now = Time()
				if ((now - state.lastJumpFix) >= 0.05)
				{
					state.lastJumpFix = now
					local capBase = this.RunSpeed
					try
					{
						if (NetProps.GetPropInt(player, "m_bAdrenalineActive") != 0)
							capBase = this.AdrenalineSpeed
					}
					catch (errCap)
					{
					}
					if (duck)
						capBase = capBase * this.DuckMod
					local cropped = this.CropBunny(hx, hy, this.BhopFactor * capBase)
					hx = cropped.x
					hy = cropped.y

					local impulse = this.JumpImpulse * this.JumpScale(state.stamina)
					vel.z = impulse
					state.stamina = state.stamina + (this.JumpCost * impulse)
					if (state.stamina > this.StaminaMax)
						state.stamina = this.StaminaMax
					if (state.stamina < 0.0)
						state.stamina = 0.0
				}
			}

			local incoming = sqrt((hx * hx) + (hy * hy))
			local basis = this.YawBasis(player)

			if (!onGround)
			{
				local airMax = this.MoveCap(preMax, state.stamina, walk, duck, incoming)
				if (basis != null)
				{
					local wish = this.Wish(buttons, basis, airMax)
					if (wish != null && dt > 0.0)
					{
						local stepped = this.AirStep(hx, hy, wish, dt)
						hx = stepped.x
						hy = stepped.y
					}
				}
				this.SetSpeed(player, 320.0)
			}
			else if (this.EngineNeutral)
			{
				local groundMax = this.MoveCap(preMax, state.stamina, walk, duck, incoming)
				local wish = null
				if (basis != null)
					wish = this.Wish(buttons, basis, groundMax)
				if (dt > 0.0)
				{
					local stepped = this.GroundStep(hx, hy, wish, dt, duck, walk)
					hx = stepped.x
					hy = stepped.y
				}
				this.SetSpeed(player, 320.0)
			}
			else
			{
				local engineMax = preMax
				if (walk && (incoming < ((preMax * this.WalkMod) + 25.0)))
					engineMax = preMax * this.WalkMod
				this.SetSpeed(player, engineMax)
				if (basis != null && dt > 0.0)
				{
					local wish = this.Wish(buttons, basis, engineMax)
					if (wish != null)
					{
						local eased = this.Unstick(hx, hy, wish, dt)
						hx = eased.x
						hy = eased.y
					}
				}
			}

			vel.x = hx
			vel.y = hy
			this.WriteVelocity(player, vel)
			state.lastX = hx
			state.lastY = hy
			state.auth = true
			state.onGround = onGround
			state.prevZ = vel.z
		},

		Trim = function(s)
		{
			local a = 0
			local b = s.len()
			while (a < b)
			{
				local c = s[a]
				if (c != 32 && c != 9 && c != 10 && c != 13)
					break
				a = a + 1
			}
			while (b > a)
			{
				local c2 = s[b - 1]
				if (c2 != 32 && c2 != 9 && c2 != 10 && c2 != 13)
					break
				b = b - 1
			}
			return s.slice(a, b)
		},

		SayTo = function(player, text)
		{
			try
			{
				Say(player, text, true)
			}
			catch (errSay)
			{
				Say(null, text, false)
			}
		},

		SayStatus = function(player)
		{
			local on = "OFF"
			if (this.Enabled)
				on = "ON"
			local bhop = "ON (1.1x)"
			if (this.Bunnyhopping)
				bhop = "OFF"
			local ground = "assist"
			if (!this.GroundSim)
				ground = "off"
			else if (this.EngineNeutral)
				ground = "full"
			local limp = "OFF"
			if (this.RespectLimp)
				limp = "ON"
			this.SayTo(player, "[CSGO Movement] " + on + " | air strafe CS:GO | ground " + ground + " | bhop cap " + bhop + " | limp " + limp)
		},

		OnSay = function(params)
		{
			if (!("userid" in params) || !("text" in params))
				return
			local player = GetPlayerFromUserID(params.userid)
			if (player == null)
				return

			local t = this.Trim("" + params.text)
			try
			{
				t = t.tolower()
			}
			catch (errCase)
			{
			}

			if (t == "!csgo" || t == "!csmove" || t == "/csgo" || t == "!csgo help")
			{
				this.SayStatus(player)
				return
			}
			if (t == "!csgo on" || t == "!csgo 1")
			{
				this.Enabled = true
				this.EnsureTimer()
				this.ApplyEngineCvars()
				this.SayTo(player, "[CSGO Movement] ON")
				return
			}
			if (t == "!csgo off" || t == "!csgo 0")
			{
				this.Enabled = false
				local keepGround = this.GroundSim
				this.GroundSim = false
				this.ApplyEngineCvars()
				this.GroundSim = keepGround
				this.SayTo(player, "[CSGO Movement] OFF. Native movement is restored.")
				return
			}
			if (t == "!csgo bhop")
			{
				this.Bunnyhopping = !this.Bunnyhopping
				if (this.Bunnyhopping)
					this.SayTo(player, "[CSGO Movement] bhop cap OFF. Speed above 1.1x is kept on jump.")
				else
					this.SayTo(player, "[CSGO Movement] bhop cap ON. Only horizontal speed above 1.1x is cropped.")
				return
			}
			if (t == "!csgo ground")
			{
				this.GroundSim = !this.GroundSim
				this.ApplyEngineCvars()
				if (this.GroundSim && this.EngineNeutral)
					this.SayTo(player, "[CSGO Movement] ground sim ON. Friction 5.2, accel 5.5, no engine stick.")
				else if (this.GroundSim)
					this.SayTo(player, "[CSGO Movement] engine locked friction. Ground uses turn bleed only; air strafe still CS:GO.")
				else
					this.SayTo(player, "[CSGO Movement] ground sim OFF. Air strafe stays on.")
				return
			}
			if (t == "!csgo limp")
			{
				this.RespectLimp = !this.RespectLimp
				if (this.RespectLimp)
					this.SayTo(player, "[CSGO Movement] under 40 HP is limited to 150.")
				else
					this.SayTo(player, "[CSGO Movement] limp speed ignored.")
				return
			}
		}
	}

	::CSGOMove.Boot()
}
