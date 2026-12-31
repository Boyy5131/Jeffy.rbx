-- CommandHub: LocalScript for StarterPlayer > StarterPlayerScripts. J toggles.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local OWNERS = { "Razvi531" }
local HUB_ADMIN = false
if not RunService:IsStudio() and not table.find(OWNERS, player.Name) then
	local remote = game:GetService("ReplicatedStorage"):WaitForChild("CommandHubAdmin", 10)
	HUB_ADMIN = remote ~= nil and remote:InvokeServer("check", "") == true
	if not HUB_ADMIN then return end
end
local playerGui = player:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild("CommandHub")
if old then old:Destroy() end

local showTab, applyTheme
local dockHolder, dock
local isOpen = false
local cornerBase = setmetatable({}, { __mode = "k" })
local whiteText = setmetatable({}, { __mode = "k" })
local perf = { on = false, listeners = {} }
local extra = {}
local conns = {}
local function connect(signal, fn)
	local c = signal:Connect(fn)
	table.insert(conns, c)
	return c
end

---------------------------------------------------------------- Theme
local THEMES = {
	["Obsidian"] = { tint = Color3.fromRGB(12, 12, 12), accent = Color3.fromRGB(215, 215, 215) },
	["Pearl"] = { tint = Color3.fromRGB(190, 190, 190), accent = Color3.fromRGB(255, 255, 255) },
	["Graphite"] = { tint = Color3.fromRGB(80, 80, 80), accent = Color3.fromRGB(235, 235, 235) },
	["Liquid Glass"] = { tint = Color3.fromRGB(125, 125, 125), accent = Color3.fromRGB(245, 245, 245) },
	["Frosted Glass"] = { tint = Color3.fromRGB(165, 165, 165), accent = Color3.fromRGB(255, 255, 255) },
	["Smoked Glass"] = { tint = Color3.fromRGB(45, 45, 45), accent = Color3.fromRGB(225, 225, 225) },
}
local THEME_ORDER = { "Liquid Glass", "Frosted Glass", "Smoked Glass", "Obsidian", "Pearl", "Graphite" }
local settings = { theme = "Liquid Glass", accent = nil, scale = 1, transparency = 0.88, blur = 30, glass = 0.45, anims = true, sounds = true,
	text = 1, panel = 0.75, side = 0, dockTop = false, profile = "Right", chips = "Bottom right",
	quick = "Right", windows = "Auto", offset = {}, round = 1.35, speed = 1, dim = 0.1, lock = false, tint = nil, textColor = Color3.new(1, 1, 1) }
local WHITE = Color3.new(1, 1, 1)
local MUTED = Color3.fromRGB(225, 225, 225)

local themed, glassParts, rims = {}, {}, {}
local onTheme = {}
local function colorOf(key)
	if key == "accent" then return settings.accent or THEMES[settings.theme].accent end
	return settings.tint or THEMES[settings.theme].tint
end
local function themeBind(obj, prop, key)
	themed[obj] = { prop, key }
	obj[prop] = colorOf(key)
	obj.Destroying:Connect(function() themed[obj] = nil end)
end

local function tween(obj, props, t, style)
	if not settings.anims then
		for k, v in props do obj[k] = v end
		return
	end
	TweenService:Create(obj, TweenInfo.new((t or 0.22) / settings.speed, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props):Play()
end

---------------------------------------------------------------- UI factory
local function new(class, props, children)
	local o = Instance.new(class)
	for k, v in props or {} do
		if k ~= "Parent" then o[k] = v end
	end
	for _, c in children or {} do c.Parent = o end
	if props and props.Parent then o.Parent = props.Parent end
	return o
end
local function corner(p, r) return new("UICorner", { CornerRadius = UDim.new(0, r or 14), Parent = p }) end
local function stroke(p, transparency, thickness, color)
	return new("UIStroke", { Color = color or WHITE, Transparency = transparency, Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = p })
end
local function box(parent, x, y, w, h, props)
	local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, BorderSizePixel = 0 })
	for k, v in props or {} do f[k] = v end
	f.Parent = parent
	return f
end
local function label(parent, text, x, y, w, h, size, color, font, align)
	return new("TextLabel", { Parent = parent, BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		Text = text, TextSize = size or 14, TextColor3 = color or WHITE, Font = font or Enum.Font.BuilderSans,
		TextXAlignment = align or Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
end

local uiGroup = new("SoundGroup", { Name = "JeffyUI", Volume = 1, Parent = SoundService })
new("ReverbSoundEffect", { DecayTime = 0.9, Density = 0.7, Diffusion = 0.8, DryLevel = 0, WetLevel = -14, Parent = uiGroup })
new("EqualizerSoundEffect", { LowGain = -8, MidGain = -2, HighGain = 1, Parent = uiGroup })
local PING, TICK = "rbxasset://sounds/electronicpingshort.wav", "rbxasset://sounds/clickfast.wav"
-- Each note: sound, pitch, volume, delay
local SOUND = {
	click = { { TICK, 1.6, 0.25, 0 }, { PING, 2.0, 0.04, 0.01 } },
	hover = { { TICK, 2.8, 0.05, 0 } },
	open = { { PING, 0.95, 0.09, 0 }, { PING, 1.19, 0.08, 0.055 }, { PING, 1.43, 0.07, 0.11 } },
	close = { { PING, 1.43, 0.07, 0 }, { PING, 1.19, 0.07, 0.05 }, { PING, 0.95, 0.08, 0.1 } },
	on = { { PING, 1.19, 0.09, 0 }, { PING, 1.78, 0.08, 0.07 } },
	off = { { PING, 1.78, 0.07, 0 }, { PING, 1.19, 0.08, 0.07 } },
	mini = { { PING, 1.9, 0.06, 0 }, { TICK, 0.9, 0.2, 0.04 } },
	error = { { PING, 0.6, 0.12, 0 }, { PING, 0.56, 0.12, 0.09 } },
}
local Debris = game:GetService("Debris")
local function playSfx(name)
	if not settings.sounds then return end
	for _, n in SOUND[name] do
		task.delay(n[4], function()
			local x = new("Sound", { SoundId = n[1], PlaybackSpeed = n[2], Volume = n[3], SoundGroup = uiGroup, Parent = uiGroup })
			x:Play()
			Debris:AddItem(x, 2)
		end)
	end
end
local function click() playSfx("click") end

local function hoverable(b)
	local s = new("UIScale", { Parent = b })
	local edge = b:FindFirstChildOfClass("UIStroke")
	local sweep = new("Frame", { Name = "Sweep", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = b })
	local round = b:FindFirstChildOfClass("UICorner")
	if round then round:Clone().Parent = sweep end
	local band = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1, 0), Parent = sweep, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 1), NumberSequenceKeypoint.new(0.5, 0.78),
		NumberSequenceKeypoint.new(0.65, 1), NumberSequenceKeypoint.new(1, 1) }) })
	b.MouseEnter:Connect(function()
		playSfx("hover")
		band.Offset = Vector2.new(-1, 0)
		tween(band, { Offset = Vector2.new(1, 0) }, 0.6, Enum.EasingStyle.Sine)
		tween(s, { Scale = 1.035 }, 0.15)
		if edge then tween(edge, { Transparency = 0.45 }, 0.15) end
	end)
	b.MouseLeave:Connect(function()
		tween(s, { Scale = 1 }, 0.15)
		if edge then tween(edge, { Transparency = 0.84 }, 0.2) end
	end)
	b.MouseButton1Down:Connect(function() tween(s, { Scale = 0.9 }, 0.08) end)
	b.MouseButton1Up:Connect(function() tween(s, { Scale = 1.035 }, 0.5, Enum.EasingStyle.Elastic) end)
end
local function button(parent, text, x, y, w, h, fn, accent)
	local b = new("TextButton", { Parent = parent, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), AutoButtonColor = false,
		Text = text, TextColor3 = WHITE, TextSize = 14, Font = Enum.Font.BuilderSansMedium, BackgroundColor3 = WHITE,
		BackgroundTransparency = accent and 0.72 or 0.9, BorderSizePixel = 0, TextTruncate = Enum.TextTruncate.AtEnd })
	if accent then themeBind(b, "BackgroundColor3", "accent") end
	corner(b, 10)
	stroke(b, 0.84)
	hoverable(b)
	b.Activated:Connect(function() click(); fn(b) end)
	return b
end

local function glass(parent, w, h, radius)
	local holder = box(parent, 0, 0, w, h)
	for i, t in { 0.9, 0.94, 0.97 } do
		local s = box(holder, 0, i * 2, w, h)
		corner(s, radius)
		stroke(s, t, i * 5, Color3.new(0, 0, 0))
	end
	local surface = box(holder, 0, 0, w, h, { Active = true, ClipsDescendants = false })
	themeBind(surface, "BackgroundColor3", "tint")
	corner(surface, radius)
	local rim = stroke(surface, 0.25, 1.4)
	local rimGrad = new("UIGradient", { Rotation = 65, Parent = rim, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.8), NumberSequenceKeypoint.new(0.7, 0.92), NumberSequenceKeypoint.new(1, 0.15) }) })
	table.insert(rims, rimGrad)
	local inner = box(surface, 2, 2, w - 4, h - 4, { ZIndex = 0 })
	corner(inner, radius - 2)
	new("UIGradient", { Rotation = 90, Parent = stroke(inner, 0.55, 2), Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 1), NumberSequenceKeypoint.new(0.85, 1), NumberSequenceKeypoint.new(1, 0.5) }) })
	local sheen = box(surface, 0, 0, w, h, { BackgroundColor3 = WHITE, ZIndex = 0 })
	corner(sheen, radius)
	local grad = new("UIGradient", { Rotation = 72, Parent = sheen })
	local shine = box(surface, 0, 0, w, h, { BackgroundColor3 = WHITE, BackgroundTransparency = 0, ZIndex = 0 })
	corner(shine, radius)
	local glare = new("UIGradient", { Rotation = 18, Parent = shine, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 1), NumberSequenceKeypoint.new(0.5, 0.9),
		NumberSequenceKeypoint.new(0.7, 1), NumberSequenceKeypoint.new(1, 1) }) })
	local entry = { surface = surface, grad = grad, glare = glare }
	table.insert(glassParts, entry)
	surface.Destroying:Connect(function()
		local i = table.find(glassParts, entry)
		if i then table.remove(glassParts, i) end
		local j = table.find(rims, rimGrad)
		if j then table.remove(rims, j) end
	end)

	new("UIGradient", { Rotation = 90, Parent = stroke(box(surface, 1, 1, w - 2, h - 2, { ZIndex = 0 }), 0.35, 1), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 1), NumberSequenceKeypoint.new(0.9, 1), NumberSequenceKeypoint.new(1, 0.6) }) })
	for _, c in surface:GetChildren() do
		if c:IsA("Frame") and not c:FindFirstChildOfClass("UICorner") then corner(c, radius - 1) end
	end
	return holder, surface
end

local function scroller(parent, x, y, w, h, gap)
	local s = new("ScrollingFrame", { Parent = parent, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageTransparency = 0.5,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y })
	new("UIListLayout", { Padding = UDim.new(0, gap or 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = s })
	new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 8), Parent = s })
	return s
end
local function clearList(s)
	for _, c in s:GetChildren() do
		if c:IsA("GuiObject") then c:Destroy() end
	end
end

local dragging
local function slider(parent, x, y, w, min, max, value, fn)
	local hit = new("TextButton", { Parent = parent, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 20), Text = "", BackgroundTransparency = 1 })
	local track = box(hit, 0, 7, w, 6, { BackgroundColor3 = WHITE, BackgroundTransparency = 0.85 })
	corner(track, 3)
	local fill = box(track, 0, 0, 0, 6, { BackgroundTransparency = 0 })
	themeBind(fill, "BackgroundColor3", "accent")
	corner(fill, 3)
	local knob = box(track, 0, 3, 14, 14, { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BackgroundTransparency = 0 })
	corner(knob, 7)
	local function set(alpha)
		alpha = math.clamp(alpha, 0, 1)
		fill.Size = UDim2.fromScale(alpha, 1)
		knob.Position = UDim2.new(alpha, 0, 0, 3)
	end
	set((value - min) / (max - min))
	local function drag(pos)
		local alpha = math.clamp((pos.X - hit.AbsolutePosition.X) / math.max(hit.AbsoluteSize.X, 1), 0, 1)
		set(alpha)
		fn(min + (max - min) * alpha)
	end
	hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = drag
			drag(i.Position)
		end
	end)
	return function(v) if dragging ~= drag then set((v - min) / (max - min)) end end
end
connect(UIS.InputChanged, function(i)
	if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then dragging(i.Position) end
end)
connect(UIS.InputEnded, function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = nil end
end)

---------------------------------------------------------------- Roots
local gui = new("ScreenGui", { Name = "CommandHub", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 50,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = playerGui })
local overlay = box(gui, 0, 0, 0, 0, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), Visible = false })
overlay.Name = "Overlay"
local stage = box(gui, 0, 0, 0, 0)
local stageScale = new("UIScale", { Parent = stage })
local blur = new("BlurEffect", { Name = "CommandHubBlur", Size = 0, Parent = Lighting })

local function resize()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	local s = math.clamp(math.min(vp.X / 800, vp.Y / 620), 0.5, 1) * settings.scale
	stageScale.Scale = s
	stage.Size = UDim2.fromOffset(vp.X / s, vp.Y / s)
end
connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), resize)

---------------------------------------------------------------- Jeffy logo
local function logo(parent, x, y, size)
	local root = box(parent, x, y, size, size)
	local k = size / 512
	local clip = box(root, 130 * k, 60 * k, 262 * k, 140 * k, { ClipsDescendants = true })
	local dome = box(clip, 131 * k, 141 * k, 142 * k, 142 * k, { AnchorPoint = Vector2.new(0.5, 0.5) })
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = dome })
	new("UIStroke", { Color = WHITE, Thickness = math.max(36 * k, 1), Parent = dome })
	for _, r in { { 123, 185, 266 }, { 62, 266, 389 }, { 144, 348, 225 } } do
		local bar = box(root, r[1] * k, r[2] * k, r[3] * k, 41 * k, { BackgroundColor3 = WHITE, BackgroundTransparency = 0 })
		new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = bar })
	end
	return root
end

---------------------------------------------------------------- Toast + character
local toast = new("TextLabel", { Parent = stage, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 1, -170), Size = UDim2.fromOffset(240, 36),
	TextSize = 15, Font = Enum.Font.BuilderSansMedium, TextColor3 = WHITE, Visible = false, BackgroundTransparency = 0.15, TextWrapped = true, ZIndex = 20 })
themeBind(toast, "BackgroundColor3", "tint")
corner(toast, 19)
stroke(toast, 0.75)
local toastId = 0
local function notify(msg)
	toastId += 1
	local id = toastId
	toast.Text, toast.Visible = msg, true
	task.delay(2.8, function() if id == toastId then toast.Visible = false end end)
end

local function parts()
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if not (hum and root) or hum.Health <= 0 then error("Your character isn't ready.", 0) end
	return c, hum, root
end

local cam = workspace.CurrentCamera
local defaults = { fov = cam.FieldOfView, gravity = workspace.Gravity, minZoom = player.CameraMinZoomDistance, maxZoom = player.CameraMaxZoomDistance }
local function captureDefaults(c)
	local hum = c:WaitForChild("Humanoid", 10)
	if hum then
		defaults.speed, defaults.jumpPower, defaults.jumpHeight, defaults.useJP = hum.WalkSpeed, hum.JumpPower, hum.JumpHeight, hum.UseJumpPower
	end
end
if player.Character then task.spawn(captureDefaults, player.Character) end

local fly, ragdollUndo
local hidden = {}
local function stopFly()
	if not fly then return end
	fly.vel:Destroy(); fly.align:Destroy(); fly.att:Destroy()
	if fly.hum.Parent then fly.hum.PlatformStand = false end
	fly = nil
end
local function startFly(speed)
	local _, hum, root = parts()
	stopFly()
	local att = new("Attachment", { Parent = root })
	local vel = new("LinearVelocity", { Attachment0 = att, MaxForce = 1e7, VectorVelocity = Vector3.zero, RelativeTo = Enum.ActuatorRelativeTo.World, Parent = root })
	local align = new("AlignOrientation", { Attachment0 = att, Mode = Enum.OrientationAlignmentMode.OneAttachment, Responsiveness = 40, MaxTorque = 1e7, CFrame = root.CFrame, Parent = root })
	hum.PlatformStand = true
	fly = { att = att, vel = vel, align = align, hum = hum, speed = speed }
end
local function showCharacter()
	for obj, t in hidden do
		if obj.Parent then obj.Transparency = t end
	end
	table.clear(hidden)
end
local function resetAll()
	stopFly(); showCharacter()
	if ragdollUndo then ragdollUndo() end
	local _, hum = parts()
	if defaults.speed then
		hum.UseJumpPower = defaults.useJP
		hum.WalkSpeed, hum.JumpPower, hum.JumpHeight = defaults.speed, defaults.jumpPower, defaults.jumpHeight
	end
	hum.Sit = false
	workspace.Gravity, cam.FieldOfView = defaults.gravity, defaults.fov
	player.CameraMaxZoomDistance, player.CameraMinZoomDistance = defaults.maxZoom, defaults.minZoom
end
connect(player.CharacterAdded, function(c)
	stopFly()
	table.clear(hidden)
	ragdollUndo = nil
	captureDefaults(c)
end)

---------------------------------------------------------------- Command registry
local commands, order, recent = {}, {}, {}
local function register(category, name, args, desc, fn)
	commands[name] = { category = category, name = name, args = args, desc = desc, fn = fn }
	table.insert(order, commands[name])
end
local function num(v, min, max, default)
	if v == nil and default then return default end
	local n = tonumber(v)
	if not n or n ~= n or n < min or n > max then error(("Enter a number from %s to %s."):format(min, max), 0) end
	return n
end
local fps = 60
local function pingText()
	local ok, p = pcall(player.GetNetworkPing, player)
	return ok and ("%d ms"):format(p * 1000) or "n/a"
end
local function posText()
	local _, _, root = parts()
	local p = root.Position
	return ("%.1f, %.1f, %.1f"):format(p.X, p.Y, p.Z)
end
local cmdBox, logList

register("Movement", "speed", "<0-500>", "Set walk speed", function(a) local _, h = parts(); h.WalkSpeed = num(a[1], 0, 500); return "Speed " .. h.WalkSpeed end)
register("Movement", "jump", "<0-500>", "Set jump power", function(a) local n = num(a[1], 0, 500); local _, h = parts(); h.UseJumpPower = true; h.JumpPower = n; return "Jump power " .. n end)
register("Movement", "gravity", "<0-1000>", "Set local gravity", function(a) workspace.Gravity = num(a[1], 0, 1000); return "Gravity " .. workspace.Gravity end)
register("Movement", "sit", "", "Sit down", function() local _, h = parts(); h.Sit = true; return "Sitting" end)
register("Movement", "reset", "", "Restore all defaults", function() extra.cleanup(); resetAll(); return "Defaults restored" end)
register("Camera", "fov", "<1-120>", "Set field of view", function(a) cam.FieldOfView = num(a[1], 1, 120); return "FOV " .. a[1] end)
register("Camera", "zoom", "<1-500>", "Lock camera distance", function(a)
	local n = num(a[1], 1, 500)
	player.CameraMinZoomDistance = 0.5; player.CameraMaxZoomDistance = n; player.CameraMinZoomDistance = n
	return "Camera distance " .. n
end)
register("Character", "respawn", "", "Respawn your character", function() local _, h = parts(); h.Health = 0; h:ChangeState(Enum.HumanoidStateType.Dead); return "Respawning" end)
register("Utility", "fps", "", "Show frame rate", function() return ("%d FPS"):format(fps) end)
register("Utility", "ping", "", "Show network ping", function() return "Ping " .. pingText() end)
register("Utility", "position", "", "Show your position", function() return "Position " .. posText() end)
register("Utility", "coordinates", "", "Put coordinates in the box to copy", function()
	local text = posText()
	task.defer(function() cmdBox.Text = text; cmdBox:CaptureFocus() end)
	return "Select the text to copy it"
end)
register("Utility", "clear", "", "Clear the output log", function() clearList(logList); return nil end)
local waypoints = {}
local function teleport(position)
	local c, hum, root = parts()
	hum.Sit = false
	c:PivotTo(CFrame.new(position) * root.CFrame.Rotation)
	root.AssemblyLinearVelocity = Vector3.zero
end
register("Teleport", "tp", "<name | x y z>", "Go to a saved point or coordinates", function(a)
	if #a >= 3 then
		local v = {}
		for i = 1, 3 do v[i] = num((a[i]:gsub(",", "")), -100000, 100000) end
		teleport(Vector3.new(v[1], v[2], v[3]))
		return "Teleported"
	end
	local point = a[1] and waypoints[a[1]:lower()]
	if not point then error("No saved point with that name. Use setpoint <name> first.", 0) end
	teleport(point)
	return "Teleported to " .. a[1]
end)
register("Teleport", "setpoint", "<name>", "Save where you are standing", function(a)
	if not a[1] then error("Give the point a name, like: setpoint base", 0) end
	local _, _, root = parts()
	waypoints[a[1]:lower()] = root.Position
	return "Saved " .. a[1]
end)
register("Teleport", "tpspawn", "", "Go to the spawn point", function()
	local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	if not spawn then error("This place has no SpawnLocation.", 0) end
	teleport(spawn.Position + Vector3.new(0, 5, 0))
	return "At spawn"
end)
register("Teleport", "forward", "[studs]", "Jump ahead where you face", function(a)
	local n = num(a[1], 1, 500, 20)
	local _, _, root = parts()
	teleport(root.Position + root.CFrame.LookVector * n)
	return "Moved " .. n .. " studs"
end)
register("Fun", "ragdoll", "", "Ragdoll for 3 seconds", function()
	if ragdollUndo then error("Already ragdolling.", 0) end
	stopFly()
	local c, hum = parts()
	local made, motors, collide = {}, {}, {}
	for _, j in c:GetDescendants() do
		if j:IsA("Motor6D") and j.Name ~= "Neck" and j.Name ~= "Root" and j.Name ~= "RootJoint" and j.Part0 and j.Part1 then
			local a0 = new("Attachment", { CFrame = j.C0, Parent = j.Part0 })
			local a1 = new("Attachment", { CFrame = j.C1, Parent = j.Part1 })
			table.insert(made, a0); table.insert(made, a1)
			table.insert(made, new("BallSocketConstraint", { Attachment0 = a0, Attachment1 = a1, LimitsEnabled = true, UpperAngle = 60, Parent = j.Part0 }))
			collide[j.Part1] = j.Part1.CanCollide
			j.Part1.CanCollide = true
			j.Enabled = false
			table.insert(motors, j)
		end
	end
	hum.PlatformStand = true
	hum:ChangeState(Enum.HumanoidStateType.Physics)
	local undo
	undo = function()
		if ragdollUndo ~= undo then return end
		ragdollUndo = nil
		for _, o in made do o:Destroy() end
		for _, j in motors do j.Enabled = true end
		for p, v in collide do p.CanCollide = v end
		if hum.Parent then hum.PlatformStand = false; hum:ChangeState(Enum.HumanoidStateType.GettingUp) end
	end
	ragdollUndo = undo
	task.delay(3, undo)
	return "Ragdolled"
end)

local StarterGui = game:GetService("StarterGui")
local noclipConn, jumpConn, lightBackup
local function stopNoclip()
	if not noclipConn then return end
	noclipConn:Disconnect(); noclipConn = nil
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if root then root.CanCollide = true end
end
local function stopJump()
	if jumpConn then jumpConn:Disconnect(); jumpConn = nil end
end
local function restoreLight()
	if not lightBackup then return end
	for k, v in lightBackup do Lighting[k] = v end
	lightBackup = nil
end
local function backupLight()
	lightBackup = lightBackup or { Brightness = Lighting.Brightness, Ambient = Lighting.Ambient, ClockTime = Lighting.ClockTime,
		FogEnd = Lighting.FogEnd, GlobalShadows = Lighting.GlobalShadows }
end
register("Movement", "hipheight", "<0-50>", "Float above the ground", function(a) local n = num(a[1], 0, 50); local _, h = parts(); h.HipHeight = n; return "Hip height " .. n end)
register("World", "time", "<0-24>", "Set time of day for you", function(a) local n = num(a[1], 0, 24); backupLight(); Lighting.ClockTime = n; return "Time " .. n end)
register("World", "nofog", "", "Push fog far away", function() backupLight(); Lighting.FogEnd = 1e6; return "Fog cleared" end)
register("Fun", "dance", "", "Play the dance emote", function() local _, h = parts(); h:PlayEmote("dance"); return "Dancing" end)
register("Fun", "wave", "", "Wave", function() local _, h = parts(); h:PlayEmote("wave"); return "Waving" end)
register("Fun", "cheer", "", "Cheer", function() local _, h = parts(); h:PlayEmote("cheer"); return "Cheering" end)
register("Utility", "friend", "<name>", "Send a friend request", function(a)
	local q = (a[1] or ""):lower()
	for _, other in Players:GetPlayers() do
		if other ~= player and q ~= "" and other.Name:lower():sub(1, #q) == q then
			StarterGui:SetCore("PromptSendFriendRequest", other)
			return "Friend request prompt for " .. other.Name
		end
	end
	error("No player in this server matches that name.", 0)
end)
register("Utility", "open", "<tab>", "Open a tab", function(a)
	for _, n in { "Home", "Commands", "Players", "Settings", "Player", "Roles", "Announce" } do
		if n:lower() == (a[1] or ""):lower() then task.defer(showTab, n); return "Opened " .. n end
	end
	error("No tab with that name.", 0)
end)
function extra.cleanup()
	stopNoclip(); stopJump(); restoreLight()
	player.CameraMode = Enum.CameraMode.Classic
	local ok, _, _, root = pcall(parts)
	if ok then root.Anchored = false end
end
connect(player.CharacterAdded, function() stopNoclip() end)

do
	local saved, watcher = {}, nil
	local function set(obj, prop, value)
		local entry = saved[obj] or {}
		saved[obj] = entry
		if entry[prop] == nil then entry[prop] = obj[prop] end
		obj[prop] = value
	end
	local function lighten(d)
		if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles") or d:IsA("PostEffect") then
			if d.Name ~= "CommandHubBlur" then set(d, "Enabled", false) end
		elseif d:IsA("BasePart") and not d:IsA("Terrain") then
			set(d, "CastShadow", false)
			set(d, "Material", Enum.Material.SmoothPlastic)
		end
	end
	function perf.set(on)
		if on == perf.on then return end
		perf.on = on
		if on then
			set(Lighting, "GlobalShadows", false)
			set(workspace.Terrain, "WaterWaveSize", 0)
			set(workspace.Terrain, "WaterReflectance", 0)
			for _, d in Lighting:GetDescendants() do lighten(d) end
			watcher = workspace.DescendantAdded:Connect(lighten)
			task.spawn(function()
				for i, d in workspace:GetDescendants() do
					if not perf.on then return end
					lighten(d)
					if i % 1500 == 0 then task.wait() end
				end
			end)
		else
			if watcher then watcher:Disconnect(); watcher = nil end
			for obj, props in saved do
				for prop, value in props do pcall(function() obj[prop] = value end) end
			end
			table.clear(saved)
		end
		for _, fn in perf.listeners do fn() end
	end
end
local toggles = {}
local function toggle(category, name, args, desc, isOn, start, stop)
	toggles[name] = { isOn = isOn, stop = stop }
	register(category, name, args, desc, function(a)
		if isOn() and #a == 0 then stop(); return name .. " off" end
		start(a)
		return name .. " on"
	end)
end
toggle("Movement", "fly", "[speed]", "WASD, Space up, Q down. Run again to land",
	function() return fly ~= nil end, function(a) startFly(num(a[1], 1, 300, 60)) end, stopFly)
toggle("Movement", "noclip", "", "Walk through walls", function() return noclipConn ~= nil end, function()
	stopNoclip()
	noclipConn = RunService.Stepped:Connect(function()
		local c = player.Character
		if not c then return end
		for _, d in c:GetDescendants() do
			if d:IsA("BasePart") then d.CanCollide = false end
		end
	end)
end, stopNoclip)
toggle("Movement", "infjump", "", "Jump again in mid-air", function() return jumpConn ~= nil end, function()
	stopJump()
	jumpConn = UIS.JumpRequest:Connect(function()
		local ok, _, hum = pcall(parts)
		if ok then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
	end)
end, stopJump)
toggle("Movement", "freeze", "", "Hold your character still", function()
	local c = player.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return r ~= nil and r.Anchored
end, function() local _, _, r = parts(); r.Anchored = true end, function() local _, _, r = parts(); r.Anchored = false end)
toggle("Character", "hide", "", "Hide your character on your screen", function() return next(hidden) ~= nil end, function()
	local c = parts()
	for _, d in c:GetDescendants() do
		if (d:IsA("BasePart") or d:IsA("Decal")) and hidden[d] == nil then hidden[d] = d.Transparency; d.Transparency = 1 end
	end
end, showCharacter)
toggle("Camera", "firstperson", "", "Lock first person", function() return player.CameraMode == Enum.CameraMode.LockFirstPerson end,
function() player.CameraMode = Enum.CameraMode.LockFirstPerson end, function() player.CameraMode = Enum.CameraMode.Classic end)
toggle("World", "fullbright", "", "Brighten your view", function() return Lighting.GlobalShadows == false and Lighting.Brightness == 3 end, function()
	backupLight()
	Lighting.Brightness, Lighting.Ambient, Lighting.GlobalShadows = 3, Color3.fromRGB(200, 200, 200), false
end, restoreLight)
local hudHidden = false
toggle("Utility", "hidehud", "", "Hide Roblox UI", function() return hudHidden end,
function() hudHidden = true; StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end,
function() hudHidden = false; StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, true) end)
toggle("Utility", "performance", "", "Lighter graphics for more FPS", function() return perf.on end,
function() perf.set(true) end, function() perf.set(false) end)

local logCount = 0
local refreshRecent
local function addLog(text, bad)
	logCount += 1
	local l = label(logList, text, 0, 0, 0, 0, 14, bad and WHITE or MUTED)
	l.Size, l.AutomaticSize, l.TextWrapped, l.LayoutOrder = UDim2.new(1, 0, 0, 18), Enum.AutomaticSize.Y, true, logCount
	l.TextTruncate = Enum.TextTruncate.None
	task.defer(function() logList.CanvasPosition = Vector2.new(0, logList.AbsoluteCanvasSize.Y) end)
end
local function execute(line)
	local args = string.split((line:gsub("%s+", " "):match("^%s*(.-)%s*$")), " ")
	local name = table.remove(args, 1):lower()
	if name == "" then return end
	local cmd = commands[name]
	if not cmd then
		addLog("Unknown command: " .. name, true); notify("Unknown command: " .. name)
		return
	end
	local ok, result = pcall(cmd.fn, args)
	if ok and result then
		addLog("› " .. line .. "  " .. result); notify(result)
		if toggles[name] then playSfx(toggles[name].isOn() and "on" or "off") end
		if extra.window then extra.window(cmd, result) end
	elseif not ok then addLog(tostring(result), true); notify(tostring(result)); playSfx("error") end
	if ok then
		local i = table.find(recent, line)
		if i then table.remove(recent, i) end
		table.insert(recent, 1, line)
		recent[9] = nil
		refreshRecent()
	end
end

---------------------------------------------------------------- Profile
local profileHolder, profile = glass(stage, 240, 112, 16)
profileHolder.AnchorPoint = Vector2.new(1, 1)
profileHolder.Position = UDim2.new(1, -12, 1, -12)
local thumb = ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(math.max(player.UserId, 1))
local function avatar(parent, x, y, size)
	local a = new("ImageLabel", { Parent = parent, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), Image = thumb, BackgroundColor3 = WHITE, BackgroundTransparency = 0.88 })
	corner(a, size)
	stroke(a, 0.4, 1)
	return a
end
avatar(profile, 12, 12, 48)
label(profile, player.DisplayName, 70, 16, 158, 20, 15, WHITE, Enum.Font.BuilderSansBold)
label(profile, "@" .. player.Name, 70, 36, 158, 18, 12, MUTED)
label(profile, "ID " .. player.UserId, 12, 64, 216, 16, 12, MUTED)
local profFps = label(profile, "", 12, 84, 100, 20, 14, WHITE, Enum.Font.BuilderSansBold)
local function overlayShown()
	local o = gui:FindFirstChild("Overlay")
	return o ~= nil and o.Visible
end
local boost = button(profile, "Boost off", 136, 58, 92, 24, function() perf.set(not perf.on) end)
boost.TextSize = 12
table.insert(perf.listeners, function()
	boost.Text = perf.on and "Boost on" or "Boost off"
	blur.Size = perf.on and 0 or (overlayShown() and settings.blur or 0)
end)
local profPing = label(profile, "", 128, 84, 100, 20, 14, WHITE, Enum.Font.BuilderSansBold, Enum.TextXAlignment.Right)

---------------------------------------------------------------- Main panel and pages
local mainHolder, main = glass(stage, 700, 480, 26)
mainHolder.Position = UDim2.fromOffset(12, 64)
local mainScale = new("UIScale", { Scale = settings.panel, Parent = mainHolder })
local title = label(main, "", 26, 18, 400, 32, 26, WHITE, Enum.Font.BuilderSansBold)
logo(main, 586, 12, 40)
local brand = label(main, "Jeffy", 626, 20, 60, 24, 17, WHITE, Enum.Font.BuilderSansBold)
local shimmers = {}
local title2 = title
for _, l in { brand, title2 } do
	table.insert(shimmers, new("UIGradient", { Parent = l, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(215, 215, 215)),
		ColorSequenceKeypoint.new(0.5, WHITE), ColorSequenceKeypoint.new(1, Color3.fromRGB(215, 215, 215)) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 0.3) }) }))
end
local pages = {}
for _, n in { "Home", "Commands", "Players", "Settings", "Player", "Roles", "Announce" } do
	pages[n] = box(main, 24, 64, 652, 398, { Visible = false })
end
local function card(parent, x, y, w, h)
	local f = box(parent, x, y, w, h, { BackgroundColor3 = WHITE, BackgroundTransparency = 0.93 })
	corner(f, 16)
	new("UIGradient", { Rotation = 60, Parent = stroke(f, 0.55), Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.9), NumberSequenceKeypoint.new(1, 0.4) }) })
	return f
end
local function stat(parent, name, x, y, w)
	local c = card(parent, x, y, w, 72)
	label(c, name, 14, 10, w - 24, 18, 13, MUTED)
	return label(c, "–", 14, 32, w - 24, 28, 21, WHITE, Enum.Font.BuilderSansBold)
end

-- Home
local home = pages.Home
local hFps, hSpeed, hFov, recentList
local homeTiles = {}
do
	local search = new("TextBox", { Parent = card(home, 0, 0, 652, 40), Position = UDim2.fromOffset(16, 0), Size = UDim2.fromOffset(620, 40),
		BackgroundTransparency = 1, Text = "", PlaceholderText = "Search commands, tabs and settings", PlaceholderColor3 = MUTED,
		TextColor3 = WHITE, TextSize = 15, Font = Enum.Font.BuilderSans, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false })
	hFps, hSpeed, hFov = stat(home, "Frame rate", 0, 50, 210), stat(home, "Walk speed", 221, 50, 210), stat(home, "Field of view", 442, 50, 210)

	for i, name in { "Commands", "Players", "Settings", "Player" } do
		local b = button(home, "", (i - 1) * 88, 132, 82, 266, function() showTab(name) end)
		label(b, name, 0, 30, 82, 24, 14, WHITE, Enum.Font.BuilderSansBold, Enum.TextXAlignment.Center)
		local icon = box(b, 14, 118, 30, 30)
		new("UIScale", { Scale = 1.8, Parent = icon })
		homeTiles[name] = icon
	end

	local friends = card(home, 356, 132, 296, 164)
	label(friends, "Players in this server", 14, 8, 300, 20, 15, WHITE, Enum.Font.BuilderSansBold)
	local list = scroller(friends, 8, 34, 284, 124, 4)
	local function render()
		clearList(list)
		local n = 0
		for _, other in Players:GetPlayers() do
			if other == player then continue end
			n += 1
			local r = box(list, 0, 0, 270, 36)
			r.LayoutOrder = n
			corner(new("ImageLabel", { Parent = r, Position = UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(32, 32), BackgroundTransparency = 0.9,
				Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(math.max(other.UserId, 1)) }), 16)
			label(r, other.DisplayName, 42, 2, 130, 17, 14, WHITE, Enum.Font.BuilderSansMedium)
			label(r, "@" .. other.Name, 42, 19, 130, 15, 12, MUTED)
			local add = button(r, "Add friend", 178, 3, 90, 30, function()
				pcall(StarterGui.SetCore, StarterGui, "PromptSendFriendRequest", other)
			end, true)
			task.spawn(function()
				local ok, isFriend = pcall(player.IsFriendsWith, player, other.UserId)
				if ok and isFriend and add.Parent then add.Text = "Friends" end
			end)
		end
		if n == 0 then label(list, "Nobody else is here yet.", 0, 0, 260, 28, 14, MUTED) end
	end
	connect(Players.PlayerAdded, render)
	connect(Players.PlayerRemoving, function() task.defer(render) end)
	render()

	local recentCard = card(home, 356, 304, 296, 94)
	label(recentCard, "Recently used", 14, 6, 300, 18, 14, WHITE, Enum.Font.BuilderSansBold)
	recentList = scroller(recentCard, 8, 28, 284, 62, 4)

	local results = box(home, 0, 46, 652, 220, { Visible = false, BackgroundTransparency = 0.05, ZIndex = 6, Active = true })
	themeBind(results, "BackgroundColor3", "tint")
	corner(results, 14)
	stroke(results, 0.7)
	local found = scroller(results, 8, 8, 640, 204, 4)
	search:GetPropertyChangedSignal("Text"):Connect(function()
		clearList(found)
		local q = search.Text:lower()
		results.Visible = q ~= ""
		if q == "" then return end
		local count = 0
		local function hit(text, keys, fn)
			if not (text .. " " .. keys):lower():find(q, 1, true) then return end
			count += 1
			local b = button(found, "  " .. text, 0, 0, 624, 32, function() search.Text = ""; fn() end)
			b.TextXAlignment, b.LayoutOrder = Enum.TextXAlignment.Left, count
		end
		for _, t in { { "Home", "" }, { "Commands", "" }, { "Players", "spectate esp teleport copy" },
			{ "Settings", "theme position text size dock panel profile blur transparency glass sound animation scale performance settings" }, { "Player", "profile speed jump" } } do
			hit("Tab: " .. t[1], t[2], function() showTab(t[1]) end)
		end
		for _, c in order do
			hit(("Command: %s  %s"):format(c.name, c.desc), c.category, function()
				if c.args:sub(1, 1) == "<" then showTab("Commands"); cmdBox.Text = c.name .. " "; cmdBox:CaptureFocus()
				else execute(c.name) end
			end)
		end
		if count == 0 then label(found, "No match. Try a command or tab name.", 0, 0, 600, 30, 14, MUTED) end
	end)
end
function refreshRecent()
	clearList(recentList)
	if #recent == 0 then label(recentList, "Run a command and it appears here.", 0, 0, 270, 24, 13, MUTED) end
	for i, line in recent do
		button(recentList, line, 0, 0, 270, 28, function() execute(line) end).LayoutOrder = i
	end
end
refreshRecent()

-- Commands
local cp = pages.Commands
local cmdList = scroller(cp, 0, 44, 448, 294)
cmdList:FindFirstChildOfClass("UIListLayout"):Destroy()
new("UIGridLayout", { CellSize = UDim2.fromOffset(212, 58), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = cmdList })
local logCard = card(cp, 458, 44, 194, 294)
label(logCard, "Output", 12, 6, 170, 20, 14, WHITE, Enum.Font.BuilderSansBold)
logList = scroller(logCard, 8, 30, 180, 256, 4)
local inputCard = card(cp, 0, 348, 652, 46)
cmdBox = new("TextBox", { Parent = inputCard, Position = UDim2.fromOffset(16, 0), Size = UDim2.fromOffset(620, 46), BackgroundTransparency = 1,
	PlaceholderText = "Type a command. Tab completes, Enter runs.", PlaceholderColor3 = MUTED, Text = "", TextColor3 = WHITE,
	TextSize = 16, Font = Enum.Font.BuilderSans, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false })
local sugg = box(cp, 0, 0, 652, 0, { Visible = false, BackgroundTransparency = 0.04, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromOffset(0, 342), ZIndex = 5 })
themeBind(sugg, "BackgroundColor3", "tint")
corner(sugg, 14)
stroke(sugg, 0.7)
local suggList = scroller(sugg, 6, 6, 640, 0, 2)
local matches, selected, rows = {}, 1, {}
local function highlight()
	for i, r in rows do r.BackgroundTransparency = i == selected and 0.65 or 0.95 end
	suggList.CanvasPosition = Vector2.new(0, math.max(0, selected - 5) * 34)
end
local function complete(cmd)
	cmdBox.Text = cmd.name .. (cmd.args ~= "" and " " or "")
	cmdBox.CursorPosition = #cmdBox.Text + 1
end
local function suggest()
	clearList(suggList)
	table.clear(rows); table.clear(matches)
	local text = cmdBox.Text:lower()
	local word = text:match("^%s*(%S*)")
	local typingArgs = text:match("^%s*%S+%s") ~= nil
	if word ~= "" then
		for _, c in order do
			if (typingArgs and c.name == word) or (not typingArgs and c.name:sub(1, #word) == word) then table.insert(matches, c) end
		end
	end
	selected = 1
	for i, c in matches do
		local r = button(suggList, ("  %s %s   %s"):format(c.name, c.args, c.desc), 0, 0, 624, 32, function()
			complete(c); cmdBox:CaptureFocus()
		end, true)
		r.TextXAlignment, r.LayoutOrder = Enum.TextXAlignment.Left, i
		rows[i] = r
	end
	local h = math.min(#matches, 5) * 34 + 4
	sugg.Size, suggList.Size = UDim2.fromOffset(652, h + 10), UDim2.fromOffset(640, h)
	sugg.Visible = #matches > 0
	highlight()
end
cmdBox:GetPropertyChangedSignal("Text"):Connect(function()
	if cmdBox.Text:find("\t") then cmdBox.Text = cmdBox.Text:gsub("\t", "") return end
	suggest()
end)
cmdBox.FocusLost:Connect(function(enter)
	if enter then
		local line = cmdBox.Text
		local typed = line:match("^%s*(%S+)%s*$")
		if typed and not commands[typed:lower()] and matches[selected] then
			complete(matches[selected])
			task.defer(function() cmdBox:CaptureFocus() end)
		else
			cmdBox.Text = ""
			execute(line)
		end
	else
		task.delay(0.2, function() if not cmdBox:IsFocused() then sugg.Visible = false end end)
	end
end)
connect(UIS.InputBegan, function(i)
	if not cmdBox:IsFocused() then return end
	local k = i.KeyCode
	if (k == Enum.KeyCode.Down or k == Enum.KeyCode.Up) and #matches > 0 then
		selected = (selected - 1 + (k == Enum.KeyCode.Down and 1 or -1)) % #matches + 1
		highlight()
	elseif k == Enum.KeyCode.Tab and matches[selected] then
		task.defer(complete, matches[selected])
	elseif k == Enum.KeyCode.Escape then
		sugg.Visible = false
	end
end)
do
	local chips, items = {}, {}
	local function filter(cat)
		for n, b in chips do b.BackgroundTransparency = n == cat and 0.65 or 0.93 end
		for _, it in items do it.button.Visible = cat == "All" or it.category == cat end
		cmdList.CanvasPosition = Vector2.zero
	end
	for i, c in order do
		local b = button(cmdList, "", 0, 0, 212, 58, function()
			if c.args:sub(1, 1) == "<" then complete(c); cmdBox:CaptureFocus() else execute(c.name) end
		end)
		b.LayoutOrder = i
		label(b, c.name, 12, 9, 190, 20, 15, WHITE, Enum.Font.BuilderSansBold)
		label(b, c.desc, 12, 31, 190, 18, 12, MUTED)
		label(b, c.args, 100, 10, 102, 18, 11, MUTED, nil, Enum.TextXAlignment.Right)
		table.insert(items, { button = b, category = c.category })
	end
	for i, cat in { "All", "Movement", "Camera", "Character", "Utility", "Teleport", "World", "Fun" } do
		chips[cat] = button(cp, cat, (i - 1) * 82, 2, 76, 32, function() filter(cat) end)
		chips[cat].TextSize = 12
	end
	filter("All")
end

-- Settings
local customScroll = scroller(pages.Settings, 0, 0, 652, 398, 10)
local sp = box(customScroll, 0, 0, 640, 350, { LayoutOrder = 2 })
local tabs = {}
local function row(name, y, min, max, key, fn)
	label(sp, name, 4, y, 130, 20, 14)
	slider(sp, 140, y, 190, min, max, settings[key], function(v) settings[key] = v; fn() end)
end
row("UI scale", 8, 0.7, 1.3, "scale", function() end)
row("Transparency", 46, 0, 0.7, "transparency", function() applyTheme() end)
row("Background blur", 84, 0, 32, "blur", function() blur.Size = perf.on and 0 or settings.blur end)
row("Glass intensity", 122, 0, 1, "glass", function() applyTheme() end)
-- UI scale is applied on release so the slider doesn't move under the pointer.
connect(UIS.InputEnded, function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then resize() end
end)
label(sp, "Performance mode", 370, 8, 160, 32, 14)
local perfButton = button(sp, "Off", 540, 8, 90, 32, function() perf.set(not perf.on) end)
table.insert(perf.listeners, function() perfButton.Text = perf.on and "On" or "Off" end)
for i, o in { { "Animations", "anims" }, { "Sound effects", "sounds" } } do
	label(sp, o[1], 4, 130 + i * 46, 160, 32, 14)
	button(sp, "On", 240, 130 + i * 46, 90, 32, function(b)
		settings[o[2]] = not settings[o[2]]
		b.Text = settings[o[2]] and "On" or "Off"
	end)
end
-- Custom
local themeButtons = {}
local applyLayout
local textBase = setmetatable({}, { __mode = "k" })
local function isText(o) return o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") end
do
	local xp = box(customScroll, 0, 0, 640, 345, { LayoutOrder = 1 })
	label(xp, "Theme", 4, 0, 200, 22, 15, WHITE, Enum.Font.BuilderSansBold)
	for i, n in THEME_ORDER do
		themeButtons[n] = button(xp, n, (i - 1) % 3 * 214, 28 + math.floor((i - 1) / 3) * 44, 206, 36, function() settings.theme, settings.accent, settings.tint = n, nil, nil; applyTheme() end)
	end
	label(xp, "Position", 4, 122, 200, 22, 15, WHITE, Enum.Font.BuilderSansBold)
	local function choice(name, y, options, get, set)
		label(xp, name, 4, y, 140, 34, 14)
		local bs = {}
		local function mark()
			for i, b in bs do b.BackgroundTransparency = get() == options[i][2] and 0.65 or 0.93 end
		end
		for i, o in options do
			bs[i] = button(xp, o[1], 150 + (i - 1) * 118, y, 110, 34, function() set(o[2]); mark(); applyLayout() end)
		end
		mark()
	end
	choice("Main panel", 150, { { "Left", 0 }, { "Right", 1 } }, function() return settings.side end, function(v) settings.side = v end)
	choice("Taskbar", 190, { { "Bottom", false }, { "Top", true } }, function() return settings.dockTop end, function(v) settings.dockTop = v end)
	choice("Profile card", 230, { { "Right", "Right" }, { "Left", "Left" }, { "Hidden", "Hidden" } }, function() return settings.profile end, function(v) settings.profile = v end)
	label(xp, "Text size", 4, 286, 140, 20, 14)
	local textSlider = slider(xp, 150, 286, 320, 0.9, 1.2, settings.text, function(v)
		settings.text = v
		for o, size in textBase do o.TextSize = math.floor(size * v + 0.5) end
	end)
	label(xp, "Panel size", 4, 322, 140, 20, 14)
	local panelSlider = slider(xp, 150, 322, 320, 0.65, 0.9, settings.panel, function(v) settings.panel = v end)
	connect(UIS.InputEnded, function(i)
		if (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) and applyLayout then applyLayout() end
	end)
	button(xp, "Reset layout", 496, 290, 134, 40, function()
		settings.side, settings.dockTop, settings.profile, settings.panel, settings.text = 0, false, "Right", 0.75, 1
		settings.quick, settings.windows, settings.offset = "Right", "Auto", {}
		panelSlider(0.75)
		textSlider(1)
		for o, size in textBase do o.TextSize = size end
		applyLayout()
		notify("Layout reset")
	end)
end

do
	label(sp, "Minimized windows go to", 4, 268, 300, 20, 14)
	local bs = {}
	local function mark()
		for name, b in bs do b.BackgroundTransparency = settings.chips == name and 0.65 or 0.93 end
	end
	for i, name in { "Bottom right", "Bottom left", "Top right", "Top left" } do
		bs[name] = button(sp, name, (i - 1) * 156 + 4, 296, 148, 34, function()
			settings.chips = name
			mark()
			extra.placeChips()
		end)
	end
	mark()
end

do
	local function section(order, height, title)
		local f = box(customScroll, 0, 0, 640, height, { LayoutOrder = order })
		label(f, title, 4, 0, 400, 22, 16, WHITE, Enum.Font.BuilderSansBold)
		return f
	end
	local function choice(parent, name, y, options, get, set)
		label(parent, name, 4, y, 140, 32, 14)
		local bs = {}
		local function mark()
			for i, b in bs do b.BackgroundTransparency = get() == options[i][2] and 0.6 or 0.93 end
		end
		for i, o in options do
			bs[i] = button(parent, o[1], 150 + (i - 1) * 118, y, 110, 32, function() set(o[2]); mark(); applyLayout(); applyTheme() end)
		end
		mark()
		table.insert(onTheme, mark)
	end

	-- Colours: pick a target, then a swatch or mix your own.
	local colors = section(0, 232, "Colors")
	local target, mix = "accent", { 255, 255, 255 }
	local setters, targetButtons = {}, {}
	local preview = box(colors, 560, 96, 70, 70, { BackgroundColor3 = WHITE, BackgroundTransparency = 0 })
	corner(preview, 16)
	local function paint(c)
		if target == "accent" then settings.accent = c elseif target == "tint" then settings.tint = c else settings.textColor = c or WHITE end
		preview.BackgroundColor3 = c or WHITE
		applyTheme()
	end
	local function pick(name)
		target = name
		for n, b in targetButtons do b.BackgroundTransparency = n == name and 0.6 or 0.93 end
		local c = name == "accent" and colorOf("accent") or name == "tint" and colorOf("tint") or settings.textColor
		mix = { c.R * 255, c.G * 255, c.B * 255 }
		for i, set in setters do set(mix[i]) end
		preview.BackgroundColor3 = c
	end
	for i, t in { { "Accent", "accent" }, { "Glass", "tint" }, { "Text", "text" } } do
		targetButtons[t[2]] = button(colors, t[1], 4 + (i - 1) * 118, 28, 110, 30, function() pick(t[2]) end)
	end
	button(colors, "Reset colors", 496, 28, 134, 30, function()
		settings.accent, settings.tint, settings.textColor = nil, nil, WHITE
		applyTheme()
		pick(target)
	end)
	for i, c in { Color3.fromRGB(255, 255, 255), Color3.fromRGB(10, 132, 255), Color3.fromRGB(94, 92, 230), Color3.fromRGB(191, 90, 242),
		Color3.fromRGB(255, 55, 95), Color3.fromRGB(255, 69, 58), Color3.fromRGB(255, 159, 10), Color3.fromRGB(255, 214, 10),
		Color3.fromRGB(48, 209, 88), Color3.fromRGB(64, 200, 224), Color3.fromRGB(120, 120, 128), Color3.fromRGB(20, 20, 24) } do
		local b = button(colors, "", 4 + (i - 1) * 52, 68, 40, 24, function()
			paint(c)
			pick(target)
		end)
		b.BackgroundColor3, b.BackgroundTransparency = c, 0
	end
	for i, name in { "Red", "Green", "Blue" } do
		local y = 104 + (i - 1) * 34
		label(colors, name, 4, y, 60, 20, 14)
		setters[i] = slider(colors, 72, y, 460, 0, 255, 255, function(v)
			mix[i] = v
			paint(Color3.fromRGB(mix[1], mix[2], mix[3]))
		end)
	end
	pick("accent")

	local frames = section(3, 150, "Frames (drag a frame by its top to move it)")
	choice(frames, "Side panel", 30, { { "Left", "Left" }, { "Right", "Right" }, { "Hidden", "Hidden" } },
	function() return settings.quick end, function(v) settings.quick = v; settings.offset.quick = nil end)
	choice(frames, "Command windows", 70, { { "Auto", "Auto" }, { "Left", "Left" }, { "Right", "Right" } },
	function() return settings.windows end, function(v) settings.windows = v end)
	choice(frames, "Dragging", 110, { { "Unlocked", false }, { "Locked", true } },
	function() return settings.lock end, function(v) settings.lock = v end)

	local style = section(4, 236, "Style")
	local function setShape(radius)
		for _, d in dockHolder:GetDescendants() do
			if d:IsA("UICorner") then
				cornerBase[d] = nil
				d.CornerRadius = radius
			end
		end
	end
	local shape = "Pill"
	choice(style, "Taskbar shape", 30, { { "Pill", "Pill" }, { "Rounded", "Rounded" }, { "Square", "Square" } },
	function() return shape end, function(v)
		shape = v
		setShape(v == "Pill" and UDim.new(1, 0) or UDim.new(0, v == "Rounded" and 14 or 3))
	end)
	for i, o in { { "Corner roundness", "round", 0, 1.8 }, { "Animation speed", "speed", 0.5, 2 }, { "Background darkness", "dim", 0, 0.7 } } do
		local y = 76 + (i - 1) * 32
		label(style, o[1], 4, y, 150, 20, 14)
		slider(style, 160, y, 372, o[3], o[4], settings[o[2]], function(v)
			settings[o[2]] = v
			if o[2] == "round" then applyTheme() end
			if o[2] == "dim" and isOpen then overlay.BackgroundTransparency = 1 - v end
		end)
	end

	-- Two layout presets, kept until you leave the game.
	local saved = {}
	for i = 1, 2 do
		button(style, "Save preset " .. i, 4 + (i - 1) * 316, 180, 150, 34, function()
			saved[i] = table.clone(settings)
			saved[i].offset = table.clone(settings.offset)
			notify("Preset " .. i .. " saved")
		end)
		button(style, "Load preset " .. i, 162 + (i - 1) * 316, 180, 150, 34, function()
			if not saved[i] then notify("Save preset " .. i .. " first."); return end
			for _, key in { "theme", "accent", "tint", "textColor", "side", "dockTop", "profile", "quick", "windows", "chips",
				"panel", "round", "dim", "transparency", "glass", "blur" } do
				settings[key] = saved[i][key]
			end
			settings.offset = table.clone(saved[i].offset)
			applyLayout()
			applyTheme()
			notify("Preset " .. i .. " loaded")
		end, true)
	end
end

-- CommandHub add-ons, all in one.
-- PASTE ALL OF THIS directly ABOVE the "-------- Player" line (before "local pp = pages.Player").
do
local firstNew = #order + 1
local completions

---------------------------------------------------------------- Extra commands
do
	local lastPosition
	local plainTeleport = teleport
	teleport = function(position)
		local _, _, root = parts()
		lastPosition = root.Position
		plainTeleport(position)
	end
	register("Teleport", "back", "", "Return to where you teleported from", function()
		if not lastPosition then error("You haven't teleported yet.", 0) end
		teleport(lastPosition)
		return "Went back"
	end)
	register("Teleport", "points", "", "List saved points", function()
		local names = {}
		for name in waypoints do table.insert(names, name) end
		return #names > 0 and table.concat(names, ", ") or "No saved points"
	end)
	register("Teleport", "delpoint", "<name>", "Delete a saved point", function(a)
		local name = (a[1] or ""):lower()
		if not waypoints[name] then error("No saved point with that name.", 0) end
		waypoints[name] = nil
		return "Deleted " .. name
	end)

	local clickConn
	local function stopClick()
		if clickConn then clickConn:Disconnect(); clickConn = nil end
	end
	toggle("Teleport", "clicktp", "", "Ctrl + click to teleport", function() return clickConn ~= nil end, function()
		stopClick()
		local mouse = player:GetMouse()
		clickConn = UIS.InputBegan:Connect(function(i, processed)
			if processed or i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
			if UIS:IsKeyDown(Enum.KeyCode.LeftControl) and mouse.Target then
				pcall(teleport, mouse.Hit.Position + Vector3.new(0, 3, 0))
			end
		end)
	end, stopClick)

	local sprint, normalSpeed = {}, nil
	local function setRunning(speed)
		local ok, _, hum = pcall(parts)
		if not ok then return end
		if speed then
			normalSpeed = normalSpeed or hum.WalkSpeed
			hum.WalkSpeed = speed
		elseif normalSpeed then
			hum.WalkSpeed, normalSpeed = normalSpeed, nil
		end
	end
	local function stopSprint()
		setRunning(nil)
		for _, c in sprint do c:Disconnect() end
		table.clear(sprint)
	end
	toggle("Movement", "sprint", "[speed]", "Hold Left Shift to run", function() return #sprint > 0 end, function(a)
		local speed = num(a[1], 1, 500, 32)
		stopSprint()
		table.insert(sprint, UIS.InputBegan:Connect(function(i, processed)
			if not processed and i.KeyCode == Enum.KeyCode.LeftShift then setRunning(speed) end
		end))
		table.insert(sprint, UIS.InputEnded:Connect(function(i)
			if i.KeyCode == Enum.KeyCode.LeftShift then setRunning(nil) end
		end))
		table.insert(sprint, player.CharacterAdded:Connect(function() normalSpeed = nil end))
	end, stopSprint)

	local spinner
	local function stopSpin()
		if spinner then spinner:Destroy(); spinner = nil end
	end
	toggle("Fun", "spin", "[speed]", "Spin your character", function() return spinner ~= nil and spinner.Parent ~= nil end, function(a)
		local speed = num(a[1], 1, 50, 10)
		local _, _, root = parts()
		stopSpin()
		spinner = new("BodyAngularVelocity", { AngularVelocity = Vector3.new(0, speed, 0), MaxTorque = Vector3.new(0, 1e7, 0), Parent = root })
	end, stopSpin)

	register("World", "day", "", "Set noon for you", function() backupLight(); Lighting.ClockTime = 12; return "Daytime" end)
	register("World", "night", "", "Set midnight for you", function() backupLight(); Lighting.ClockTime = 0; return "Night" end)
	register("Utility", "rejoin", "", "Rejoin this game", function()
		game:GetService("TeleportService"):Teleport(game.PlaceId, player)
		return "Rejoining"
	end)

	local plainCleanup = extra.cleanup
	function extra.cleanup()
		stopClick(); stopSprint(); stopSpin()
		plainCleanup()
	end
	gui.Destroying:Connect(function() stopClick(); stopSprint(); stopSpin() end)
end

---------------------------------------------------------------- Glossy floor
do
	local saved, added, bloom = {}, nil, nil
	local oldSpecular, oldDiffuse

	local function stopShine()
		if added then added:Disconnect(); added = nil end
		if bloom then bloom:Destroy(); bloom = nil end
		for part, old in saved do
			part.Material, part.Reflectance = old[1], old[2]
		end
		table.clear(saved)
		if oldSpecular then
			Lighting.EnvironmentSpecularScale, Lighting.EnvironmentDiffuseScale = oldSpecular, oldDiffuse
			oldSpecular = nil
		end
	end

	-- A floor here means a wide part lying flat
	local function isFloor(p)
		return p:IsA("BasePart") and not p:IsA("Terrain") and p.Transparency < 0.5
			and p.Size.X >= 12 and p.Size.Z >= 12 and p.CFrame.UpVector.Y > 0.95
	end

	toggle("World", "shine", "[0-1]", "Glossy mirror-like floors", function() return added ~= nil end, function(a)
		local amount = num(a[1], 0, 1, 0.35)
		stopShine()
		local function polish(p)
			if not isFloor(p) then return end
			saved[p] = { p.Material, p.Reflectance }
			p.Material, p.Reflectance = Enum.Material.SmoothPlastic, amount
		end
		for _, d in workspace:GetDescendants() do polish(d) end
		added = workspace.DescendantAdded:Connect(polish)
		oldSpecular, oldDiffuse = Lighting.EnvironmentSpecularScale, Lighting.EnvironmentDiffuseScale
		Lighting.EnvironmentSpecularScale, Lighting.EnvironmentDiffuseScale = 1, 1
		bloom = new("BloomEffect", { Intensity = 0.3, Size = 20, Threshold = 1.6, Parent = Lighting })
	end, stopShine)

	local plainCleanup = extra.cleanup
	function extra.cleanup()
		stopShine()
		plainCleanup()
	end
	gui.Destroying:Connect(stopShine)
end

---------------------------------------------------------------- Max FPS
do
	local hidden, added = {}, nil
	local function hide(d)
		if not d:IsA("Texture") and not d:IsA("Decal") then return end
		local model = d:FindFirstAncestorOfClass("Model")
		if model and model:FindFirstChildOfClass("Humanoid") then return end
		hidden[d] = hidden[d] or d.Transparency
		d.Transparency = 1
	end
	local function stop()
		if added then added:Disconnect(); added = nil end
		for d, t in hidden do d.Transparency = t end
		table.clear(hidden)
		perf.set(false)
	end
	toggle("Utility", "maxfps", "", "Strongest FPS boost", function() return added ~= nil end, function()
		if added then return end
		perf.set(true)
		for _, d in workspace:GetDescendants() do hide(d) end
		added = workspace.DescendantAdded:Connect(hide)
	end, stop)
	local plainCleanup = extra.cleanup
	function extra.cleanup()
		if added then stop() end
		plainCleanup()
	end
	gui.Destroying:Connect(function() if added then stop() end end)
end

---------------------------------------------------------------- Command pack
do
	local function walkSpeed(v) local _, h = parts(); h.WalkSpeed = v end
	local function jumpPower(v) local _, h = parts(); h.UseJumpPower = true; h.JumpPower = v end
	local function gravity(v) workspace.Gravity = v end
	local function fov(v) cam.FieldOfView = v end
	local function zoom(v) player.CameraMinZoomDistance = 0.5; player.CameraMaxZoomDistance = v; player.CameraMinZoomDistance = v end
	local function clock(v) backupLight(); Lighting.ClockTime = v end
	local function fog(v) backupLight(); Lighting.FogEnd = v end
	local function bright(v) backupLight(); Lighting.Brightness = v end
	local function emote(v) local _, h = parts(); h:PlayEmote(v) end
	local function presets(category, what, apply, list)
		for _, p in list do
			local name, value = p[1], p[2]
			register(category, name, "", what .. " " .. tostring(value), function() apply(value); return what .. " " .. tostring(value) end)
		end
	end
	presets("Movement", "Speed", walkSpeed, { { "slow", 8 }, { "normal", 16 }, { "fast", 32 }, { "faster", 60 }, { "turbo", 100 }, { "sonic", 200 } })
	presets("Movement", "Jump", jumpPower, { { "lowjump", 25 }, { "normaljump", 50 }, { "highjump", 100 }, { "superjump", 150 }, { "megajump", 250 } })
	presets("Movement", "Gravity", gravity, { { "moon", 32 }, { "floaty", 60 }, { "mars", 74 }, { "earth", 196 }, { "heavy", 350 } })
	presets("Camera", "FOV", fov, { { "fov50", 50 }, { "fov60", 60 }, { "fov70", 70 }, { "fov80", 80 }, { "fov90", 90 }, { "fov100", 100 }, { "fov110", 110 } })
	presets("Camera", "Zoom", zoom, { { "closecam", 8 }, { "midcam", 20 }, { "farcam", 60 }, { "hugecam", 150 } })
	presets("World", "Time", clock, { { "dawn", 5 }, { "sunrise", 6 }, { "morning", 9 }, { "afternoon", 15 }, { "sunset", 17.8 }, { "dusk", 18.5 }, { "evening", 20 } })
	presets("World", "Fog distance", fog, { { "lightfog", 1000 }, { "thickfog", 200 }, { "heavyfog", 80 } })
	presets("World", "Brightness", bright, { { "dim", 0.5 }, { "bright", 3 }, { "verybright", 5 } })
	presets("Fun", "Emote", emote, { { "dance2", "dance2" }, { "dance3", "dance3" }, { "point", "point" }, { "laugh", "laugh" } })

	-- Screen filters (only you see them)
	local filter
	local function clearFilter() if filter then filter:Destroy(); filter = nil end end
	for _, f in { { "warm", 255, 225, 195 }, { "cool", 200, 220, 255 }, { "redfilter", 255, 160, 160 }, { "greenfilter", 170, 255, 170 },
		{ "bluefilter", 160, 180, 255 }, { "purplefilter", 215, 170, 255 }, { "pinkfilter", 255, 190, 225 }, { "gold", 255, 220, 130 },
		{ "sepia", 255, 220, 175, -0.8 }, { "noir", 255, 255, 255, -1, 0.25 }, { "vivid", 255, 255, 255, 0.5 }, { "faded", 255, 255, 255, -0.4 },
		{ "contrast", 255, 255, 255, 0, 0.3 }, { "soft", 255, 245, 240, -0.1, -0.1 }, { "neon", 255, 255, 255, 1, 0.2 }, { "icy", 190, 240, 255, -0.3 },
		{ "toxic", 190, 255, 120, 0.3 }, { "candy", 255, 200, 240, 0.4 }, { "ocean", 150, 220, 235 }, { "forest", 195, 235, 170 } } do
		register("World", f[1], "", "Screen filter", function()
			clearFilter()
			filter = new("ColorCorrectionEffect", { TintColor = Color3.fromRGB(f[2], f[3], f[4]), Saturation = f[5] or 0, Contrast = f[6] or 0, Parent = Lighting })
			return f[1] .. " filter"
		end)
	end
	register("World", "nofilter", "", "Remove the filter", function() clearFilter(); return "Filter removed" end)

	local effects = {}
	local function clearEffects()
		for _, e in effects do e:Destroy() end
		table.clear(effects)
	end
	for _, e in { { "glow", "BloomEffect", { Intensity = 0.5 } }, { "bigglow", "BloomEffect", { Intensity = 1.2, Size = 40 } },
		{ "sunrays", "SunRaysEffect", { Intensity = 0.2 } }, { "blurry", "BlurEffect", { Size = 8 } },
		{ "cinema", "DepthOfFieldEffect", { FocusDistance = 25, InFocusRadius = 20, FarIntensity = 0.6 } } } do
		register("World", e[1], "", "Screen effect", function()
			if effects[e[1]] then effects[e[1]]:Destroy() end
			effects[e[1]] = new(e[2], e[3])
			effects[e[1]].Parent = Lighting
			return e[1] .. " on"
		end)
	end
	register("World", "noeffects", "", "Remove screen effects", function() clearEffects(); return "Effects removed" end)

	-- Cosmetics on your own character
	local cosmetics = {}
	local function off(name) if cosmetics[name] then cosmetics[name]:Destroy(); cosmetics[name] = nil end end
	for _, c in { { "sparkles", "Sparkles" }, { "fire", "Fire" }, { "smoke", "Smoke" }, { "lamp", "PointLight" }, { "shield", "ForceField" } } do
		local name, class = c[1], c[2]
		toggle("Character", name, "", class .. " on your character",
			function() return cosmetics[name] ~= nil and cosmetics[name].Parent ~= nil end,
			function()
				off(name)
				local model, _, root = parts()
				cosmetics[name] = new(class, { Parent = class == "ForceField" and model or root })
			end, function() off(name) end)
	end

	local painted = {}
	local function unpaint()
		for p, color in painted do p.Color = color end
		table.clear(painted)
	end
	for _, c in { { "red", 255, 60, 60 }, { "orange", 255, 150, 40 }, { "yellow", 255, 220, 40 }, { "green", 60, 200, 90 }, { "cyan", 60, 210, 230 },
		{ "blue", 40, 120, 255 }, { "purple", 160, 80, 240 }, { "pink", 255, 100, 180 }, { "white", 245, 245, 245 }, { "black", 20, 20, 20 } } do
		register("Character", "paint" .. c[1], "", "Paint your body " .. c[1], function()
			local model = parts()
			for _, p in model:GetDescendants() do
				if p:IsA("BasePart") then
					painted[p] = painted[p] or p.Color
					p.Color = Color3.fromRGB(c[2], c[3], c[4])
				end
			end
			return "Painted " .. c[1]
		end)
	end
	register("Character", "unpaint", "", "Restore body colors", function() unpaint(); return "Colors restored" end)

	local function clearAll()
		clearFilter(); clearEffects(); unpaint()
		for name in cosmetics do off(name) end
	end
	local plainCleanup = extra.cleanup
	function extra.cleanup()
		clearAll()
		plainCleanup()
	end
	gui.Destroying:Connect(clearAll)
end

---------------------------------------------------------------- Themes, shader and Cmdr mode
do
	for _, t in { { "Midnight", 18, 22, 48, 140, 170, 255 }, { "Ocean", 12, 70, 95, 90, 220, 235 }, { "Rose", 110, 50, 75, 255, 150, 190 },
		{ "Emerald", 16, 75, 55, 90, 235, 160 }, { "Crimson", 90, 15, 25, 255, 95, 95 }, { "Violet", 55, 30, 100, 190, 140, 255 },
		{ "Sunset", 120, 55, 35, 255, 170, 90 }, { "Gold", 75, 60, 20, 255, 210, 90 },
		{ "Clear Glass", 235, 240, 250, 255, 255, 255 }, { "Aqua", 120, 200, 225, 190, 245, 255 }, { "Lavender", 170, 155, 220, 225, 210, 255 },
		{ "Mint", 140, 210, 185, 200, 255, 230 }, { "Peach", 230, 170, 145, 255, 215, 195 }, { "Sky", 135, 180, 235, 200, 225, 255 } } do
		THEMES[t[1]] = { tint = Color3.fromRGB(t[2], t[3], t[4]), accent = Color3.fromRGB(t[5], t[6], t[7]) }
	end
	register("Utility", "theme", "<name>", "Switch theme", function(a)
		for name in THEMES do
			if name:lower() == table.concat(a, " "):lower() then
				settings.theme, settings.accent, settings.tint = name, nil, nil
				applyTheme()
				return "Theme " .. name
			end
		end
		error("No theme with that name.", 0)
	end)

	-- Glossy shader: every part shines, floors the most
	local saved, made, added = {}, {}, nil
	local oldSpecular, oldDiffuse
	local function polish(p)
		if not p:IsA("BasePart") or p:IsA("Terrain") or p.Transparency >= 0.5 then return end
		local model = p:FindFirstAncestorOfClass("Model")
		if model and model:FindFirstChildOfClass("Humanoid") then return end
		local floor = p.Size.X >= 12 and p.Size.Z >= 12 and p.CFrame.UpVector.Y > 0.95
		saved[p] = saved[p] or { p.Material, p.Reflectance }
		p.Material, p.Reflectance = Enum.Material.SmoothPlastic, floor and 0.45 or 0.15
	end
	local function stopShader()
		if not added then return end
		added:Disconnect(); added = nil
		for p, old in saved do p.Material, p.Reflectance = old[1], old[2] end
		table.clear(saved)
		for _, e in made do e:Destroy() end
		table.clear(made)
		Lighting.EnvironmentSpecularScale, Lighting.EnvironmentDiffuseScale = oldSpecular, oldDiffuse
	end
	toggle("World", "shader", "", "Glossy look on everything", function() return added ~= nil end, function()
		if added then return end
		if toggles.shine.isOn() then toggles.shine.stop() end
		oldSpecular, oldDiffuse = Lighting.EnvironmentSpecularScale, Lighting.EnvironmentDiffuseScale
		Lighting.EnvironmentSpecularScale, Lighting.EnvironmentDiffuseScale = 1, 1
		for _, d in workspace:GetDescendants() do polish(d) end
		added = workspace.DescendantAdded:Connect(polish)
		table.insert(made, new("BloomEffect", { Intensity = 0.4, Size = 24, Threshold = 1.5, Parent = Lighting }))
		table.insert(made, new("SunRaysEffect", { Intensity = 0.12, Parent = Lighting }))
		table.insert(made, new("ColorCorrectionEffect", { Contrast = 0.1, Saturation = 0.15, Parent = Lighting }))
	end, stopShader)

	-- Cmdr mode: just a command bar at the top
	local bar = new("ScreenGui", { Name = "CommandHubCmdr", ResetOnSpawn = false, DisplayOrder = 60, Enabled = false, Parent = playerGui })
	local back = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.new(0.6, 0, 0, 92),
		BackgroundColor3 = Color3.fromRGB(14, 14, 16), BackgroundTransparency = 0.15, Parent = bar })
	corner(back, 12)
	stroke(back, 0.7)
	local input = new("TextBox", { Parent = back, Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -24, 0, 36), BackgroundTransparency = 1,
		Text = "", PlaceholderText = "Jeffy Cmdr: type a command, or 'panel' to go back", PlaceholderColor3 = MUTED, TextColor3 = WHITE,
		TextSize = 17, Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false })
	local hint = label(back, "", 12, 40, 0, 20, 13, MUTED, Enum.Font.Code)
	hint.Size = UDim2.new(1, -24, 0, 20)
	local output = label(back, "", 12, 64, 0, 20, 14, WHITE, Enum.Font.Code)
	output.Size = UDim2.new(1, -24, 0, 20)
	local function setMode(cmdr)
		bar.Enabled, gui.Enabled = cmdr, not cmdr
		blur.Size = (cmdr or perf.on or not overlayShown()) and 0 or settings.blur
		if cmdr then task.defer(function() input:CaptureFocus() end) end
	end
	register("Utility", "cmdr", "", "Command bar mode (or press ;)", function() setMode(true); return "Cmdr mode" end)
	register("Utility", "panel", "", "Back to panel mode", function() setMode(false); return "Panel mode" end)
	input:GetPropertyChangedSignal("Text"):Connect(function()
		local word = input.Text:lower():match("^%s*(%S*)")
		local names = {}
		for _, c in order do
			if word ~= "" and #names < 6 and c.name:sub(1, #word) == word then table.insert(names, (c.name .. " " .. c.args)) end
		end
		local found = completions and completions(input.Text) or {}
		if found[1] then
			names = {}
			for i = 1, math.min(#found, 6) do names[i] = found[i].name end
		end
		hint.Text = table.concat(names, "   ")
		if input.Text:find("\t") then
			local clean = input.Text:gsub("\t", "")
			local first = completions(clean)[1]
			input.Text = first and first.line or clean
			task.defer(function() input.CursorPosition = #input.Text + 1 end)
		end
	end)
	input.FocusLost:Connect(function(enter)
		if not enter then return end
		local line = input.Text
		input.Text = ""
		execute(line)
		local newest
		for _, l in logList:GetChildren() do
			if l:IsA("TextLabel") and (not newest or l.LayoutOrder > newest.LayoutOrder) then newest = l end
		end
		output.Text = newest and newest.Text or ""
		if bar.Enabled then task.defer(function() input:CaptureFocus() end) end
	end)
	connect(UIS.InputBegan, function(i, processed)
		if not processed and i.KeyCode == Enum.KeyCode.Semicolon then setMode(not bar.Enabled) end
	end)
	local plainCleanup = extra.cleanup
	function extra.cleanup()
		stopShader()
		plainCleanup()
	end
	gui.Destroying:Connect(function() stopShader(); bar:Destroy() end)
end

---------------------------------------------------------------- Moderation and troll commands
do
	local function add(category, name, server, desc)
		register(category, name, server == "unban" and "<userid>" or "<player|all>", desc, function(a)
			local remote = game:GetService("ReplicatedStorage"):FindFirstChild("CommandHubAdmin")
			if not remote then error("Add CommandHubAdmin.server.lua to ServerScriptService.", 0) end
			if not a[1] then error("Type a player name or all, like: " .. name .. " all", 0) end
			return remote:InvokeServer(server, a[1])
		end)
	end
	for _, c in { { "kick" }, { "ban" }, { "unban" }, { "mute" }, { "unmute" }, { "bring" }, { "pfreeze", "freeze" }, { "punfreeze", "unfreeze" }, { "prespawn", "respawn" } } do
		add("Moderation", c[1], c[2] or c[1], "Moderate a player")
	end
	for _, c in { { "kill" }, { "fling" }, { "launch" }, { "trip" }, { "twirl" }, { "explode" }, { "giant" }, { "tiny" },
		{ "psit", "sit" }, { "pslow", "slow" }, { "pfast", "fast" }, { "pnormal", "normal" } } do
		add("Troll", c[1], c[2] or c[1], "Troll a player")
	end
end

---------------------------------------------------------------- Admins and nametags
do
	local function add(name, args, desc, needs)
		register("Admin", name, args, desc, function(a)
			local remote = game:GetService("ReplicatedStorage"):FindFirstChild("CommandHubAdmin")
			if not remote then error("Add CommandHubAdmin.server.lua to ServerScriptService.", 0) end
			if #a < needs then error("Use: " .. name .. " " .. args, 0) end
			return remote:InvokeServer(name, a[1] or "", table.concat(a, " ", 2))
		end)
	end
	add("addadmin", "<username>", "Give someone admin", 1)
	add("removeadmin", "<username>", "Take admin away", 1)
	add("admins", "", "List the admins", 0)
	add("addmod", "<username>", "Give someone moderator", 1)
	add("removemod", "<username>", "Take moderator away", 1)
	add("nametags", "<on|off>", "Show nametags", 1)
	add("tag", "<player> <text>", "Set a nametag title", 2)
	add("untag", "<player>", "Reset a nametag title", 1)
end

---------------------------------------------------------------- Roles tab
do
	local page = pages.Roles
	local COLORS = { { 255, 255, 255 }, { 255, 80, 80 }, { 255, 160, 50 }, { 255, 215, 70 }, { 80, 220, 120 }, { 80, 190, 255 }, { 165, 120, 255 }, { 255, 120, 190 } }
	local selected, color, data = nil, COLORS[1], { roles = {}, members = {} }
	local left, right = card(page, 0, 0, 312, 398), card(page, 322, 0, 330, 398)
	label(left, "1. Pick or create a role", 14, 8, 200, 22, 16, WHITE, Enum.Font.BuilderSansBold)
	local roleList = scroller(left, 8, 34, 296, 170, 4)
	local input = new("TextBox", { Parent = card(left, 10, 210, 292, 32), Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(272, 32),
		BackgroundTransparency = 1, Text = "", PlaceholderText = "Role name", PlaceholderColor3 = MUTED, TextColor3 = WHITE,
		TextSize = 14, Font = Enum.Font.BuilderSans, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false })
	label(right, "2. Give it to a player", 14, 8, 300, 22, 16, WHITE, Enum.Font.BuilderSansBold)
	local picked = label(right, "", 14, 32, 302, 18, 13, MUTED)
	local playerList = scroller(right, 8, 54, 314, 336, 4)
	local render

	local function send(action, info)
		local remote = game:GetService("ReplicatedStorage"):FindFirstChild("CommandHubAdmin")
		if not remote then notify("Add the admin server script first."); return end
		local result, message = remote:InvokeServer("roles", action, info)
		if type(result) == "table" then data = result
		else
			if message then notify(message) end
			if action ~= "get" then
				local fresh = remote:InvokeServer("roles", "get")
				if type(fresh) == "table" then data = fresh end
			end
		end
		render()
	end

	function render()
		clearList(roleList); clearList(playerList)
		if not (selected and data.roles[selected]) then selected = next(data.roles) end
		picked.Text = selected and ("Selected role: " .. selected) or "Create a role first"
		local n = 0
		for name, role in data.roles do
			n += 1
			local b = button(roleList, name .. (role.admin and "  (admin)" or ""), 0, 0, 280, 30, function() selected = name; render() end)
			b.TextColor3 = Color3.fromRGB(role.color[1], role.color[2], role.color[3])
			b.BackgroundTransparency = name == selected and 0.6 or 0.9
		end
		if n == 0 then label(roleList, "No roles yet. Name one and press Create.", 0, 0, 280, 28, 13, MUTED) end
		for i, p in Players:GetPlayers() do
			local r = card(playerList, 0, 0, 298, 44)
			label(r, p.DisplayName .. (p == player and " (you)" or ""), 10, 4, 150, 18, 14)
			label(r, data.members[tostring(p.UserId)] or "No role", 10, 23, 150, 16, 12, MUTED)
			button(r, "Give", 166, 7, 60, 30, function()
				if not selected then notify("Create a role first."); return end
				send("give", { role = selected, id = p.UserId })
			end, true)
			button(r, "Take", 232, 7, 60, 30, function()
				send("take", { role = data.members[tostring(p.UserId)], id = p.UserId })
			end)
		end
	end

	for i, c in COLORS do
		local b = button(left, "", 10 + (i - 1) * 37, 250, 30, 24, function() color = c; input.TextColor3 = Color3.fromRGB(c[1], c[2], c[3]) end)
		b.BackgroundColor3, b.BackgroundTransparency = Color3.fromRGB(c[1], c[2], c[3]), 0
	end
	button(left, "Create", 10, 282, 143, 32, function() local name = input.Text:match("^%s*(.-)%s*$")
		if name == "" then notify("Type a role name first."); return end
		selected = name
		send("create", { name = name, color = color })
		input.Text = "" end, true)
	button(left, "Rename", 159, 282, 143, 32, function() send("rename", { role = selected, name = input.Text }); end)
	button(left, "Set color", 10, 320, 143, 32, function() send("color", { role = selected, color = color }) end)
	button(left, "Delete", 159, 320, 143, 32, function() send("delete", { role = selected }) end)
	button(left, "Toggle admin powers", 10, 358, 292, 30, function() send("power", { role = selected }) end)

	local function refresh() if page.Visible then task.defer(send, "get") end end
	connect(Players.PlayerAdded, refresh)
	connect(Players.PlayerRemoving, refresh)
	page:GetPropertyChangedSignal("Visible"):Connect(function()
		if page.Visible then task.spawn(send, "get") end
	end)
end

---------------------------------------------------------------- Announcements and party
do
	local function send(action, text, extra)
		local remote = game:GetService("ReplicatedStorage"):FindFirstChild("CommandHubAdmin")
		if not remote then error("Add CommandHubAdmin.server.lua to ServerScriptService.", 0) end
		return remote:InvokeServer(action, text, extra)
	end
	register("Admin", "announce", "<global|local> <message> [seconds]", "Announce on screen", function(a)
		local words = table.clone(a)
		local scope = (words[1] or ""):lower()
		if scope == "global" or scope == "local" then table.remove(words, 1) else scope = "local" end
		local seconds = #words > 1 and tonumber(words[#words])
		if seconds then table.remove(words) end
		return send("announce", table.concat(words, " "), { scope = scope, seconds = seconds or nil })
	end)
	register("Admin", "party", "<player>", "Private server for you two", function(a)
		if not a[1] then error("Type a player name.", 0) end
		return send("party", a[1])
	end)

	local page = pages.Announce
	local box1 = card(page, 0, 0, 652, 190)
	label(box1, "New announcement", 16, 10, 300, 22, 16, WHITE, Enum.Font.BuilderSansBold)
	local input = new("TextBox", { Parent = card(box1, 14, 40, 624, 94), Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(600, 78),
		BackgroundTransparency = 1, Text = "", PlaceholderText = "Write a message for everyone in this server", PlaceholderColor3 = MUTED,
		TextColor3 = WHITE, TextSize = 15, Font = Enum.Font.BuilderSans, TextWrapped = true, ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
	local scope = "local"
	button(box1, "This server", 14, 144, 140, 34, function(b)
		scope = scope == "local" and "global" or "local"
		b.Text = scope == "local" and "This server" or "All servers"
	end)
	local secs = new("TextBox", { Parent = card(box1, 162, 144, 120, 34), Size = UDim2.fromOffset(120, 34), BackgroundTransparency = 1,
		Text = "", PlaceholderText = "Seconds", PlaceholderColor3 = MUTED, TextColor3 = WHITE, TextSize = 14, Font = Enum.Font.BuilderSans })
	button(box1, "Send", 290, 144, 348, 34, function()
		if not input.Text:match("%S") then return end
		execute("announce " .. scope .. " " .. input.Text:gsub("\n", " ") .. " " .. tostring(tonumber(secs.Text) or 7))
		input.Text = ""
	end, true)
	local box2 = card(page, 0, 202, 652, 196)
	label(box2, "Private party: pick a player", 16, 10, 400, 22, 16, WHITE, Enum.Font.BuilderSansBold)
	local list = scroller(box2, 10, 38, 632, 150, 4)
	local function render()
		clearList(list)
		for _, p in Players:GetPlayers() do
			if p ~= player then button(list, "Party with " .. p.DisplayName, 0, 0, 614, 32, function() execute("party " .. p.Name) end) end
		end
	end
	connect(Players.PlayerAdded, render)
	connect(Players.PlayerRemoving, function() task.defer(render) end)
	render()
end

---------------------------------------------------------------- Role commands and name suggestions
do
	local roleNames = {}
	local function fetchRoles()
		local remote = game:GetService("ReplicatedStorage"):FindFirstChild("CommandHubAdmin")
		local data = remote and remote:InvokeServer("roles", "get")
		if type(data) == "table" then
			table.clear(roleNames)
			for name in data.roles do table.insert(roleNames, name) end
		end
	end
	task.spawn(fetchRoles)
	cmdBox.Focused:Connect(function() task.spawn(fetchRoles) end)
	local function send(action, who, extra)
		local remote = game:GetService("ReplicatedStorage"):FindFirstChild("CommandHubAdmin")
		if not remote then error("Add CommandHubAdmin.server.lua to ServerScriptService.", 0) end
		return remote:InvokeServer(action, who, extra)
	end
	register("Admin", "addrole", "<role> <user>", "Give a player a role", function(a)
		if #a < 2 then error("Use: addrole <role> <user>", 0) end
		return send("giverole", a[#a], table.concat(a, " ", 1, #a - 1))
	end)
	register("Admin", "takerole", "<user>", "Remove a player's role", function(a)
		if not a[1] then error("Use: takerole <user>", 0) end
		return send("takerole", a[1])
	end)

	completions = function(text)
		local words = string.split(text, " ")
		local cmd = #words > 1 and commands[words[1]:lower()]
		if not cmd then return {} end
		local slot, typed = #words - 1, words[#words]:lower()
		local spec = string.split(cmd.args, " ")[slot] or ""
		if cmd.name == "addrole" and slot > 1 then spec = "<user>" end
		local choices = {}
		if spec:find("role") then
			choices = table.clone(roleNames)
		elseif spec:find("global") then
			choices = { "global", "local" }
		elseif spec:find("player") or spec:find("user") or cmd.name == "friend" then
			for _, p in Players:GetPlayers() do table.insert(choices, p.Name) end
			if spec:find("all") then table.insert(choices, "all") end
		end
		local head = table.concat(words, " ", 1, #words - 1) .. " "
		local list = {}
		for _, choice in choices do
			if choice:lower():sub(1, #typed) == typed and choice:lower() ~= typed then
				table.insert(list, { line = head .. choice .. " ", name = choice })
			end
		end
		return list
	end

	local function use(line)
		cmdBox.Text = line
		cmdBox:CaptureFocus()
		task.defer(function() cmdBox.CursorPosition = #cmdBox.Text + 1 end)
	end
	cmdBox:GetPropertyChangedSignal("Text"):Connect(function()
		task.defer(function()
			local list = completions(cmdBox.Text)
			if #list == 0 then return end
			clearList(suggList)
			table.clear(rows); table.clear(matches)
			for i, item in list do
				local p = Players:FindFirstChild(item.name)
				local shown = p and (p.DisplayName .. "  @" .. p.Name) or item.name
				local b = button(suggList, "  " .. shown, 0, 0, 624, 32, function() use(item.line) end, true)
				b.TextXAlignment, b.LayoutOrder = Enum.TextXAlignment.Left, i
			end
			local h = math.min(#list, 5) * 34 + 4
			sugg.Size, suggList.Size = UDim2.fromOffset(652, h + 10), UDim2.fromOffset(640, h)
			sugg.Visible = true
		end)
	end)
	connect(UIS.InputBegan, function(i)
		if i.KeyCode == Enum.KeyCode.Tab and cmdBox:IsFocused() then
			local list = completions((cmdBox.Text:gsub("\t", "")))
			if list[1] then task.defer(use, list[1].line) end
		end
	end)
end

---------------------------------------------------------------- Cards for the new commands
do
	local added = {}
	for i = firstNew, #order do
		local c = order[i]
		local b = button(cmdList, "", 0, 0, 212, 58, function()
			if c.args:sub(1, 1) == "<" then complete(c); cmdBox:CaptureFocus() else execute(c.name) end
		end)
		b.LayoutOrder = i
		label(b, c.name, 12, 9, 190, 20, 15, WHITE, Enum.Font.BuilderSansBold)
		label(b, c.desc, 12, 31, 190, 18, 12, MUTED)
		label(b, c.args, 100, 10, 102, 18, 11, MUTED, nil, Enum.TextXAlignment.Right)
		added[b] = c.category
	end
	-- make the category chips filter these cards too
	for _, chip in cp:GetChildren() do
		if chip:IsA("TextButton") then
			chip.Activated:Connect(function()
				for b, category in added do b.Visible = chip.Text == "All" or chip.Text == category end
			end)
		end
	end
end

---------------------------------------------------------------- Settings tabs

-- Commands that run every time you join. Example: { "speed 30", "infjump" }
local AUTO = {}

do
	-- Grab the old settings sections before rebuilding the page
	local old = {}
	for _, c in customScroll:GetChildren() do
		if c:IsA("Frame") then old[c.LayoutOrder] = c end
	end
	local colors, theme, general, frames, style = old[0], old[1], old[2], old[3], old[4]

	local views, chips = {}, {}
	local current = "Theme"
	local function open(name)
		current = name
		for n, v in views do v.Visible = n == name end
		for n, b in chips do b.BackgroundTransparency = n == name and 0.6 or 0.93 end
	end

	local bar = box(pages.Settings, 0, 0, 652, 46, { BackgroundColor3 = WHITE, BackgroundTransparency = 0.93 })
	corner(bar, 16)
	stroke(bar, 0.8)
	for i, name in { "Theme", "Layout", "Effects", "Player", "Auto Run" } do
		views[name] = scroller(pages.Settings, 0, 54, 652, 344, 10)
		chips[name] = button(bar, name, 7 + (i - 1) * 128, 7, 122, 32, function() open(name) end)
	end
	table.insert(onTheme, function() open(current) end)

	-- A framed card with a title, like the Home tiles
	local order = 0
	local function frame(view, title, height)
		order += 1
		local c = card(views[view], 0, 0, 640, height + 40)
		c.LayoutOrder = order
		label(c, title, 14, 10, 500, 22, 16, WHITE, Enum.Font.BuilderSansBold)
		return box(c, 0, 38, 640, height)
	end
	-- Move the controls between y0 and y1 of an old section into a framed card
	local function move(view, title, source, y0, y1)
		local body = frame(view, title, y1 - y0)
		for _, child in source:GetChildren() do
			if not child:IsA("GuiObject") then continue end
			local p = child.Position
			if p.Y.Offset >= y0 and p.Y.Offset < y1 then
				child.Position = UDim2.fromOffset(p.X.Offset + 4, p.Y.Offset - y0)
				child.Parent = body
			end
		end
	end

	move("Theme", "Themes", theme, 28, 112)
	move("Theme", "Colors", colors, 28, 206)
	move("Layout", "Position", theme, 150, 270)
	move("Layout", "Sizes", theme, 280, 340)
	move("Layout", "Frames (drag a frame by its top)", frames, 30, 146)
	move("Layout", "Minimized windows", general, 296, 336)
	move("Effects", "Glass and blur", general, 0, 150)
	move("Effects", "Animation and sound", general, 170, 260)
	move("Effects", "Style", style, 30, 170)
	move("Effects", "Layout presets", style, 180, 220)
	customScroll:Destroy()

	---------------------------------------------------------------- Player settings
	local mine, keep = {}, true
	local function apply(name, value)
		local ok, err = pcall(commands[name].fn, { tostring(value) })
		if not ok then notify(tostring(err)) end
	end
	local sliders = {}
	local function stat(body, y, text, name, min, max, default)
		label(body, text, 18, y, 130, 20, 14)
		local value = label(body, tostring(default), 560, y, 60, 20, 14, WHITE, Enum.Font.BuilderSansBold, Enum.TextXAlignment.Right)
		local set = slider(body, 160, y, 380, min, max, default, function(v)
			v = math.floor(v + 0.5)
			value.Text = tostring(v)
			mine[name] = v
			apply(name, v)
		end)
		table.insert(sliders, function() set(default); value.Text = tostring(default) end)
	end

	local move1 = frame("Player", "Movement", 140)
	stat(move1, 6, "Walk speed", "speed", 0, 200, 16)
	stat(move1, 40, "Jump power", "jump", 0, 300, 50)
	stat(move1, 74, "Hip height", "hipheight", 0, 20, 2)
	stat(move1, 108, "Gravity", "gravity", 0, 400, 196)
	local view = frame("Player", "Camera", 36)
	stat(view, 6, "Field of view", "fov", 40, 120, 70)

	local after = frame("Player", "After respawn", 46)
	button(after, "Keep my values: On", 18, 2, 290, 34, function(b)
		keep = not keep
		b.Text = "Keep my values: " .. (keep and "On" or "Off")
	end)
	button(after, "Reset to defaults", 332, 2, 290, 34, function()
		table.clear(mine)
		for _, fn in sliders do fn() end
		execute("reset")
	end, true)

	---------------------------------------------------------------- Auto run
	local autoOn = true
	local remote, loaded = nil, false
	local function saveAuto()
		if loaded then task.spawn(pcall, remote.InvokeServer, remote, "save", { list = AUTO, on = autoOn }) end
	end
	local function runAll()
		for _, line in AUTO do
			local name = line:match("^%s*(%S+)")
			local t = name and toggles[name:lower()]
			-- don't switch off a toggle that is already on
			if not (t and t.isOn()) then execute(line) end
		end
	end

	local add = frame("Auto Run", "Add a command", 46)
	local input = new("TextBox", { Parent = card(add, 14, 2, 480, 34), Position = UDim2.fromOffset(12, 0), Size = UDim2.fromOffset(456, 34),
		BackgroundTransparency = 1, Text = "", PlaceholderText = "Example: speed 30", PlaceholderColor3 = MUTED, TextColor3 = WHITE,
		TextSize = 14, Font = Enum.Font.BuilderSans, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false })

	local listBody = frame("Auto Run", "Script list", 130)
	local list = scroller(listBody, 12, 0, 620, 124, 4)
	local function render()
		clearList(list)
		if #AUTO == 0 then label(list, "Nothing yet. Add a command above.", 0, 0, 500, 28, 14, MUTED) end
		for i, line in AUTO do
			local r = card(list, 0, 0, 600, 34)
			r.LayoutOrder = i
			label(r, i .. ".  " .. line, 12, 7, 470, 20, 14)
			button(r, "Remove", 508, 4, 86, 26, function() table.remove(AUTO, i); render(); saveAuto() end)
		end
	end
	button(add, "Add", 504, 2, 122, 34, function()
		local line = input.Text:match("^%s*(.-)%s*$")
		local name = (line:match("^%S+") or ""):lower()
		if not commands[name] then notify("Unknown command."); return end
		if name == "respawn" or name == "rejoin" then notify("That command would loop forever."); return end
		table.insert(AUTO, line)
		input.Text = ""
		render()
		saveAuto()
	end, true)
	render()

	local controls = frame("Auto Run", "Auto execute", 46)
	local autoButton = button(controls, "Auto execute: On", 18, 2, 290, 34, function(b)
		autoOn = not autoOn
		b.Text = "Auto execute: " .. (autoOn and "On" or "Off")
		saveAuto()
	end)
	button(controls, "Run now", 332, 2, 290, 34, runAll, true)

	local function onSpawn(character)
		if not (character:WaitForChild("Humanoid", 10) and character:WaitForChild("HumanoidRootPart", 10)) then return end
		task.wait(0.8)
		if player.Character ~= character then return end
		if keep then
			for name, value in mine do apply(name, value) end
		end
		if autoOn then runAll() end
	end
	connect(player.CharacterAdded, onSpawn)
	task.spawn(function()
		remote = game:GetService("ReplicatedStorage"):WaitForChild("CommandHubSave", 5)
		if remote then
			local ok, data = pcall(remote.InvokeServer, remote, "load")
			if ok and data then
				loaded = true
				if data.list then
					AUTO, autoOn = data.list, data.on
					autoButton.Text = "Auto execute: " .. (autoOn and "On" or "Off")
					render()
				end
			end
		end
		if not loaded then notify("Auto execute list won't be saved this session.") end
		task.wait(1)
		if player.Character then onSpawn(player.Character) end
	end)

	local more = frame("Theme", "More themes", 220)
	for i, n in { "Midnight", "Ocean", "Rose", "Emerald", "Crimson", "Violet", "Sunset", "Gold", "Clear Glass", "Aqua", "Lavender", "Mint", "Peach", "Sky" } do
		themeButtons[n] = button(more, n, 8 + (i - 1) % 3 * 212, math.floor((i - 1) / 3) * 44, 204, 36, function()
			settings.theme, settings.accent, settings.tint = n, nil, nil
			applyTheme()
		end)
	end

	local mode = frame("Theme", "Mode", 40)
	mode.Parent.LayoutOrder = 0
	button(mode, "Panel", 14, 2, 300, 32, function() execute("panel") end, true)
	button(mode, "Cmdr (press ; to return)", 324, 2, 300, 32, function() execute("cmdr") end)

	open("Theme")
end

end

-- Player
local pp = pages.Player
local pc = card(pp, 0, 0, 220, 398)
avatar(pc, 35, 40, 150)
label(pc, player.DisplayName, 10, 214, 200, 26, 21, WHITE, Enum.Font.BuilderSansBold, Enum.TextXAlignment.Center)
label(pc, "@" .. player.Name, 10, 244, 200, 20, 14, MUTED, nil, Enum.TextXAlignment.Center)
label(pc, "ID " .. player.UserId, 10, 268, 200, 20, 14, MUTED, nil, Enum.TextXAlignment.Center)
local pPos = stat(pp, "Position", 234, 0, 418)
local pSpeed, pJP = stat(pp, "WalkSpeed", 234, 86, 202), stat(pp, "JumpPower", 450, 86, 202)
local pJH, pFov = stat(pp, "JumpHeight", 234, 172, 202), stat(pp, "Field of view", 450, 172, 202)
button(pp, "Respawn", 234, 262, 202, 40, function() execute("respawn") end)
button(pp, "Reset to defaults", 450, 262, 202, 40, function() execute("reset") end, true)

---------------------------------------------------------------- Players tab
-- Works for you in Studio, in a game you own, or if your UserId is listed here.
local ADMINS = {}
local isAdmin = HUB_ADMIN or RunService:IsStudio() or table.find(ADMINS, player.UserId) ~= nil
	or (game.CreatorType == Enum.CreatorType.User and game.CreatorId == player.UserId)
local espTick = function() end
do
	local lp = pages.Players
	if not isAdmin then
		label(lp, "Player tools are only available to the game's owner and admins.", 0, 0, 652, 30, 16, MUTED)
	else
		local espFolder = new("Folder", { Name = "CommandHubESP", Parent = workspace })
		local esp, spectating = {}, nil
		local copyBox = new("TextBox", { Parent = card(lp, 0, 0, 652, 38), Position = UDim2.fromOffset(12, 0), Size = UDim2.fromOffset(628, 38),
			BackgroundTransparency = 1, Text = "", PlaceholderText = "Press Copy on a player, then Ctrl+C", PlaceholderColor3 = MUTED,
			TextColor3 = WHITE, TextSize = 15, Font = Enum.Font.BuilderSans, TextXAlignment = Enum.TextXAlignment.Left,
			ClearTextOnFocus = false, TextEditable = false })
		local list = scroller(lp, 0, 48, 652, 350)
		local render

		local function removeEsp(p)
			local e = esp[p]
			if e then e.highlight:Destroy(); e.tag:Destroy(); esp[p] = nil end
		end
		local function addEsp(p)
			local hl = new("Highlight", { FillTransparency = 0.85, FillColor = WHITE, OutlineColor = WHITE,
				DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Parent = espFolder })
			local tag = new("BillboardGui", { Size = UDim2.fromOffset(180, 22), StudsOffset = Vector3.new(0, 3.5, 0), AlwaysOnTop = true, Parent = espFolder })
			local text = label(tag, p.DisplayName, 0, 0, 180, 22, 14, WHITE, Enum.Font.BuilderSansBold, Enum.TextXAlignment.Center)
			text.TextStrokeTransparency = 0.3
			esp[p] = { highlight = hl, tag = tag, text = text }
		end
		local function stopSpectate()
			spectating = nil
			local c = player.Character
			local hum = c and c:FindFirstChildOfClass("Humanoid")
			if hum then cam.CameraSubject = hum end
		end

		function render()
			clearList(list)
			local n = 0
			for _, p in Players:GetPlayers() do
				if p == player then continue end
				n += 1
				local row = card(list, 0, 0, 636, 52)
				row.LayoutOrder = n
				local img = new("ImageLabel", { Parent = row, Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(36, 36), BackgroundTransparency = 0.9,
					Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(math.max(p.UserId, 1)) })
				corner(img, 18)
				label(row, p.DisplayName, 54, 7, 190, 20, 15, WHITE, Enum.Font.BuilderSansMedium)
				label(row, "@" .. p.Name, 54, 28, 190, 16, 12, MUTED)
				button(row, "Go to", 256, 9, 80, 34, function()
					local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
					if not root then notify("That player has no character right now."); return end
					local ok, err = pcall(teleport, (root.CFrame * CFrame.new(0, 0, 5)).Position)
					notify(ok and "Teleported to " .. p.DisplayName or tostring(err))
				end)
				button(row, spectating == p and "Stop" or "Spectate", 344, 9, 100, 34, function()
					if spectating == p then
						stopSpectate()
					else
						local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
						if not hum then notify("That player has no character right now."); return end
						spectating = p
						cam.CameraSubject = hum
					end
					render()
				end, spectating == p)
				button(row, esp[p] and "ESP on" or "ESP", 452, 9, 80, 34, function()
					if esp[p] then removeEsp(p) else addEsp(p) end
					render()
				end, esp[p] ~= nil)
				button(row, "Copy", 540, 9, 86, 34, function()
					copyBox.Text = p.Name
					copyBox:CaptureFocus()
					copyBox.SelectionStart, copyBox.CursorPosition = 1, #p.Name + 1
					notify("Name selected. Press Ctrl+C.")
				end)
			end
			if n == 0 then label(list, "No other players in this server yet.", 0, 0, 500, 30, 15, MUTED) end
		end

		function espTick()
			for p, e in esp do
				local c = p.Character
				local root = c and c:FindFirstChild("HumanoidRootPart")
				e.highlight.Adornee, e.tag.Adornee = c, root
				if root then
					local d = (root.Position - cam.CFrame.Position).Magnitude
					e.text.Text = ("%s  %.0f studs"):format(p.DisplayName, d)
				end
			end
			if spectating then
				local hum = spectating.Character and spectating.Character:FindFirstChildOfClass("Humanoid")
				if hum and cam.CameraSubject ~= hum then cam.CameraSubject = hum end
			end
		end

		connect(Players.PlayerAdded, function() render() end)
		connect(Players.PlayerRemoving, function(p)
			removeEsp(p)
			if spectating == p then stopSpectate() end
			task.defer(render)
		end)
		connect(player.CharacterAdded, function() spectating = nil; render() end)
		gui.Destroying:Connect(function() stopSpectate(); espFolder:Destroy() end)
		render()
	end
end

---------------------------------------------------------------- Dock
dockHolder, dock = glass(stage, 368, 44, 22)
dockHolder.AnchorPoint = Vector2.new(0.5, 1)
dockHolder.Position = UDim2.new(0.5, 0, 1, -12)
for _, d in dockHolder:GetDescendants() do
	if d:IsA("UICorner") then d.CornerRadius = UDim.new(1, 0) end
end
logo(dock, 7, 5, 34)
local droplet = box(dock, 46, 4, 36, 36, { BackgroundColor3 = WHITE, BackgroundTransparency = 1 })
new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = droplet })
local activeTab = "Home"
local function withOffset(pos, key)
	local o = settings.offset[key]
	return o and UDim2.new(pos.X.Scale, pos.X.Offset + o.X, pos.Y.Scale, pos.Y.Offset + o.Y) or pos
end
local function mainPos(off)
	local side = settings.side
	local pos = UDim2.new(side, (side == 0 and 1 or -1) * (off or 12), 0, 64)
	return off and pos or withOffset(pos, "main")
end
local function profilePos(off)
	local side = settings.profile == "Left" and 0 or 1
	local pos = UDim2.new(side, (side == 0 and 1 or -1) * (off or 12), 1, -12)
	return off and pos or withOffset(pos, "profile")
end
local quickHolder, quickSurface = glass(stage, 180, 272, 18)
local function quickPos(off)
	local side = settings.quick == "Left" and 0 or 1
	-- Sit beside the main panel when both are on the same side.
	local beside = (side == settings.side) and (700 * settings.panel + 20) or 12
	local pos = UDim2.new(side, (side == 0 and 1 or -1) * (off or beside), 0, 64)
	return off and pos or withOffset(pos, "quick")
end
local quickButtons = {}
label(quickSurface, "Toggles", 14, 8, 150, 22, 16, WHITE, Enum.Font.BuilderSansBold)
for i, name in { "fly", "noclip", "infjump", "freeze", "fullbright", "performance" } do
	quickButtons[name] = button(quickSurface, name, 10, 38 + (i - 1) * 38, 160, 32, function() execute(name) end)
end
local function draggable(holder, surface, key, w, h, position)
	local header = new("TextButton", { Parent = surface, Text = "", BackgroundTransparency = 1, Size = UDim2.fromOffset(w, h) })
	header.InputBegan:Connect(function(i)
		if settings.lock or (i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch) then return end
		local from, start = i.Position, settings.offset[key] or Vector3.zero
		dragging = function(at)
			settings.offset[key] = start + (at - from) / stageScale.Scale
			holder.Position = position()
		end
	end)
end
draggable(mainHolder, main, "main", 560, 56, mainPos)
draggable(profileHolder, profile, "profile", 240, 56, profilePos)
draggable(quickHolder, quickSurface, "quick", 180, 34, quickPos)
function applyLayout()
	if extra.placeChips then extra.placeChips() end
	mainScale.Scale = settings.panel
	mainHolder.AnchorPoint = Vector2.new(settings.side, 0)
	profileHolder.AnchorPoint = Vector2.new(settings.profile == "Left" and 0 or 1, 1)
	dockHolder.AnchorPoint = Vector2.new(0.5, settings.dockTop and 0 or 1)
	dockHolder.Position = settings.dockTop and UDim2.new(0.5, 0, 0, 12) or UDim2.new(0.5, 0, 1, -12)
	toast.Position = UDim2.new(1, -12, 1, -170)
	quickHolder.AnchorPoint = Vector2.new(settings.quick == "Left" and 0 or 1, 0)
	if isOpen then
		mainHolder.Position, profileHolder.Position = mainPos(), profilePos()
		profileHolder.Visible = settings.profile ~= "Hidden"
		quickHolder.Position, quickHolder.Visible = quickPos(), settings.quick ~= "Hidden"
	end
end
local function shape(p, list, x, y, w, h, r, rot)
	local f = box(p, x, y, w, h, { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BackgroundTransparency = 0, Rotation = rot or 0 })
	corner(f, r or 2)
	table.insert(list, f)
	return f
end
local icons = {
	Roles = function(p, l)
		shape(p, l, 15, 11, 20, 14, 4); shape(p, l, 15, 21, 12, 8, 3); shape(p, l, 15, 26, 18, 3, 2)
	end,
	Announce = function(p, l)
		shape(p, l, 9, 15, 8, 9, 2); shape(p, l, 17, 15, 9, 17, 3); shape(p, l, 11, 23, 4, 9, 2)
	end,
	Home = function(p, l)
		shape(p, l, 9, 9, 18, 3, 2, -38); shape(p, l, 21, 9, 18, 3, 2, 38)
		shape(p, l, 9, 20, 6, 13); shape(p, l, 21, 20, 6, 13); shape(p, l, 15, 16, 12, 5)
	end,
	Commands = function(p, l)
		table.insert(l, label(p, "</>", 0, 0, 30, 30, 18, WHITE, Enum.Font.Code, Enum.TextXAlignment.Center))
	end,
	Music = function(p, l)
		shape(p, l, 7, 23, 9, 7, 5); shape(p, l, 21, 20, 9, 7, 5)
		shape(p, l, 10, 14, 3, 18); shape(p, l, 24, 11, 3, 18); shape(p, l, 17, 4, 17, 4, 2, -11)
	end,
	Settings = function(p, l)
		for a = 0, 135, 45 do shape(p, l, 15, 15, 26, 5, 2, a) end
		shape(p, l, 15, 15, 19, 19, 10)
		local hole = box(p, 15, 15, 8, 8, { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 0 })
		themeBind(hole, "BackgroundColor3", "tint"); corner(hole, 4)
	end,
	Players = function(p, l)
		shape(p, l, 10, 9, 10, 10, 5); shape(p, l, 10, 21, 17, 9, 5)
		shape(p, l, 23, 11, 8, 8, 4); shape(p, l, 24, 21, 10, 8, 4)
	end,
	Custom = function(p, l)
		for i, x in { 20, 9, 18 } do
			shape(p, l, 15, i * 8 - 1, 24, 2); shape(p, l, x, i * 8 - 1, 6, 6, 3)
		end
	end,
	Player = function(p, l)
		shape(p, l, 15, 8, 11, 11, 6); shape(p, l, 15, 22, 22, 12, 7)
	end,
}
local function updateDock()
	for n, t in tabs do
		local on = isOpen and n == activeTab
		if on then
			local x = t.button.Position.X.Offset
			tween(droplet, { Size = UDim2.fromOffset(52, 30), Position = UDim2.fromOffset(x - 8, 7), BackgroundTransparency = 0.72 }, 0.14)
			task.delay(settings.anims and 0.14 or 0, function()
				if isOpen then tween(droplet, { Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(x, 4) }, 0.5, Enum.EasingStyle.Elastic) end
			end)
		elseif not isOpen then
			tween(droplet, { BackgroundTransparency = 1 })
		end
		for _, s in t.parts do
			local prop = s:IsA("TextLabel") and "TextColor3" or "BackgroundColor3"
			tween(s, { [prop] = on and colorOf("accent") or MUTED })
		end
		tween(t.dot, { Size = UDim2.fromOffset(on and 12 or 0, 2) })
		t.dot.BackgroundColor3 = colorOf("accent")
	end
end
for name, holder in homeTiles do
	local list = {}
	icons[name](holder, list)
	for _, part in list do
		part[part:IsA("TextLabel") and "TextColor3" or "BackgroundColor3"] = WHITE
	end
end
local layoutId = 0
function showTab(name)
	local was = isOpen
	activeTab, isOpen = name or activeTab, true
	layoutId += 1
	title.Text = activeTab
	if settings.anims then
		title.MaxVisibleGraphemes = 0
		tween(title, { MaxVisibleGraphemes = #activeTab }, 0.35, Enum.EasingStyle.Linear)
		mainScale.Scale = settings.panel * 0.93
		tween(mainScale, { Scale = settings.panel }, 0.45, Enum.EasingStyle.Back)
	else
		title.MaxVisibleGraphemes = -1
	end
	for n, p in pages do p.Visible = n == activeTab end
	pages[activeTab].Position = UDim2.fromOffset(44, 64)
	tween(pages[activeTab], { Position = UDim2.fromOffset(24, 64) })
	overlay.Visible, mainHolder.Visible, profileHolder.Visible = true, true, settings.profile ~= "Hidden"
	if not was then
		overlay.BackgroundTransparency = 1
		mainHolder.Position = mainPos(-12)
		profileHolder.Position = profilePos(-12)
		quickHolder.Position = quickPos(-12)
	end
	tween(overlay, { BackgroundTransparency = 1 - settings.dim }, 0.3)
	tween(mainHolder, { Position = mainPos() }, 0.3)
	tween(profileHolder, { Position = profilePos() }, 0.3)
	quickHolder.Visible = settings.quick ~= "Hidden"
	tween(quickHolder, { Position = quickPos() }, 0.45, Enum.EasingStyle.Back)
	tween(blur, { Size = perf.on and 0 or settings.blur }, 0.3)
	if not was then playSfx("open") end
	updateDock()
end
local function close()
	playSfx("close")
	isOpen = false
	layoutId += 1
	local id = layoutId
	cmdBox:ReleaseFocus()
	tween(overlay, { BackgroundTransparency = 1 })
	tween(mainHolder, { Position = mainPos(-600) }, 0.28)
	tween(profileHolder, { Position = profilePos(-300) }, 0.25)
	tween(quickHolder, { Position = quickPos(-300) }, 0.25)
	tween(blur, { Size = 0 })
	task.delay(settings.anims and 0.28 or 0, function()
		if id == layoutId then overlay.Visible, mainHolder.Visible, profileHolder.Visible, quickHolder.Visible = false, false, false, false end
	end)
	updateDock()
end
for i, n in { "Home", "Commands", "Players", "Settings", "Player", "Roles", "Announce" } do
	local b = button(dock, "", (i - 1) * 40 + 46, 4, 36, 36, function()
		if isOpen and activeTab == n then close() else showTab(n) end
	end)
	b.BackgroundTransparency = 1
	b:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
	local holder = box(b, 3, 1, 30, 30)
	new("UIScale", { Scale = 0.7, Parent = holder })
	holder.Position = UDim2.fromOffset(7, 5)
	local list = {}
	icons[n](holder, list)
	local dot = box(b, 18, 30, 0, 2, { AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 0 })
	corner(dot, 1)
	tabs[n] = { button = b, parts = list, dot = dot }
end

function applyTheme()
	for obj, info in themed do obj[info[1]] = colorOf(info[2]) end
	for _, g in glassParts do
		g.surface.BackgroundTransparency = settings.transparency
		g.grad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 - 0.28 * settings.glass),
			NumberSequenceKeypoint.new(0.35, 1 - 0.07 * settings.glass), NumberSequenceKeypoint.new(1, 1 - 0.12 * settings.glass) })
	end
	for n, b in themeButtons do b.BackgroundTransparency = n == settings.theme and 0.75 or 0.93 end
	for _, fn in onTheme do fn() end
	for o in whiteText do o.TextColor3 = settings.textColor end
	for o, r in cornerBase do o.CornerRadius = UDim.new(0, math.floor(r * settings.round)) end
	updateDock()
end
local function trackText(o)
	if o:IsA("UICorner") then
		if o.CornerRadius.Scale == 0 and not cornerBase[o] then
			cornerBase[o] = o.CornerRadius.Offset
			o.CornerRadius = UDim.new(0, math.floor(cornerBase[o] * settings.round))
		end
		return
	end
	if isText(o) and o.TextColor3 == WHITE and not whiteText[o] then
		whiteText[o] = true
		o.TextColor3 = settings.textColor
	end
	if isText(o) and not textBase[o] then
		textBase[o] = o.TextSize
		o.TextSize = math.floor(o.TextSize * settings.text + 0.5)
	end
end
for _, o in gui:GetDescendants() do trackText(o) end
connect(gui.DescendantAdded, trackText)

---------------------------------------------------------------- Command windows
local windows, windowCount = {}, 0
local chipBar = box(stage, 0, 0, 320, 110)
local chipLayout = new("UIGridLayout", { CellSize = UDim2.fromOffset(98, 30), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = chipBar })
local function placeChips()
	local right = settings.chips:find("right") ~= nil
	local top = settings.chips:find("Top") ~= nil
	chipBar.AnchorPoint = Vector2.new(right and 1 or 0, top and 0 or 1)
	-- Bottom corners sit above the profile card, top corners below the taskbar.
	local sameSide = settings.profile == (right and "Right" or "Left")
	chipBar.Position = UDim2.new(right and 1 or 0, right and -12 or 12, top and 0 or 1, top and 64 or (sameSide and -132 or -12))
	chipLayout.HorizontalAlignment = right and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left
	chipLayout.VerticalAlignment = top and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom
end
placeChips()
extra.placeChips = placeChips

local function closeWindow(name)
	local w = windows[name]
	if not w then return end
	windows[name] = nil
	if w.chip then w.chip:Destroy() end
	tween(w.scale, { Scale = 0.6 }, 0.16)
	task.delay(settings.anims and 0.16 or 0, function() w.holder:Destroy() end)
end

local RANGES = { speed = { 0, 200 }, jump = { 0, 300 }, gravity = { 0, 400 }, fov = { 40, 120 }, zoom = { 5, 100 },
	hipheight = { 0, 20 }, time = { 0, 24 }, fly = { 10, 300 } }

local function restoreWindow(w)
	if w.chip then w.chip:Destroy(); w.chip = nil end
	w.holder.Visible = true
	w.scale.Scale = 0.6
	tween(w.scale, { Scale = 1 }, 0.4, Enum.EasingStyle.Back)
	playSfx("open")
end
local function minimize(name)
	local w = windows[name]
	playSfx("mini")
	tween(w.scale, { Scale = 0.3 }, 0.18)
	task.delay(settings.anims and 0.18 or 0, function()
		if windows[name] ~= w then return end
		w.holder.Visible = false
		local chip = button(chipBar, name, 0, 0, 98, 30, function() restoreWindow(w) end)
		chip:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
		chip.Sweep:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
		chip.BackgroundTransparency = 0.55
		themeBind(chip, "BackgroundColor3", "tint")
		w.chip = chip
	end)
end

function extra.window(cmd, result)
	local name = cmd.name
	if name == "open" or name == "clear" then return end
	if name == "reset" then
		for n in windows do closeWindow(n) end
		return
	end
	local t = toggles[name]
	local w = windows[name]
	if w then
		w.status.Text = result
		if w.action then w.action.Text = t.isOn() and "Turn off" or "Turn on" end
		if w.chip then restoreWindow(w) end
		return
	end
	local range = RANGES[name]
	local needsInput = cmd.args ~= "" and not range
	local height = 118 + (range and 30 or 0) + (needsInput and 38 or 0)
	local holder, surface = glass(stage, 236, height, 18)
	local slot = windowCount % 6
	windowCount += 1
	-- Open beside the screen edge opposite the main panel.
	local side = 1 - settings.side
	if settings.windows ~= "Auto" then side = settings.windows == "Left" and 0 or 1 end
	local inset = (settings.quick == (side == 0 and "Left" or "Right")) and 196 or 12
	holder.AnchorPoint = Vector2.new(side, 0)
	holder.Position = UDim2.new(side, (side == 1 and -1 or 1) * (inset + slot % 2 * 24), 0, 64 + slot * 34)
	local scale = new("UIScale", { Scale = 0.6, Parent = holder })
	w = { holder = holder, scale = scale }
	windows[name] = w

	local header = new("TextButton", { Parent = surface, Text = "", BackgroundTransparency = 1, Size = UDim2.fromOffset(160, 36) })
	header.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
		local from, start = i.Position, holder.Position
		dragging = function(pos)
			local d = (pos - from) / stageScale.Scale
			holder.Position = UDim2.new(start.X.Scale, start.X.Offset + d.X, start.Y.Scale, start.Y.Offset + d.Y)
		end
	end)
	logo(surface, 10, 7, 24)
	label(surface, name, 40, 8, 120, 22, 16, WHITE, Enum.Font.BuilderSansBold)
	button(surface, "»", 168, 8, 26, 24, function() minimize(name) end)
	button(surface, "X", 200, 8, 26, 24, function()
		if t and t.isOn() then pcall(t.stop) end
		if name == "time" or name == "nofog" then restoreLight() end
		playSfx("close")
		closeWindow(name)
	end)
	label(surface, cmd.desc, 14, 40, 208, 18, 12, MUTED)
	w.status = label(surface, result, 14, 60, 208, 18, 13, WHITE, Enum.Font.BuilderSansMedium)
	local y = 82
	if range then
		local ok, _, hum = pcall(parts)
		local now = { speed = ok and hum.WalkSpeed, jump = ok and hum.JumpPower, gravity = workspace.Gravity, fov = cam.FieldOfView,
			zoom = player.CameraMaxZoomDistance, hipheight = ok and hum.HipHeight, time = Lighting.ClockTime, fly = fly and fly.speed }
		local last
		slider(surface, 18, y, 200, range[1], range[2], math.clamp(now[name] or range[1], range[1], range[2]), function(v)
			v = math.floor(v + 0.5)
			if v == last then return end
			last = v
			local good, message = pcall(cmd.fn, { tostring(v) })
			w.status.Text = good and (name .. " " .. v) or tostring(message)
		end)
		y += 30
	end
	if needsInput then
		local input = new("TextBox", { Parent = card(surface, 14, y, 208, 30), Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(190, 30),
			BackgroundTransparency = 1, Text = "", PlaceholderText = cmd.args, PlaceholderColor3 = MUTED, TextColor3 = WHITE, TextSize = 13,
			Font = Enum.Font.BuilderSans, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false })
		input.FocusLost:Connect(function(enter) if enter then execute(name .. " " .. input.Text) end end)
		w.input = input
		y += 38
	end
	local action = button(surface, t and (t.isOn() and "Turn off" or "Turn on") or "Run again", 14, y, 208, 28, function()
		local typed = w.input and w.input.Text or ""
		execute(typed ~= "" and name .. " " .. typed or name)
	end, true)
	if t then w.action = action end
	-- Commands that only take a slider value have nothing to "run again".
	if range and not t then action.Text = "Apply default"; action.Visible = false end
	tween(scale, { Scale = 1 }, 0.45, Enum.EasingStyle.Back)
end

---------------------------------------------------------------- Hide everything (J)
local allHidden, reopen = false, false
local function setHidden(value)
	allHidden = value
	if value then
		reopen = isOpen
		if isOpen then close() else playSfx("close") end
		dragging = nil
		task.delay(settings.anims and 0.3 or 0, function() if allHidden then gui.Enabled = false end end)
		tween(dockHolder, { Position = settings.dockTop and UDim2.new(0.5, 0, 0, -80) or UDim2.new(0.5, 0, 1, 90) }, 0.28)
	else
		gui.Enabled = true
		tween(dockHolder, { Position = settings.dockTop and UDim2.new(0.5, 0, 0, 12) or UDim2.new(0.5, 0, 1, -12) }, 0.45, Enum.EasingStyle.Back)
		if reopen then showTab() else playSfx("open") end
	end
end
local hide = button(dock, "X", 326, 4, 36, 36, function() setHidden(true) end)
hide:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
hide.Sweep:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)

---------------------------------------------------------------- Input + single render loop
connect(UIS.InputBegan, function(i, processed)
	if processed or UIS:GetFocusedTextBox() or i.KeyCode ~= Enum.KeyCode.J then return end
	setHidden(not allHidden)
end)

local frames, elapsed = 0, 0
connect(RunService.RenderStepped, function(dt)
	frames += 1
	elapsed += dt
	if fly and fly.vel.Parent then
		local dir = Vector3.zero
		if not UIS:GetFocusedTextBox() then
			local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
			for key, v in { [Enum.KeyCode.W] = look, [Enum.KeyCode.S] = -look, [Enum.KeyCode.D] = right, [Enum.KeyCode.A] = -right,
				[Enum.KeyCode.Space] = Vector3.yAxis, [Enum.KeyCode.Q] = -Vector3.yAxis } do
				if UIS:IsKeyDown(key) then dir += v end
			end
		end
		fly.vel.VectorVelocity = dir.Magnitude > 0 and dir.Unit * fly.speed or Vector3.zero
		fly.align.CFrame = cam.CFrame.Rotation
	end
	if isOpen and settings.anims and not perf.on then
		-- The rim highlight follows the pointer, like light moving across glass.
		local x = UIS:GetMouseLocation().X / math.max(cam.ViewportSize.X, 1)
		for _, g in rims do g.Rotation = 35 + x * 80 end
	end
	if settings.anims and not perf.on and not allHidden then
		local mouse, clock = UIS:GetMouseLocation(), os.clock()
		for _, g in glassParts do
			local size = g.surface.AbsoluteSize
			local x = (mouse.X - g.surface.AbsolutePosition.X) / math.max(size.X, 1) - 0.5
			local target = math.clamp(x, -0.8, 0.8) + math.sin(clock * 0.8) * 0.06
			g.glare.Offset = g.glare.Offset:Lerp(Vector2.new(target, 0), math.min(dt * 8, 1))
		end
		for _, g in shimmers do g.Offset = Vector2.new((clock * 0.45) % 2 - 1, 0) end
		-- macOS-style magnification on the taskbar
		local at, size = dock.AbsolutePosition, dock.AbsoluteSize
		local over = mouse.X > at.X and mouse.X < at.X + size.X and mouse.Y > at.Y - 10 and mouse.Y < at.Y + size.Y + 10
		for _, t in tabs do
			local scale = t.button:FindFirstChildOfClass("UIScale")
			local center = t.button.AbsolutePosition.X + t.button.AbsoluteSize.X / 2
			local goal = over and 1 + 0.3 * math.max(0, 1 - math.abs(mouse.X - center) / (90 * stageScale.Scale)) or 1
			scale.Scale += (goal - scale.Scale) * math.min(dt * 14, 1)
		end
	end
	if elapsed < 0.25 then return end
	fps = math.floor(frames / elapsed + 0.5)
	frames, elapsed = 0, 0
	espTick()
	if not isOpen then return end
	for name, b in quickButtons do
		local on = toggles[name].isOn()
		b.Text = name .. (on and "  on" or "  off")
		b.BackgroundTransparency = on and 0.6 or 0.9
	end
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	profFps.Text, hFps.Text = fps .. " FPS", tostring(fps)
	profPing.Text = pingText()
	hFov.Text, pFov.Text = ("%.0f°"):format(cam.FieldOfView), ("%.0f°"):format(cam.FieldOfView)
	if hum then
		hSpeed.Text = ("%.0f"):format(hum.WalkSpeed)
		pSpeed.Text = hSpeed.Text
		pJP.Text, pJH.Text = ("%.0f"):format(hum.JumpPower), ("%.1f"):format(hum.JumpHeight)
	end
	local ok, p = pcall(posText)
	pPos.Text = ok and p or "–"
end)

gui.Destroying:Connect(function()
	perf.set(false)
	stopNoclip(); stopJump(); restoreLight()
	for _, c in conns do c:Disconnect() end
	pcall(resetAll)
	blur:Destroy(); uiGroup:Destroy()
end)

resize()
mainHolder.Visible, profileHolder.Visible, quickHolder.Visible = false, false, false
applyLayout()
applyTheme()
showTab("Home")

if settings.anims then
	local splash = box(stage, 0, 0, 160, 150, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), ZIndex = 30 })
	local zoom = new("UIScale", { Scale = 0.4, Parent = splash })
	logo(splash, 25, 0, 110)
	local word = label(splash, "Jeffy", 0, 108, 160, 36, 30, WHITE, Enum.Font.BuilderSansBold, Enum.TextXAlignment.Center)
	word.MaxVisibleGraphemes = 0
	tween(zoom, { Scale = 1 }, 0.7, Enum.EasingStyle.Back)
	tween(word, { MaxVisibleGraphemes = 5 }, 0.6, Enum.EasingStyle.Linear)
	task.delay(1.2, function() tween(zoom, { Scale = 0 }, 0.3) end)
	task.delay(1.55, function() splash:Destroy() end)
end
