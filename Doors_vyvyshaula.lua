-- PHIM 2: "XUYEN KHONG VAO DOORS" (LocalScript, chi chay phia client)
-- Main bi hut vao game Doors: Rush, Ambush, Seek, Figure. Vua choi vua che do hoa.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local me = Players.LocalPlayer
local pg = me:WaitForChild("PlayerGui")
local cam = workspace.CurrentCamera
if pg:FindFirstChild("PhimDoors") then return end
local myChar = me.Character or me.CharacterAdded:Wait()
local myRoot = myChar:WaitForChild("HumanoidRootPart")

local C = Color3.fromRGB
local O = Vector3.new(0, 7000, 0)
local TOTAL = 13 * 60
local function V(x, y, z) return O + Vector3.new(x, y, z) end
local set = Instance.new("Folder", workspace)
local stopped, speed, clock, orbit = false, 1, 0, nil
local follow = nil

-- ===== GIAO DIỆN =====
local gui = Instance.new("ScreenGui")
gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn = "PhimDoors", true, false
gui.DisplayOrder = 999
gui.Parent = pg
local function ui(class, sx, sy, x, y, z)
	local o = Instance.new(class)
	o.Size, o.Position, o.ZIndex = UDim2.fromScale(sx, sy), UDim2.fromScale(x, y), z or 2
	o.BackgroundColor3, o.BorderSizePixel = Color3.new(), 0
	if class ~= "Frame" then
		o.TextColor3, o.Font, o.TextScaled, o.Text = Color3.new(1, 1, 1), Enum.Font.GothamBold, true, ""
		o.BackgroundTransparency = 1
	end
	o.Parent = gui
	return o
end
ui("Frame", 1, .1, 0, 0, 1)
ui("Frame", 1, .15, 0, .85, 1)
local sub = ui("TextLabel", .9, .11, .05, .865, 3)
local hud = ui("TextLabel", .6, .05, .2, .11)
hud.TextColor3, hud.TextStrokeTransparency = C(255, 90, 90), 0
local lvl = ui("TextLabel", .3, .045, .02, .2)
lvl.TextColor3, lvl.TextStrokeTransparency = C(255, 220, 90), 0
local dayLbl = ui("TextLabel", .3, .045, .68, .2)
dayLbl.TextColor3, dayLbl.TextStrokeTransparency = C(255, 200, 60), 0
local sys = ui("TextLabel", .7, .16, .15, .2, 3)
sys.TextColor3, sys.BackgroundColor3, sys.Visible = C(90, 230, 255), C(5, 20, 40), false
sys.BackgroundTransparency = .25
local fader = ui("Frame", 1, 1, 0, 0, 5)
local title = ui("TextLabel", .85, .13, .075, .43, 6)
local barBg = ui("Frame", .6, .008, .2, .098, 2)
barBg.BackgroundColor3 = C(50, 50, 60)
local barFill = ui("Frame", 0, .008, .2, .098, 3)
barFill.BackgroundColor3 = C(255, 200, 60)
local skip = ui("TextButton", .16, .05, .82, .03, 7)
skip.Text = "Thoát ✖"
skip.Activated:Connect(function() stopped = true end)
local ff = ui("TextButton", .16, .05, .02, .14, 7)
ff.Text = "Tua x1"
ff.Activated:Connect(function()
	speed = speed == 1 and 4 or 1
	ff.Text = "Tua x" .. speed
end)

local conn = RunService.RenderStepped:Connect(function(dt)
	clock = clock + dt * speed
	barFill.Size = UDim2.fromScale(.6 * math.clamp(clock / TOTAL, 0, 1), .008)
	if orbit and orbit.p.Parent then
		local a = clock * orbit.s
		cam.CFrame = CFrame.lookAt(orbit.p.Position + Vector3.new(math.sin(a) * orbit.r, orbit.h, math.cos(a) * orbit.r), orbit.p.Position)
	end
end)

-- ===== HÀM PHỤ =====
local function waitUntil(t)
	while clock < t do
		if stopped then error("SKIP") end
		RunService.Heartbeat:Wait()
	end
end
local function wait_(t) waitUntil(clock + t) end
local function tween(o, t, props, style)
	local tw = TweenService:Create(o, TweenInfo.new(t / speed, style or Enum.EasingStyle.Quad), props)
	tw:Play()
	return tw
end
local function fade(dark)
	tween(fader, 1, {BackgroundTransparency = dark and 0 or 1})
	wait_(1.1)
end
local function system(text, t)
	sys.Text, sys.Visible = "【HỆ THỐNG】\n" .. text, true
	wait_((t or 4) * .6)
	sys.Visible = false
end
local function card(text, t)
	title.Text = text
	wait_(t or 3)
	title.Text = ""
end
local function shot(from, at, to, t)
	orbit, follow = nil, nil
	cam.CFrame = CFrame.lookAt(from, at)
	if to then tween(cam, t or 5, {CFrame = CFrame.lookAt(to, at)}, Enum.EasingStyle.Sine) end
end
local function part(size, pos, color, mat, parent)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide = true, false
	p.Size, p.Position, p.Color = size, pos, color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Parent = parent or set
	return p
end
local function ball(size, pos, color, mat, parent)
	local p = part(Vector3.one * size, pos, color, mat, parent)
	p.Shape = Enum.PartType.Ball
	return p
end

-- ===== THỰC THỂ: GỌI REMOTE TRANSFORM RỒI THAY KHỐI BẰNG workspace.vyvyshaula =====
-- Thực thể hỗ trợ: Rush, Ambush, Seek, Figure (có trong phim) + Screech, Eyes (dùng được khi cần).
local SKIN_NAME = "vyvyshaula"
local SKIN_HEIGHT = {Rush = 9, Ambush = 8, Seek = 11, Figure = 13, Screech = 4, Eyes = 6}
local FACE_FIX = CFrame.Angles(0, 0, 0) -- nếu model bị quay ngược thì đổi thành CFrame.Angles(0, math.pi, 0)
local FLIP = CFrame.Angles(0, math.pi, 0)
local skinTemplate, skinMissing = nil, false

-- gọi ReplicatedStorage.RemotesFolder.Transform:InvokeServer(tên, "Normal") ngay trước khi thực thể xuất hiện
local function fireEntity(name)
	local done = false
	task.spawn(function()
		pcall(function()
			local folder = ReplicatedStorage:FindFirstChild("RemotesFolder")
			local tr = folder and folder:FindFirstChild("Transform")
			if not tr then return end
			if tr:IsA("RemoteFunction") then
				tr:InvokeServer(name, "Normal")
			elseif tr:IsA("RemoteEvent") then
				tr:FireServer(name, "Normal")
			end
		end)
		done = true
	end)
	local t0 = os.clock()
	while not done and os.clock() - t0 < .4 do
		RunService.Heartbeat:Wait()
	end
end

-- bản mẫu của workspace.vyvyshaula (clone một lần, các lần sau clone từ bản mẫu)
local function getTemplate()
	if skinTemplate then return skinTemplate end
	if skinMissing then return nil end
	local src = workspace:FindFirstChild(SKIN_NAME) or workspace:WaitForChild(SKIN_NAME, 3)
	if not src then
		skinMissing = true
		warn("[Doors] Không thấy workspace." .. SKIN_NAME .. " - giữ nguyên khối gốc.")
		return nil
	end
	local old = src.Archivable
	src.Archivable = true
	local m = src:Clone()
	src.Archivable = old
	if not m then
		skinMissing = true
		return nil
	end
	if m:IsA("BasePart") then
		local w = Instance.new("Model")
		m.Parent = w
		w.PrimaryPart = m
		m = w
	end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BaseScript") or d:IsA("Tool") or d:IsA("ForceField") or d:IsA("BillboardGui") or d:IsA("Humanoid") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery, d.Massless = true, false, false, false, true
		end
	end
	skinTemplate = m
	return m
end

-- tạo skin bám theo `anchor`. opts: height, floor (đáy skin chạm sàn, = độ cao anchor so với sàn),
-- face (CFrame xoay thêm), manual (tự gọi sk.update() mỗi khung hình), hide (khối/diễn viên gốc cần ẩn)
local function makeSkin(name, anchor, opts)
	opts = opts or {}
	local tpl = getTemplate()
	if not tpl then return nil end
	local m = tpl:Clone()
	m.Name = "Skin_" .. name
	local _, size = m:GetBoundingBox()
	if size.Y > 0 then
		pcall(function() m:ScaleTo(m:GetScale() * (opts.height or SKIN_HEIGHT[name] or 9) / size.Y) end)
	end
	local bbCF, bbSize = m:GetBoundingBox()
	local rel = m:GetPivot():ToObjectSpace(bbCF)
	m.Parent = set

	local face = (opts.face or CFrame.identity) * FACE_FIX
	local sk = {m = m}
	local conn
	function sk.update()
		if not m:IsDescendantOf(workspace) then return end
		local cf = anchor.CFrame * face
		local center = cf.Position
		if opts.floor then
			center = Vector3.new(center.X, anchor.Position.Y - opts.floor + bbSize.Y / 2, center.Z)
		end
		m:PivotTo(CFrame.new(center) * cf.Rotation * rel:Inverse())
	end
	function sk.destroy()
		if conn then conn:Disconnect() end
		m:Destroy()
	end
	function sk.fade(t)
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then tween(d, t, {Transparency = 1}) end
		end
	end

	-- ẩn khối/diễn viên gốc
	local h = opts.hide
	if h then
		if h:IsA("BasePart") then
			h.Transparency = 1
		else
			for _, d in ipairs(h:GetDescendants()) do
				if d:IsA("BasePart") then d.Transparency = 1 end
			end
		end
	end

	sk.update()
	if not opts.manual then
		conn = RunService.RenderStepped:Connect(function()
			if not (anchor:IsDescendantOf(workspace) and m:IsDescendantOf(workspace)) then
				sk.destroy()
				return
			end
			sk.update()
		end)
	end
	return sk
end

-- ===== HIỆU ỨNG =====
local function boom(pos, color, size)
	for i = 1, 3 do
		local b = ball(1, pos, i == 1 and Color3.new(1, 1, 1) or color, Enum.Material.Neon)
		tween(b, .35 + i * .2, {Size = Vector3.one * size * i / 2, Transparency = 1})
		Debris:AddItem(b, 2)
	end
	for _ = 1, 14 do
		local d = part(Vector3.one * math.random(3, 9) / 10, pos, color, Enum.Material.Neon)
		local dir = Vector3.new(math.random(-10, 10), math.random(-3, 10), math.random(-10, 10))
		tween(d, .8, {Position = pos + dir * size / 10, Orientation = dir * 30, Transparency = 1})
		Debris:AddItem(d, 1.5)
	end
	local home = cam.CFrame
	if not orbit then
		for _ = 1, 6 do
			cam.CFrame = home * CFrame.new(math.random(-5, 5) / 10, math.random(-5, 5) / 10, 0)
			RunService.RenderStepped:Wait()
		end
		cam.CFrame = home
	end
end
local function beam(a, b, color)
	local len = (b - a).Magnitude
	if len < .1 then return end
	local p = part(Vector3.new(.8, .8, len), (a + b) / 2, color, Enum.Material.Neon)
	p.CFrame = CFrame.lookAt((a + b) / 2, b)
	tween(p, .5, {Size = Vector3.new(.05, .05, len), Transparency = 1})
	Debris:AddItem(p, 1)
end
local function popup(pos, text, color)
	local anchor = part(Vector3.one * .2, pos, color, Enum.Material.Neon)
	anchor.Transparency = 1
	local g = Instance.new("BillboardGui")
	g.Size, g.AlwaysOnTop = UDim2.fromOffset(260, 38), true
	g.Parent = anchor
	local l = Instance.new("TextLabel", g)
	l.Size, l.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	l.TextColor3, l.TextStrokeTransparency = color, 0
	l.Font, l.TextSize, l.Text = Enum.Font.GothamBold, 22, text
	tween(anchor, 1.2, {Position = pos + Vector3.new(0, 6, 0)})
	tween(l, 1.2, {TextTransparency = 1, TextStrokeTransparency = 1})
	Debris:AddItem(anchor, 1.6)
end
local function ring(pos, color, size)
	local r = part(Vector3.new(.3, 4, 4), pos, color, Enum.Material.Neon)
	r.Shape = Enum.PartType.Cylinder
	r.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	tween(r, .8, {Size = Vector3.new(.1, size, size), Transparency = 1})
	Debris:AddItem(r, 2)
end
local function lightning(x, z, color)
	local prev = V(x, 60, z)
	for i = 5, 0, -1 do
		local nxt = V(x + math.random(-4, 4), i * 11, z + math.random(-4, 4))
		beam(prev, nxt, color)
		prev = nxt
	end
	boom(prev, color, 10)
end
local function rain(t)
	for _ = 1, math.floor(t * 5) do
		for _ = 1, 5 do
			local x, z = math.random(-70, 70), math.random(-70, 70)
			local d = part(Vector3.new(.15, 2.5, .15), V(x, 60, z), C(150, 190, 255), Enum.Material.Neon)
			d.Transparency = .3
			tween(d, .7, {Position = V(x, 1, z)})
			Debris:AddItem(d, .9)
		end
		wait_(.2)
	end
end

-- ===== DIỄN VIÊN NGƯỜI (tween từng khớp) =====
local others = {}
for _, p in ipairs(Players:GetPlayers()) do
	if p ~= me and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
		table.insert(others, p.Character)
	end
end
local n = 0
local function otherSkin()
	if #others == 0 then return myChar end
	n = n % #others + 1
	return others[n]
end

local function actor(src)
	local old = src.Archivable
	src.Archivable = true
	local m = src:Clone()
	src.Archivable = old
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BaseScript") or d:IsA("Tool") or d:IsA("ForceField") or d:IsA("BillboardGui") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored, d.CanCollide = false, false
		end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	local root = m.HumanoidRootPart
	root.Anchored, m.PrimaryPart = true, root
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	m.Parent = set
	local a = {m = m, root = root, joints = {},
		h = hum.RigType == Enum.HumanoidRigType.R15 and (hum.HipHeight + root.Size.Y / 2) or 3}
	for _, d in ipairs(m:GetDescendants()) do
		local obj, prop
		if d:IsA("Motor6D") then
			obj, prop = d, "C0"
		elseif d:IsA("AnimationConstraint") and d.Attachment0 then
			obj, prop = d.Attachment0, "CFrame"
		end
		if obj then
			local nm = d.Name:gsub(" ", "")
			a.joints[nm] = {obj = obj, prop = prop, base = obj[prop]}
		end
	end
	function a:joint(name, x, z, t)
		local j = self.joints[name]
		if not j then return end
		local goal = CFrame.new(j.base.Position) * CFrame.Angles(math.rad(x), 0, math.rad(z)) * j.base.Rotation
		tween(j.obj, t or .25, {[j.prop] = goal})
	end
	function a:pose(rs, ls, rh, lh, t)
		self:joint("RightShoulder", rs, 0, t)
		self:joint("LeftShoulder", ls, 0, t)
		self:joint("RightHip", rh, 0, t)
		self:joint("LeftHip", lh, 0, t)
	end
	function a:place(x, z, lx, lz)
		self.root.CFrame = CFrame.lookAt(V(x, self.h, z), V(lx, self.h, lz))
		self:pose(0, 0, 0, 0, .1)
	end
	return a
end

local cast, flaps = {}, {}

local function setJoint(a, name, x, z)
	local j = a.joints[name]
	if not j then return end
	j.obj[j.prop] = CFrame.new(j.base.Position)
		* CFrame.Angles(math.rad(x), 0, math.rad(z or 0))
		* j.base.Rotation
end

local function smooth(t) return t * t * (3 - 2 * t) end

local function nameTag(a, tagName, color)
	local head = a.m:FindFirstChild("Head")
	if not tagName or not head then return end
	local g = Instance.new("BillboardGui")
	g.Size, g.StudsOffset = UDim2.fromOffset(220, 26), Vector3.new(0, 3, 0)
	g.Parent = head
	local l = Instance.new("TextLabel", g)
	l.Size, l.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	l.TextColor3, l.TextStrokeTransparency = color or Color3.new(1, 1, 1), 0
	l.Font, l.TextSize, l.Text = Enum.Font.GothamBold, 15, tagName
	a.tag = l
end

local function upgrade(a, tagName, color)
	a.name = tagName
	a.busy = false
	a.seed = math.random() * 6
	table.insert(cast, a)

	function a:walk(x, z, t)
		local from = self.root.Position
		local to = V(x, self.h, z)
		if (to - from).Magnitude < .1 then return end
		self.busy = true
		local start = clock
		while clock - start < t do
			if stopped then error("SKIP") end
			local k = (clock - start) / t
			local swing = math.sin((clock - start) * 9) * 35
			local pos = from:Lerp(to, k)
			local bob = Vector3.new(0, math.abs(math.sin((clock - start) * 9)) * .15, 0)
			self.root.CFrame = CFrame.lookAt(pos + bob, to + bob)
			setJoint(self, "RightShoulder", -swing)
			setJoint(self, "LeftShoulder", swing)
			setJoint(self, "RightHip", swing)
			setJoint(self, "LeftHip", -swing)
			RunService.RenderStepped:Wait()
		end
		self.root.CFrame = CFrame.lookAt(to, to + (to - from).Unit)
		self:pose(0, 0, 0, 0, .25)
		self.busy = false
	end

	function a:face(other)
		local p = other.root.Position
		local me_ = self.root.Position
		tween(self.root, .4, {CFrame = CFrame.lookAt(me_, Vector3.new(p.X, me_.Y, p.Z))})
	end

	function a:jump(x, z, height, t)
		local from = self.root.CFrame
		local goal = V(x, self.h, z)
		self.busy = true
		self:pose(150, 150, 40, -20, .2)
		local start = clock
		while clock - start < t do
			if stopped then error("SKIP") end
			local k = smooth((clock - start) / t)
			local up = Vector3.new(0, math.sin(k * math.pi) * height, 0)
			self.root.CFrame = from.Rotation + from.Position:Lerp(goal, k) + up
			RunService.RenderStepped:Wait()
		end
		self.root.CFrame = from.Rotation + goal
		self:pose(0, 0, 0, 0, .2)
		self.busy = false
	end

	function a:punch(target, color)
		local home = self.root.CFrame
		self.busy = true
		self:pose(-40, 20, 20, -20, .2)
		wait_(.25)
		local dir = (target - home.Position) * Vector3.new(1, 0, 1)
		if dir.Magnitude > 4 then
			tween(self.root, .2, {CFrame = home + dir.Unit * (dir.Magnitude - 4)})
		end
		self:pose(110, -30, -25, 30, .15)
		wait_(.25)
		boom(target, color, 9)
		wait_(.4)
		tween(self.root, .3, {CFrame = home})
		self:pose(0, 0, 0, 0)
		wait_(.35)
		self.busy = false
	end

	function a:flurry(target, color, times)
		local home = self.root.CFrame
		self.busy = true
		local dir = (target - home.Position) * Vector3.new(1, 0, 1)
		if dir.Magnitude > 4 then
			tween(self.root, .25, {CFrame = home + dir.Unit * (dir.Magnitude - 4)})
		end
		wait_(.3)
		for i = 1, times do
			local odd = i % 2 == 1
			self:joint("RightShoulder", odd and 110 or -20, 0, .08)
			self:joint("LeftShoulder", odd and -20 or 110, 0, .08)
			local jitter = Vector3.new(math.random(-2, 2), math.random(-1, 3), math.random(-2, 2))
			boom(target + jitter, color, 5)
			wait_(.12)
		end
		tween(self.root, .3, {CFrame = home})
		self:pose(0, 0, 0, 0)
		wait_(.35)
		self.busy = false
	end

	function a:spinKick(target, color)
		local home = self.root.CFrame
		self.busy = true
		local dir = (target - home.Position) * Vector3.new(1, 0, 1)
		local stop = home.Position + dir.Unit * math.max(dir.Magnitude - 4, 0)
		tween(self.root, .25, {CFrame = CFrame.lookAt(stop, stop + dir)})
		wait_(.3)
		for _ = 1, 8 do
			self.root.CFrame = self.root.CFrame * CFrame.Angles(0, math.pi / 4, 0)
			self:joint("RightHip", 100, 0, .1)
			wait_(.05)
		end
		boom(target, color, 16)
		tween(self.root, .35, {CFrame = home})
		self:joint("RightHip", 0, 0)
		wait_(.4)
		self.busy = false
	end

	function a:blast(target, color)
		self.busy = true
		self:pose(95, 95, 10, -10)
		wait_(.4)
		beam(self.root.Position, target, color)
		boom(target, color, 14)
		wait_(.6)
		self:pose(0, 0, 0, 0)
		self.busy = false
	end

	function a:fall()
		self:pose(60, 30, 40, 10)
		tween(self.root, .5, {CFrame = self.root.CFrame * CFrame.new(0, 1.2 - self.h, 0) * CFrame.Angles(math.rad(90), 0, 0)})
	end

	function a:down()
		self.busy = true
		self:fall()
		wait_(.8)
	end

	function a:aura(col, times)
		for _ = 1, times do
			ring(self.root.Position - Vector3.new(0, self.h - .4, 0), col, 18)
			wait_(.4)
		end
	end

	function a:dash(x, z, t)
		self.busy = true
		local from = self.root.Position
		local to = V(x, self.h, z)
		if (to - from).Magnitude < .1 then
			self.busy = false
			return
		end
		local start = clock
		while clock - start < t do
			if stopped then error("SKIP") end
			local k = (clock - start) / t
			local swing = math.sin((clock - start) * 18) * 55
			self.root.CFrame = CFrame.lookAt(from:Lerp(to, k), to) * CFrame.Angles(math.rad(-12), 0, 0)
			setJoint(self, "RightShoulder", -swing)
			setJoint(self, "LeftShoulder", swing)
			setJoint(self, "RightHip", swing)
			setJoint(self, "LeftHip", -swing)
			RunService.RenderStepped:Wait()
		end
		self.root.CFrame = CFrame.lookAt(to, to + (to - from).Unit)
		self:pose(0, 0, 0, 0, .2)
		self.busy = false
	end

	function a:dodge(dx, dz)
		self.busy = true
		local home = self.root.CFrame
		tween(self.root, .18, {CFrame = home + Vector3.new(dx, 0, dz)})
		self:pose(40, -40, 30, -30, .1)
		popup(self.root.Position + Vector3.new(0, 4, 0), "NÉ!", C(255, 255, 255))
		wait_(.3)
		self:pose(0, 0, 0, 0, .2)
		self.busy = false
	end

	function a:kneel()
		self.busy = true
		self:pose(30, 30, 80, 80, .5)
		tween(self.root, .6, {CFrame = self.root.CFrame * CFrame.new(0, -self.h * .45, 0)})
		self:joint("Neck", -25, 0, .5)
		wait_(.7)
	end

	function a:standUp()
		local p = self.root.Position
		tween(self.root, .5, {CFrame = CFrame.lookAt(V(p.X - O.X, self.h, p.Z - O.Z), V(0, self.h, 0))})
		self:pose(0, 0, 0, 0, .4)
		self:joint("Neck", 0, 0, .4)
		wait_(.6)
		self.busy = false
	end

	function a:crouch(t)
		self.busy = true
		self:joint("Waist", -55, 0, .2)
		self:pose(75, 75, 20, 20, .2)
		wait_(t or .5)
		self:joint("Waist", 0, 0, .2)
		self:pose(0, 0, 0, 0, .2)
		self.busy = false
	end

	-- nằm ngủ trên giường
	function a:sleep(x, y, z)
		self.busy = true
		self:pose(0, 0, 0, 0, .1)
		self.root.CFrame = CFrame.new(V(x, y, z)) * CFrame.Angles(math.rad(90), 0, 0)
	end

	-- bật dậy khỏi giường
	function a:wake(x, z, lx, lz)
		tween(self.root, .6, {CFrame = CFrame.lookAt(V(x, self.h, z), V(lx, self.h, lz))})
		wait_(.7)
		self:pose(0, 0, 0, 0, .3)
		self.busy = false
	end

	function a:wear(size, col, offset, mat)
		local head = self.m:FindFirstChild("Head")
		if not head then return nil end
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material = size, col, mat or Enum.Material.SmoothPlastic
		p.CanCollide, p.Massless, p.Anchored = false, true, false
		p.CFrame = head.CFrame * CFrame.new(offset)
		p.Parent = self.m
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = head, p
		w.Parent = p
		return p
	end

	function a:tint(col)
		for _, d in ipairs(self.m:GetDescendants()) do
			if d:IsA("BasePart") then d.Color = col end
		end
	end

	nameTag(a, tagName, color)
	return a
end
local function closeUp(a, side)
	local head = a.m:FindFirstChild("Head")
	if not head then return end
	orbit, follow = nil, nil
	local look = a.root.CFrame.LookVector
	local right = a.root.CFrame.RightVector
	local at = head.Position
	local from = at + look * 8 + right * (side or 2) + Vector3.new(0, .8, 0)
	cam.CFrame = CFrame.lookAt(from, at)
	tween(cam, 4, {CFrame = CFrame.lookAt(from - look * 1.2, at)}, Enum.EasingStyle.Sine)
end

local lastSide = 2
local function talk(a, text)
	lastSide = -lastSide
	closeUp(a, lastSide)
	local t = math.clamp(utf8.len(text) / 16, 2, 4.6)
	if not a.busy then
		a:joint("RightShoulder", 35, 0, .35)
		a:joint("Neck", -6, 0, .35)
	end
	sub.Text = a.name .. ": " .. text
	wait_(t * .5)
	if not a.busy then
		a:joint("RightShoulder", 10, 0, .5)
		a:joint("Neck", 4, 0, .5)
	end
	wait_(t * .5)
	sub.Text = ""
	if not a.busy then
		a:joint("RightShoulder", 0, 0, .3)
		a:joint("Neck", 0, 0, .3)
	end
end

local function narrate(text)
	sub.Text = text
	wait_(math.clamp(utf8.len(text) / 16, 2.6, 5))
	sub.Text = ""
end

local function wide(dist, height, t)
	shot(V(-dist * .6, height, -dist), V(0, 4, 0), V(dist * .6, height * .8, -dist), t or 8)
end

local function topShot(h, t)
	shot(V(0, h, -4), V(0, 0, 0), V(0, h * 1.3, -4), t or 6)
end

-- ===== PHẦN RIÊNG CỦA PHIM DOORS =====
local shake = 0
local gold, roomNo = 0, 0
local G = {token = 0}
local oldFov = cam.FieldOfView
local oldAmbient, oldBright = Lighting.Ambient, Lighting.Brightness
local oldFog, oldFogColor = Lighting.FogEnd, Lighting.FogColor

local function setRoom(n)
	roomNo = n or roomNo
	lvl.Text = n and string.format("🚪 PHÒNG %03d", n) or ""
end
local function setGold(n)
	gold = n or gold
	dayLbl.Text = n and ("🪙 VÀNG: " .. gold) or ""
end

local function darkHotel()
	Lighting.Ambient = C(30, 24, 32)
	Lighting.Brightness = .6
	Lighting.FogColor = C(10, 8, 12)
	Lighting.FogEnd = 420
end
local function brightRoom()
	Lighting.Ambient = C(125, 125, 135)
	Lighting.Brightness = 1.6
	Lighting.FogColor = oldFogColor
	Lighting.FogEnd = oldFog
end

-- ===== LỚP PHỦ: KHE TỦ VÀ NHIỄU GLITCH =====
local bars = {}
for i = 0, 4 do
	local b = ui("Frame", .19, 1, i * .2025, 0, 4)
	b.Visible = false
	bars[#bars + 1] = b
end
local function closetView(on)
	for _, b in ipairs(bars) do b.Visible = on end
end

local strips = {}
for i = 1, 8 do
	local f = ui("Frame", 1, .03, 0, 0, 4)
	f.Visible = false
	strips[i] = f
end
local glitchColors = {C(10, 0, 15), C(150, 50, 230), C(40, 255, 90), Color3.new()}
local function hideStrips()
	for _, f in ipairs(strips) do f.Visible = false end
end
local function glitchScreen(t)
	local start = clock
	while clock - start < t do
		if stopped then error("SKIP") end
		for _, f in ipairs(strips) do
			f.Visible = math.random() > .3
			f.Size = UDim2.fromScale(math.random(30, 100) / 100, math.random(1, 7) / 100)
			f.Position = UDim2.fromScale(math.random(0, 50) / 100, math.random())
			f.BackgroundColor3 = glitchColors[math.random(1, 4)]
			f.BackgroundTransparency = math.random(2, 6) / 10
		end
		wait_(.05)
	end
	hideStrips()
end

-- ===== CAMERA THEO DÕI =====
local followConn = RunService.RenderStepped:Connect(function(dt)
	if follow then
		local ok, cf = pcall(follow)
		if ok and cf then
			cam.CFrame = cam.CFrame:Lerp(cf, math.clamp(dt * 14, 0, 1))
			if shake > 0 then
				cam.CFrame = cam.CFrame * CFrame.new((math.random() - .5) * shake, (math.random() - .5) * shake, 0)
				shake = math.max(shake - dt * 2.5, 0)
			end
		end
	end
end)

local idleConn = RunService.Heartbeat:Connect(function()
	for _, a in ipairs(cast) do
		if a.m and a.m.Parent and not a.busy then
			setJoint(a, "Waist", math.sin(clock * 2 + a.seed) * 1.5)
		end
	end
end)

local function chapter(titleText, hour, bright)
	fade(true)
	sys.Visible = false
	sub.Text = ""
	closetView(false)
	hideStrips()
	follow, orbit = nil, nil
	shake = 0
	G.token = G.token + 1
	cam.FieldOfView = oldFov
	for _, c in ipairs(set:GetChildren()) do c:Destroy() end
	cast, flaps = {}, {}
	Lighting.ClockTime = hour
	if bright then brightRoom() else darkHotel() end
	card(titleText)
end

local function burst(pos, color, size)
	for i = 1, 3 do
		local b = ball(1, pos, i == 1 and Color3.new(1, 1, 1) or color, Enum.Material.Neon)
		tween(b, .3 + i * .15, {Size = Vector3.one * size * i / 2, Transparency = 1})
		Debris:AddItem(b, 1.5)
	end
	for _ = 1, 8 do
		local d = part(Vector3.one * math.random(3, 9) / 10, pos, color, Enum.Material.Neon)
		local dir = Vector3.new(math.random(-10, 10), math.random(-2, 10), math.random(-10, 10))
		tween(d, .7, {Position = pos + dir * size / 10, Transparency = 1})
		Debris:AddItem(d, 1.2)
	end
end

local function smoke(pos, col, size)
	local s = size or 3
	local p = ball(s, pos + Vector3.new(math.random(-2, 2), math.random(-2, 2), math.random(-2, 2)), col, Enum.Material.SmoothPlastic)
	p.Transparency = .3
	tween(p, .8, {Transparency = 1, Size = Vector3.one * s * 2})
	Debris:AddItem(p, 1)
end

-- ===== XÂY DỰNG KHÁCH SẠN =====
local D = {}
local WALL, FLOORC, TRIM = C(96, 64, 50), C(72, 38, 36), C(44, 27, 22)
local WOOD, FAB, METAL = Enum.Material.Wood, Enum.Material.Fabric, Enum.Material.Metal

function D.label(p, text, color, w, h, off, onTop)
	local g = Instance.new("BillboardGui")
	g.Size, g.AlwaysOnTop, g.StudsOffset = UDim2.fromOffset(w or 240, h or 34), onTop == true, off or Vector3.new(0, 3, 0)
	g.Parent = p
	local l = Instance.new("TextLabel", g)
	l.Size, l.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	l.TextColor3, l.TextStrokeTransparency = color or Color3.new(1, 1, 1), 0
	l.Font, l.TextSize, l.Text = Enum.Font.GothamBold, 20, text
	return l
end

function D.lampOn(lp)
	lp.on = true
	lp.light.Enabled = true
	lp.bulb.Material = Enum.Material.Neon
	lp.bulb.Color = C(255, 214, 140)
end
function D.lampOff(lp)
	lp.on = false
	lp.light.Enabled = false
	lp.bulb.Material = Enum.Material.SmoothPlastic
	lp.bulb.Color = C(40, 34, 30)
end
function D.allLamps(r, on)
	for _, lp in ipairs(r.lamps) do
		if on then D.lampOn(lp) else D.lampOff(lp) end
	end
end
function D.popLamps(r, z, forward)
	for _, lp in ipairs(r.lamps) do
		if lp.on and ((forward and lp.z <= z + 10) or (not forward and lp.z >= z - 10)) then
			D.lampOff(lp)
		end
	end
end

local function flicker(r, t)
	local start = clock
	while clock - start < t do
		if stopped then error("SKIP") end
		D.allLamps(r, math.random() > .5)
		wait_(.06 + math.random() * .12)
	end
	D.allLamps(r, true)
end

function D.sconce(r, side, z, range)
	part(Vector3.new(.6, 1.6, .6), V(side * (r.W / 2 - .5), 8, z), C(150, 120, 60), METAL)
	local bulb = ball(1.3, V(side * (r.W / 2 - 1.3), 8.8, z), C(255, 214, 140), Enum.Material.Neon)
	local l = Instance.new("PointLight", bulb)
	l.Range, l.Color, l.Brightness = range or 26, C(255, 205, 140), 1.2
	table.insert(r.lamps, {bulb = bulb, light = l, z = z, on = true})
end

-- hành lang khách sạn: sàn, trần, tường, cửa ở cuối, đèn tường
function D.hall(L, W, H, style)
	style = style or {}
	local r = {L = L, W = W, H = H, lamps = {}}
	r.dec = Instance.new("Folder")
	r.dec.Parent = set
	local wall = style.wall or WALL
	r.floor = part(Vector3.new(W, 1, L + 20), V(0, -.5, L / 2), style.floor or FLOORC, FAB)
	r.ceil = part(Vector3.new(W, 1, L + 20), V(0, H + .5, L / 2), C(38, 26, 22), WOOD)
	part(Vector3.new(1, H, L + 20), V(-W / 2 - .5, H / 2, L / 2), wall, WOOD)
	part(Vector3.new(1, H, L + 20), V(W / 2 + .5, H / 2, L / 2), wall, WOOD)
	part(Vector3.new(W + 2, H, 1), V(0, H / 2, -10.5), wall, WOOD)
	part(Vector3.new(W + 2, H, 1), V(0, H / 2, L + 10.5), wall, WOOD)
	local dw = 3
	local sw = W / 2 - dw
	part(Vector3.new(sw, H, 1), V(-(dw + sw / 2), H / 2, L), wall, WOOD)
	part(Vector3.new(sw, H, 1), V(dw + sw / 2, H / 2, L), wall, WOOD)
	part(Vector3.new(dw * 2, H - 9, 1), V(0, 9 + (H - 9) / 2, L), wall, WOOD)
	part(Vector3.new(7, .1, L + 10), V(0, .05, L / 2 - 5), C(110, 30, 38), FAB)
	local step = style.step or 12
	for _, s in ipairs({-1, 1}) do
		part(Vector3.new(.5, 1.2, L + 20), V(s * (W / 2 - .25), .6, L / 2), TRIM, WOOD)
		part(Vector3.new(.5, .8, L + 20), V(s * (W / 2 - .25), H - .4, L / 2), TRIM, WOOD)
		for z = 6, L - 6, step do
			part(Vector3.new(.5, H - 2, .8), V(s * (W / 2 - .25), H / 2, z), C(70, 45, 35), WOOD)
		end
	end
	local ls = style.lampStep or 24
	local side = 1
	for z = 8, L - 6, ls do
		D.sconce(r, side, z, style.range)
		side = -side
	end
	return r
end

function D.door(r, number, par)
	local z, d = r.L, {}
	part(Vector3.new(.9, 9.6, 1.6), V(-3.45, 4.8, z), TRIM, WOOD, par)
	part(Vector3.new(.9, 9.6, 1.6), V(3.45, 4.8, z), TRIM, WOOD, par)
	part(Vector3.new(7.8, .9, 1.6), V(0, 9.45, z), TRIM, WOOD, par)
	d.hinge = V(-3, 0, z - .2)
	d.closed = CFrame.new(d.hinge) * CFrame.new(3, 4.5, 0)
	d.panel = part(Vector3.new(6, 9, .6), d.closed.Position, C(130, 84, 52), WOOD, par)
	d.panel.CFrame = d.closed
	local plate = part(Vector3.new(4, 1.6, .4), V(0, 11.4, z - .8), C(30, 22, 18), METAL, par)
	d.label = D.label(plate, string.format("%03d", number), C(255, 220, 130), 120, 36, Vector3.new(0, 0, -.5))
	function d.open(t)
		tween(d.panel, t or .7, {CFrame = CFrame.new(d.hinge) * CFrame.Angles(0, math.rad(-95), 0) * CFrame.new(3, 4.5, 0)})
	end
	function d.close(t)
		tween(d.panel, t or .3, {CFrame = d.closed})
	end
	return d
end

-- tủ quần áo để trốn (mở về phía giữa hành lang)
function D.closet(px, z, side, par)
	local c = {side = side, z = z, x = px}
	local col, front = C(104, 68, 42), C(128, 86, 54)
	part(Vector3.new(4, .6, 6), V(px, 10.2, z), col, WOOD, par)
	part(Vector3.new(4, .6, 6), V(px, .3, z), col, WOOD, par)
	part(Vector3.new(.4, 10, 6), V(px + side * 1.8, 5, z), col, WOOD, par)
	part(Vector3.new(4, 10, .4), V(px, 5, z - 2.8), col, WOOD, par)
	part(Vector3.new(4, 10, .4), V(px, 5, z + 2.8), col, WOOD, par)
	c.l = part(Vector3.new(.4, 9.6, 2.65), V(px - side * 1.8, 5.2, z - 1.45), front, WOOD, par)
	c.r = part(Vector3.new(.4, 9.6, 2.65), V(px - side * 1.8, 5.2, z + 1.45), front, WOOD, par)
	for i = -2, 2 do
		part(Vector3.new(.2, 8, .25), V(px - side * 2.05, 5.2, z + i), C(70, 44, 28), WOOD, par)
	end
	return c
end
function D.openCloset(c, on)
	tween(c.l, .4, {Transparency = on and 1 or 0})
	tween(c.r, .4, {Transparency = on and 1 or 0})
end

function D.drawer(r, side, z, par)
	local d = {side = side, z = z}
	local x = side * (r.W / 2 - 1.8)
	part(Vector3.new(3, 3.4, 5.6), V(x, 1.7, z), C(100, 66, 40), WOOD, par)
	part(Vector3.new(3.4, .4, 6), V(x, 3.6, z), C(120, 80, 48), WOOD, par)
	d.front = part(Vector3.new(.4, 1.2, 4.4), V(x - side * 1.55, 2.4, z), C(150, 100, 60), WOOD, par)
	d.home = d.front.Position
	d.top = V(x, 4.3, z)
	d.coins = {}
	return d
end
function D.openDrawer(d)
	tween(d.front, .4, {Position = d.home + Vector3.new(-d.side * 1.8, 0, 0)})
	for _, c in ipairs(d.coins) do c.Transparency = 0 end
	wait_(.5)
end
function D.coin(pos, par)
	local p = part(Vector3.new(.3, 1.3, 1.3), pos, C(255, 205, 40), Enum.Material.Neon, par)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- bày đồ trong phòng theo "kế hoạch"
function D.dress(r, plan)
	if r.dec then r.dec:Destroy() end
	r.dec = Instance.new("Folder")
	r.dec.Parent = set
	local info = {drawers = {}, closets = {}}
	for _, it in ipairs(plan) do
		if it.k == "paint" then
			part(Vector3.new(.3, 4, 3.4), V(it.side * (r.W / 2 - .2), 7, it.z), C(math.random(60, 200), math.random(60, 200), math.random(60, 200)), WOOD, r.dec)
			part(Vector3.new(.2, 3, 2.4), V(it.side * (r.W / 2 - .35), 7, it.z), C(math.random(120, 255), math.random(120, 255), math.random(120, 255)), Enum.Material.SmoothPlastic, r.dec)
		elseif it.k == "drawer" then
			local d = D.drawer(r, it.side, it.z, r.dec)
			for i = 1, it.coins or 0 do
				local c = D.coin(d.top + Vector3.new(0, .3, (i - 1.5) * 1.6), r.dec)
				c.Transparency = 1
				table.insert(d.coins, c)
			end
			table.insert(info.drawers, d)
		elseif it.k == "closet" then
			table.insert(info.closets, D.closet(it.side * (r.W / 2 - 2.2), it.z, it.side, r.dec))
		end
	end
	return info
end

-- thang máy ở cuối sảnh
function D.elevator()
	local e = {}
	local m = C(150, 150, 165)
	part(Vector3.new(.6, 11, 10), V(-5.3, 5.5, -5), m, METAL)
	part(Vector3.new(.6, 11, 10), V(5.3, 5.5, -5), m, METAL)
	part(Vector3.new(10.6, 11, .6), V(0, 5.5, -10), m, METAL)
	local roof = part(Vector3.new(10.6, .6, 10), V(0, 11, -5), m, METAL)
	local li = Instance.new("PointLight", roof)
	li.Range, li.Color, li.Brightness = 18, C(255, 245, 220), 1.4
	e.l = part(Vector3.new(2.6, 10, .5), V(-1.3, 5, 0), C(190, 190, 200), METAL)
	e.r = part(Vector3.new(2.6, 10, .5), V(1.3, 5, 0), C(190, 190, 200), METAL)
	local sign = part(Vector3.new(6, 1.4, .3), V(0, 10.8, -.4), C(20, 20, 25), METAL)
	D.label(sign, "HOTEL+", C(255, 225, 140), 160, 34, Vector3.new(0, 0, -.4))
	function e.open()
		tween(e.l, 1, {Position = e.l.Position + Vector3.new(-2.6, 0, 0)})
		tween(e.r, 1, {Position = e.r.Position + Vector3.new(2.6, 0, 0)})
		wait_(1.1)
	end
	return e
end

-- phòng ngủ thật của main (có máy tính, tủ quần áo)
function D.bedroom()
	local r = {}
	part(Vector3.new(34, 1, 34), V(0, -.5, 0), C(150, 110, 75), WOOD)
	part(Vector3.new(34, 18, 1), V(0, 9, 17.5), C(88, 104, 140), FAB)
	part(Vector3.new(1, 18, 34), V(-17.5, 9, 0), C(84, 98, 135), FAB)
	part(Vector3.new(1, 18, 34), V(17.5, 9, 0), C(84, 98, 135), FAB)
	part(Vector3.new(36, 18, 1), V(0, 9, -17.5), C(88, 104, 140), FAB)
	part(Vector3.new(34, 1, 34), V(0, 18.5, 0), C(230, 230, 235), Enum.Material.SmoothPlastic)
	local lamp = part(Vector3.new(3, .4, 3), V(0, 17.8, 0), C(255, 250, 230), Enum.Material.Neon)
	local li = Instance.new("PointLight", lamp)
	li.Range, li.Color, li.Brightness = 40, C(255, 245, 225), 1.2
	part(Vector3.new(12, .8, 6), V(0, 5, 13), C(130, 90, 55), WOOD)
	for _, dx in ipairs({-5.4, 5.4}) do
		part(Vector3.new(.8, 5, .8), V(dx, 2.5, 13), C(100, 70, 40), WOOD)
	end
	part(Vector3.new(1, 1.4, 1), V(0, 5.9, 14.5), C(40, 40, 46), METAL)
	r.monitor = part(Vector3.new(7, 4.4, .5), V(0, 8.6, 14.8), C(25, 25, 30), METAL)
	r.screen = part(Vector3.new(6.4, 3.8, .2), V(0, 8.6, 14.5), C(20, 45, 80), Enum.Material.Neon)
	r.screenLabel = D.label(r.screen, "DOORS", C(255, 230, 160), 200, 40, Vector3.new(0, 0, -.5))
	part(Vector3.new(4, .3, 1.4), V(0, 5.55, 11.2), C(60, 60, 66), Enum.Material.SmoothPlastic)
	part(Vector3.new(4, .6, 4), V(0, 2.6, 7.4), C(60, 70, 110), FAB)
	part(Vector3.new(4, 4, .5), V(0, 4.9, 5.6), C(60, 70, 110), FAB)
	part(Vector3.new(12, 2, 20), V(-9, 1.2, -6), C(110, 70, 40), WOOD)
	part(Vector3.new(11, 1.4, 19), V(-9, 2.6, -6), C(235, 235, 245), FAB)
	r.closet = D.closet(-14.9, 10, -1)
	return r
end

-- ===== NHÂN VẬT VÀ QUÁI =====
local Ch = {}

local function mkHero()
	local h = upgrade(actor(myChar), me.DisplayName, C(255, 220, 90))
	G.hero = h
	return h
end

local function flashlight(a)
	local body = a:wear(Vector3.new(.5, .5, 1.2), C(60, 60, 70), Vector3.new(1.6, -1.8, -1.2), METAL)
	if not body then return nil end
	local sl = Instance.new("SpotLight")
	sl.Range, sl.Angle, sl.Brightness, sl.Face = 46, 70, 2.5, Enum.NormalId.Front
	sl.Color = C(255, 240, 200)
	sl.Parent = body
	return body
end

local function flash(col)
	fader.BackgroundColor3 = col or Color3.new(1, 1, 1)
	fader.BackgroundTransparency = 0
	tween(fader, .6, {BackgroundTransparency = 1})
	wait_(.7)
	fader.BackgroundColor3 = Color3.new()
end

-- Seek: nhân vật đen thui, không mặt, không áo
local function mkSeek(x, z, lx, lz)
	fireEntity("Seek")
	local a = upgrade(actor(myChar), "Seek", C(255, 70, 70))
	for _, d in ipairs(a.m:GetDescendants()) do
		if d:IsA("Decal") or d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") or d:IsA("BodyColors") or d:IsA("CharacterMesh") then
			d:Destroy()
		end
	end
	a:tint(C(5, 5, 5))
	a:place(x, z, lx, lz)
	-- thay thân Seek bằng workspace.vyvyshaula (đáy model chạm sàn như nhân vật)
	a.skin = makeSkin("Seek", a.root, {floor = a.h, hide = a.m})
	return a
end

local function fadeOut(a, t)
	for _, d in ipairs(a.m:GetDescendants()) do
		if d:IsA("BasePart") then tween(d, t, {Transparency = 1}) end
	end
	if a.skin then a.skin.fade(t) end
end

-- Figure: một khối nâu đi loanh quanh
local function mkFigure(x, z)
	fireEntity("Figure")
	local fig = {alert = nil, manual = false}
	fig.p = part(Vector3.new(7, 13, 7), V(x, 6.5, z), C(112, 70, 38), WOOD)
	fig.p.Name = "Figure"
	fig.skin = makeSkin("Figure", fig.p, {hide = fig.p})
	D.label(fig.p, "Figure", C(255, 190, 120), 140, 30, Vector3.new(0, 8.5, 0), true)
	function fig:moveTo(tx, tz, spd)
		self.manual = true
		while true do
			if stopped then error("SKIP") end
			local pos = self.p.Position
			local d = Vector3.new(tx - pos.X, 0, tz - pos.Z)
			if d.Magnitude < .8 then break end
			local dt = RunService.Heartbeat:Wait() * speed
			local mv = d.Unit * math.min(spd * dt, d.Magnitude)
			local np = Vector3.new(pos.X + mv.X, O.Y + 6.5 + math.abs(math.sin(clock * 6)) * .3, pos.Z + mv.Z)
			self.p.CFrame = CFrame.lookAt(np, np + d.Unit) * CFrame.Angles(0, 0, math.sin(clock * 6) * .04)
		end
	end
	function fig:look(lx, lz, t)
		local pos = self.p.Position
		tween(self.p, t or .5, {CFrame = CFrame.lookAt(pos, Vector3.new(lx, pos.Y, lz))})
		wait_(t or .5)
	end
	function fig:sway(t)
		local t0 = clock
		while clock - t0 < t do
			if stopped then error("SKIP") end
			self.p.CFrame = CFrame.new(self.p.Position) * CFrame.Angles(0, math.sin((clock - t0) * 2.4) * 1.3, 0)
			RunService.Heartbeat:Wait()
		end
	end
	return fig
end

local function figurePatrol(fig, pts, token)
	task.spawn(function()
		local i = 1
		while G.token == token and not stopped do
			if fig.manual then
				RunService.Heartbeat:Wait()
			else
				local tx, tz = pts[i][1], pts[i][2]
				if fig.alert then tx, tz = fig.alert[1], fig.alert[2] end
				local pos = fig.p.Position
				local d = Vector3.new(tx - pos.X, 0, tz - pos.Z)
				if d.Magnitude < 1.2 then
					if fig.alert then fig.alert = nil else i = i % #pts + 1 end
					local t0 = clock
					while clock - t0 < 1.8 and G.token == token and not fig.manual do
						fig.p.CFrame = CFrame.new(fig.p.Position) * CFrame.Angles(0, math.sin((clock - t0) * 2.2) * 1.2, 0)
						RunService.Heartbeat:Wait()
					end
				else
					local dt = RunService.Heartbeat:Wait() * speed
					local mv = d.Unit * math.min((fig.alert and 18 or 7.5) * dt, d.Magnitude)
					local np = Vector3.new(pos.X + mv.X, O.Y + 6.5 + math.abs(math.sin(clock * 6)) * .3, pos.Z + mv.Z)
					fig.p.CFrame = CFrame.lookAt(np, np + d.Unit)
				end
			end
		end
	end)
end

-- ===== TRỐN TỦ =====
local function closetEnter(hero, c)
	D.openCloset(c, true)
	wait_(.3)
	hero:walk(c.x, c.z, 1.1)
	D.openCloset(c, false)
	wait_(.3)
end

local function closetPeek(hero, c, lookZ, lookX)
	hero.stash = hero.root.CFrame
	hero.root.CFrame = hero.root.CFrame + Vector3.new(0, -300, 0)
	D.openCloset(c, true)
	closetView(true)
	follow, orbit = nil, nil
	cam.CFrame = CFrame.lookAt(V(c.x + c.side * 1.5, 5.4, c.z), V(lookX or 0, 5.2, lookZ or (c.z + 8)))
end

local function closetLeave(hero, c)
	closetView(false)
	if hero.stash then
		hero.root.CFrame = hero.stash
		hero.stash = nil
	end
	D.openCloset(c, true)
	wait_(.4)
	hero:walk(c.exitX or (c.side * 3.5), c.z, .9)
	D.openCloset(c, false)
end

-- ===== RUSH: MỘT KHỐI ĐEN VUÔNG, KHÔNG CÓ HÌNH GÌ KHÁC =====
local function rushPass(r, z0, z1, dur, camShake)
	fireEntity("Rush") -- kích hoạt remote ngay trước khi Rush xuất hiện
	local cube = part(Vector3.new(9, 9, 9), V(0, 5.2, z0), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic)
	cube.Name = "Rush"
	local dir = z1 > z0 and 1 or -1
	-- thay cục đen bằng workspace.vyvyshaula (nếu không có model thì giữ cục đen cũ)
	local sk = makeSkin("Rush", cube, {face = dir > 0 and FLIP or nil, manual = true, hide = cube})
	if not sk then
		local hl = Instance.new("Highlight")
		hl.FillColor, hl.FillTransparency = Color3.new(0, 0, 0), 0
		hl.OutlineColor, hl.OutlineTransparency = C(150, 150, 165), .35
		hl.Parent = cube
	end
	local base = cam.CFrame
	local start = clock
	while clock - start < dur do
		if stopped then
			cube:Destroy()
			if sk then sk.destroy() end
			error("SKIP")
		end
		local z = z0 + (z1 - z0) * ((clock - start) / dur)
		cube.CFrame = CFrame.new(V(0, 5.2 + math.sin(clock * 50) * .25, z)) * CFrame.Angles(0, 0, math.sin(clock * 40) * .04)
		if sk then sk.update() end
		smoke(V(0, 5, z - dir * 6), C(8, 8, 8), 4)
		D.popLamps(r, z, dir > 0)
		if camShake then
			cam.CFrame = base * CFrame.new((math.random() - .5) * camShake, (math.random() - .5) * camShake, 0)
		end
		RunService.RenderStepped:Wait()
	end
	cube:Destroy()
	if sk then sk.destroy() end
	cam.CFrame = base
end

-- ===== AMBUSH: KHỐI XANH LÁ, GLITCH ĐEN TÍM =====
local glyphs = {"#", "@", "%", "&", "?", "/", "▒", "▓", "0", "1"}
local function glitchText(s)
	local out = ""
	for i = 1, #s do
		out = out .. (math.random() < .35 and glyphs[math.random(1, #glyphs)] or s:sub(i, i))
	end
	return out
end

local function ambushPass(r, z0, z1, dur, camShake)
	fireEntity("Ambush") -- kích hoạt remote ngay trước khi Ambush xuất hiện
	local main = part(Vector3.new(8, 8, 8), V(0, 5, z0), C(40, 255, 90), Enum.Material.Neon)
	main.Name = "Ambush"
	local sk = makeSkin("Ambush", main, {face = z1 > z0 and FLIP or nil, manual = true, hide = main})
	local tag = D.label(main, "AMBUSH", C(120, 255, 150), 160, 30, Vector3.new(0, 6, 0), true)
	local ghosts = {}
	for i = 1, 5 do
		local g = part(Vector3.new(8, 8, 8), main.Position, i % 2 == 0 and C(10, 0, 15) or C(150, 50, 230), Enum.Material.Neon)
		g.Transparency = .3
		ghosts[i] = g
	end
	local base = cam.CFrame
	local dir = z1 > z0 and 1 or -1
	local start = clock
	task.spawn(glitchScreen, math.max(dur, .8))
	while clock - start < dur do
		if stopped then
			main:Destroy()
			if sk then sk.destroy() end
			for _, g in ipairs(ghosts) do g:Destroy() end
			error("SKIP")
		end
		local z = z0 + (z1 - z0) * ((clock - start) / dur)
		local center = V(0, 5 + math.sin(clock * 55) * .4, z)
		main.CFrame = CFrame.new(center)
		if sk then sk.update() end
		local roll = math.random()
		main.Color = roll < .12 and C(10, 0, 15) or (roll < .24 and C(150, 50, 230) or C(40, 255, 90))
		for _, g in ipairs(ghosts) do
			g.CFrame = CFrame.new(center + Vector3.new((math.random() - .5) * 5, (math.random() - .5) * 4, (math.random() - .5) * 9))
			g.Size = Vector3.new(math.random(30, 120) / 10, math.random(10, 100) / 10, math.random(30, 110) / 10)
			-- có skin thì khối nhiễu mờ hơn để không che model
			g.Transparency = (sk and .65 or .15) + math.random() * (sk and .3 or .5)
		end
		tag.Text = glitchText("AMBUSH")
		smoke(V(0, 5, z - dir * 6), roll < .5 and C(30, 0, 40) or C(30, 200, 80), 3)
		D.popLamps(r, z, dir > 0)
		if camShake then
			cam.CFrame = base * CFrame.new((math.random() - .5) * camShake, (math.random() - .5) * camShake, 0)
		end
		RunService.RenderStepped:Wait()
	end
	main:Destroy()
	if sk then sk.destroy() end
	for _, g in ipairs(ghosts) do g:Destroy() end
	cam.CFrame = base
end

-- ===== HÀNH LANG MỚI =====
local function newHall(len, no, lampStep)
	local r = D.hall(len, 24, 14, {lampStep = lampStep or 22})
	r.door = D.door(r, no + 1)
	return r
end

-- nhặt vàng
local function collect(hero, coin, amount)
	local cx, cz = coin.Position.X, coin.Position.Z
	hero:walk(cx * .75, cz, 1.2)
	hero:crouch(.4)
	tween(coin, .5, {Position = hero.root.Position + Vector3.new(0, 3, 0), Transparency = 1})
	setGold(gold + amount)
	popup(hero.root.Position + Vector3.new(0, 5, 0), "+" .. amount .. " vàng", C(255, 215, 60))
	wait_(.3)
end

-- qua cửa: đi tới cửa, mở cửa, đổi sang phòng kế tiếp
local function hop(hero, r, nextNo, plan)
	hero:walk(0, r.L - 3, 2.2)
	r.door.open(.7)
	wait_(.7)
	hero:walk(0, r.L + 5, 1.4)
	tween(fader, .35, {BackgroundTransparency = 0})
	wait_(.4)
	r.door.close(.01)
	setRoom(nextNo)
	r.door.label.Text = string.format("%03d", nextNo + 1)
	D.allLamps(r, true)
	local info = D.dress(r, plan or {})
	hero:place(0, 4, 0, r.L)
	tween(fader, .35, {BackgroundTransparency = 1})
	wait_(.4)
	return info
end

-- =================================================
-- ĐỘNG CƠ CẢNH SEEK RƯỢT ĐUỔI
-- =================================================
local LANES = {left = -7, mid = 0, right = 7}

local OBS = {
	{z = 90, k = "jump"}, {z = 135, k = "jump"},
	{z = 185, k = "lane", block = -1}, {z = 230, k = "lane", block = 1},
	{z = 285, k = "chandelier"},
	{z = 350, k = "slide"}, {z = 410, k = "jump"}, {z = 460, k = "lane", block = 0},
	{z = 545, k = "stumble"}, {z = 600, k = "lane", block = -1}, {z = 650, k = "jump"}, {z = 695, k = "lane", block = 1},
	{z = 745, k = "lane", block = 0}, {z = 785, k = "lane", block = -1}, {z = 825, k = "lane", block = 1}, {z = 865, k = "jump"},
	{z = 960, k = "jump"}, {z = 1010, k = "lane", block = 0}, {z = 1065, k = "slide"}, {z = 1115, k = "jump"}, {z = 1160, k = "lane", block = -1},
}

local QUIPS = {
	{z = 60, who = "hero", text = "Chạy! Chạy! Chân ơi đừng bỏ tui!"},
	{z = 150, who = "hero", text = "Cái bàn hồi nãy là bàn thật hay hộp gỗ vậy?!"},
	{z = 260, who = "hero", text = "Đồ họa xấu mà chạy nhanh dữ vậy trời!"},
	{z = 330, who = "seek", text = "(gầm gừ trong bóng tối)"},
	{z = 480, who = "hero", text = "Tui không nhìn lại đâu, tui không nhìn đâu!"},
	{z = 640, who = "hero", text = "Đèn tắt hết rồi! Ai đổ tiền điện giùm tui!"},
	{z = 820, who = "hero", text = "Mày chạy mệt không? Tui sắp mệt rồi nè!"},
	{z = 1000, who = "hero", text = "Cửa kìa! Cố lên, cố lên cái chân tui!"},
	{z = 1150, who = "hero", text = "MỞ RA! MỞ RA! MỞ RA!"},
}

local ch = {}
local function chaseReset(hero, seek, hall)
	ch = {hero = hero, seek = seek, hall = hall, hz = 40, x = 0, sx = 0, lane = "mid",
		jt = nil, slideT = nil, stumbleT = nil, extra = 0, extraT = 0,
		idx = 1, sIdx = 1, lampIdx = 1, qIdx = 1, last = clock, lastFx = 0, alt = 1, quipUntil = 0, doorOpen = false}
end

local function burstSafe(pos, color, size)
	burst(pos, color, size)
	shake = math.max(shake, .8)
end

local function pickLane(block)
	if block == -1 then return "right" end
	if block == 1 then return "left" end
	ch.alt = -ch.alt
	return ch.alt > 0 and "right" or "left"
end

local function buildObstacles()
	for _, o in ipairs(OBS) do
		local z = o.z
		if o.k == "jump" then
			o.part = part(Vector3.new(22, 3.4, 3), V(0, 1.7, z), C(110, 72, 44), WOOD)
		elseif o.k == "lane" then
			local cx = o.block * 7
			o.part = part(Vector3.new(9, 12, 3), V(cx, 6, z), C(88, 58, 36), WOOD)
		elseif o.k == "slide" then
			o.part = part(Vector3.new(24, 1.6, 2), V(0, 4.6, z), C(90, 60, 38), WOOD)
		elseif o.k == "stumble" then
			o.part = part(Vector3.new(22, .8, 2), V(0, .4, z), C(150, 40, 40), FAB)
		end
	end
end

local function fireObstacle(o, spd)
	if o.k == "jump" then
		ch.jt = clock
	elseif o.k == "lane" then
		ch.lane = pickLane(o.block)
	elseif o.k == "slide" then
		ch.slideT = clock
	elseif o.k == "stumble" then
		ch.stumbleT = clock
		ch.extraT = 99
	elseif o.k == "chandelier" then
		local c = part(Vector3.new(9, 3, 9), V(0, 20, o.z), C(220, 190, 110), METAL)
		local li = Instance.new("PointLight", c)
		li.Range, li.Color, li.Brightness = 20, C(255, 220, 150), 1.5
		o.part = c
		tween(c, .5, {Position = V(0, 1.8, o.z)})
		task.delay(.5 / speed, function() burstSafe(V(0, 2, o.z), C(255, 220, 140), 18) end)
		ch.lane = pickLane(0)
	end
end

local function leadFor(o, spd)
	if o.k == "jump" then return spd * .42 end
	if o.k == "lane" then return 13 end
	if o.k == "slide" then return 6 end
	if o.k == "chandelier" then return 30 end
	return 0
end

local function setQuip(who, text)
	if who == "hero" then
		sub.Text = ch.hero.name .. ": " .. text
	else
		sub.Text = "Seek: " .. text
	end
	ch.quipUntil = clock + 2.8
end

local function chaseStep(z0, z1, spd, g0, g1)
	local now = clock
	local dt = math.max(now - ch.last, 0)
	ch.last = now
	local hero, seek = ch.hero, ch.seek
	local mult, rot = 1, CFrame.new()
	if ch.stumbleT then
		local k = (now - ch.stumbleT) / 1.0
		if k >= 1 then
			ch.stumbleT, ch.extraT = nil, 0
		else
			mult = .25
			rot = CFrame.Angles(-k * math.pi * 2, 0, 0)
			if k < .15 then ch.extraT = math.max((g0 + (g1 - g0) * .5) - 4.5, 0) end
		end
	end
	ch.hz = ch.hz + spd * mult * dt
	ch.x = ch.x + (LANES[ch.lane] - ch.x) * math.min(dt * 9, 1)
	local y = hero.h
	if ch.jt then
		local k = (now - ch.jt) / .8
		if k >= 1 then ch.jt = nil else y = y + math.sin(k * math.pi) * 5 end
	end
	local sliding = ch.slideT and now - ch.slideT < 1
	if sliding then y = y - 1.1 end
	local pos = V(ch.x, y, ch.hz)
	local sidestep = (LANES[ch.lane] - ch.x) * .5
	hero.root.CFrame = CFrame.lookAt(pos, pos + Vector3.new(sidestep, 0, 1)) * rot
	local sw = ch.jt and 25 or math.sin(now * 16) * 65
	setJoint(hero, "RightShoulder", -sw)
	setJoint(hero, "LeftShoulder", sw)
	setJoint(hero, "RightHip", sw)
	setJoint(hero, "LeftHip", -sw)
	setJoint(hero, "Waist", sliding and -55 or -10)
	-- Seek bám theo sau
	local p = math.clamp((ch.hz - z0) / math.max(z1 - z0, 1), 0, 1)
	local gap = g0 + (g1 - g0) * p
	ch.extra = ch.extra + (ch.extraT - ch.extra) * math.min(dt * 4, 1)
	local sz = math.min(ch.hz - math.max(gap - ch.extra, 3.5), ch.hall.L - 6)
	ch.sx = ch.sx + (ch.x - ch.sx) * math.min(dt * 5, 1)
	local spos = V(ch.sx, seek.h + math.abs(math.sin(now * 14)) * .5, sz)
	seek.root.CFrame = CFrame.lookAt(spos, spos + Vector3.new(0, 0, 1))
	local sw2 = math.sin(now * 14) * 55
	setJoint(seek, "RightShoulder", 85 + sw2 * .25)
	setJoint(seek, "LeftShoulder", 85 - sw2 * .25)
	setJoint(seek, "RightHip", sw2)
	setJoint(seek, "LeftHip", -sw2)
	-- chướng ngại vật
	while ch.idx <= #OBS and OBS[ch.idx].z - leadFor(OBS[ch.idx], spd) <= ch.hz do
		fireObstacle(OBS[ch.idx], spd)
		ch.idx = ch.idx + 1
	end
	while ch.sIdx <= #OBS and OBS[ch.sIdx].z < sz + 3 do
		local o = OBS[ch.sIdx]
		if o.part and o.part.Parent then
			burstSafe(o.part.Position, C(255, 150, 80), 16)
			o.part:Destroy()
		end
		ch.sIdx = ch.sIdx + 1
	end
	while ch.lampIdx <= #ch.hall.lamps and ch.hall.lamps[ch.lampIdx].z < sz - 6 do
		D.lampOff(ch.hall.lamps[ch.lampIdx])
		ch.lampIdx = ch.lampIdx + 1
	end
	while ch.qIdx <= #QUIPS and QUIPS[ch.qIdx].z <= ch.hz do
		setQuip(QUIPS[ch.qIdx].who, QUIPS[ch.qIdx].text)
		ch.qIdx = ch.qIdx + 1
	end
	if sub.Text ~= "" and now > ch.quipUntil then sub.Text = "" end
	if not ch.doorOpen and ch.hz > ch.hall.L - 36 then
		ch.doorOpen = true
		ch.hall.door.open(.4)
	end
	-- hiệu ứng: bụi, vệt đen, đường tốc độ
	if now - ch.lastFx > .08 then
		ch.lastFx = now
		smoke(V(ch.x, .8, ch.hz - 1), C(120, 110, 100), 1.6)
		smoke(V(ch.sx, 2, sz - 2), C(5, 5, 5), 3)
		local lx = math.random(-11, 11)
		local line = part(Vector3.new(.15, .15, 7), V(lx, math.random(1, 12), ch.hz + math.random(8, 30)), C(255, 240, 200), Enum.Material.Neon)
		line.Transparency = .4
		tween(line, .35, {Position = line.Position - Vector3.new(0, 0, 55), Transparency = 1})
		Debris:AddItem(line, .5)
	end
end

local function camFor(style)
	return function()
		local hp, sp = ch.hero.root.Position, ch.seek.root.Position
		local mid = (hp + sp) / 2
		if style == "front" then
			return CFrame.lookAt(hp + Vector3.new(4, 5.5, 18), mid + Vector3.new(0, 3, 0))
		elseif style == "side" then
			return CFrame.lookAt(Vector3.new(O.X - 10.5, O.Y + 6, mid.Z + 3), mid + Vector3.new(0, 3, 0))
		elseif style == "top" then
			return CFrame.lookAt(Vector3.new(O.X, O.Y + 19, hp.Z - 10), mid)
		elseif style == "low" then
			return CFrame.lookAt(hp + Vector3.new(-3, 1.4, 9), hp + Vector3.new(0, 3.5, 0))
		elseif style == "chase" then
			return CFrame.lookAt(sp + Vector3.new(0, 7, -15), hp + Vector3.new(0, 3, 4))
		end
		return CFrame.lookAt(hp + Vector3.new(math.sin(clock * 1.4) * 14, 6, math.cos(clock * 1.4) * 14), mid)
	end
end

local function chaseLeg(z1, spd, g0, g1, style)
	local z0 = ch.hz
	follow = camFor(style)
	ch.last = clock
	while ch.hz < z1 do
		if stopped then error("SKIP") end
		chaseStep(z0, z1, spd, g0, g1)
		RunService.RenderStepped:Wait()
	end
end

local function thought(a, text, t)
	sub.Text = a.name .. ": " .. text
	wait_(t or 2.6)
	sub.Text = ""
end

local function dashIn(hero, c)
	D.openCloset(c, true)
	hero:dash(c.x, c.z, 1.5)
	D.openCloset(c, false)
	wait_(.3)
end

-- =================================================
-- CHƯƠNG 0: CHƠI GAME VÀ CHÊ ĐỒ HỌA
-- =================================================
function Ch.c0()
	chapter("PHIM 2 - XUYÊN KHÔNG VÀO DOORS", 14, true)
	local r = D.bedroom()
	local hero = mkHero()
	hero:place(0, 6, 0, 14)
	hero:pose(75, 75, 80, 80, .1)
	hero.root.CFrame = hero.root.CFrame - Vector3.new(0, 1.6, 0)
	hero.busy = true
	setRoom(nil)
	setGold(nil)
	hud.Text = "☀ CHỦ NHẬT  |  14:03"
	shot(V(-10, 12, -2), V(0, 7, 12), V(8, 10, 0), 10)
	fade(false)
	narrate("Chủ nhật, hai giờ chiều. Đấng Sửa Chữ được nghỉ phép, và quyết định làm điều nguy hiểm nhất đời: chơi game.")
	talk(hero, "Doors hả? Nghe nói game này hù dữ lắm. Để tui coi thử.")
	talk(hero, "Khoan... cái hành lang này là cái hộp có hai cái đèn à?")
	talk(hero, "Đồ họa gì mà cái cửa là cục gạch, cái tủ là cục gỗ. Hồi nhỏ tui xếp lego còn đẹp hơn.")
	talk(hero, "Mà thôi, vô chơi thử. Cùng lắm chết một lần.")
	shot(V(-4, 9, 4), V(0, 8.6, 14.5), V(3, 9.5, 8), 7)
	narrate("Trên màn hình, dòng chữ nhấp nháy, như thể nó vừa nghe thấy lời chê.")
	r.screenLabel.Text = "ĐỒ HỌA XẤU?"
	task.spawn(glitchScreen, 3)
	talk(hero, "Ủa? Cái màn hình nó đọc được suy nghĩ của mình hả?")
	system("Phát hiện người chơi chê đồ họa 12 lần.\nĐang chuyển ký chủ vào trải nghiệm trực tiếp.\nGợi ý nhỏ: khi nghe tiếng gió rít, hãy nấp vào tủ.", 8)
	talk(hero, "Tủ? Tủ nào? Tui đâu có... á á á, cái gì kéo tui vậy!")
	hero:aura(C(120, 200, 255), 2)
	tween(hero.root, 1.8, {CFrame = CFrame.lookAt(V(0, 8.2, 13.6), V(0, 8.6, 16))}, Enum.EasingStyle.Quad)
	for i = 10, 3, -1 do
		pcall(function() hero.m:ScaleTo(i / 10) end)
		wait_(.12)
	end
	flash(C(255, 255, 255))
	narrate("Màn hình nuốt chửng Đấng Sửa Chữ. Chiếc ghế quay một vòng rồi đứng yên, trống không.")
end

-- =================================================
-- CHƯƠNG 1: HOTEL+ VÀ NHỮNG CÁNH CỬA ĐẦU TIÊN
-- =================================================
function Ch.c1()
	chapter("CHƯƠNG 1: HOTEL+", 0)
	local r = newHall(90, 0, 24)
	local el = D.elevator()
	local hero = mkHero()
	flashlight(hero)
	hero:place(0, -5, 0, 30)
	setRoom(0)
	setGold(0)
	hud.Text = "🏨 HOTEL+  |  SẢNH CHỜ"
	D.dress(r, {{k = "paint", side = -1, z = 30}, {k = "paint", side = 1, z = 52}})
	shot(V(-8, 7, 18), V(0, 5, -4), V(7, 8, 14), 7)
	fade(false)
	narrate("Tiếng 'ting'. Cửa thang máy mở ra, và Đấng Sửa Chữ bước vào một khách sạn không có nhân viên nào.")
	el.open()
	hero:walk(0, 14, 3)
	talk(hero, "Tui bị hút vô game thiệt hả? Tui còn chưa lưu game nữa!")
	talk(hero, "Cái sảnh này... bàn lễ tân đâu? Chỉ có mấy bức tranh với đèn vàng khè.")
	talk(hero, "Đồ họa ngoài đời còn tệ hơn trong game. Ông nào dựng cái khách sạn này vậy?")
	system("Chào mừng đến Hotel+.\nMục tiêu: đi qua các cánh cửa đánh số, tới cửa 100.\nGặp quái thì nấp vào tủ. Chúc may mắn.", 7)
	talk(hero, "Một trăm cái cửa? Tui đi bộ ra tiệm tạp hóa còn chưa tới hai trăm mét.")
	talk(hero, "Thôi, coi như đi tham quan khách sạn miễn phí. Vào thôi.")

	-- phòng 1
	local info = hop(hero, r, 1, {{k = "paint", side = -1, z = 20}, {k = "paint", side = 1, z = 65}, {k = "drawer", side = 1, z = 40, coins = 2}})
	hud.Text = "🏨 HOTEL+  |  PHÒNG 1"
	shot(V(-9, 8, -6), V(0, 4, 24), V(9, 8, -2), 8)
	talk(hero, "Cửa số một. Thiết kế thiên tài ghê, cứ số tăng dần.")
	hero:walk(0, 34, 3)
	talk(hero, "Cái ngăn kéo này nhìn đáng nghi. Game nào cũng giấu vàng trong ngăn kéo.")
	D.openDrawer(info.drawers[1])
	talk(hero, "Thấy chưa, tui đoán trúng phóc!")
	collect(hero, info.drawers[1].coins[1], 10)
	collect(hero, info.drawers[1].coins[2], 15)
	talk(hero, "Hai mươi lăm vàng. Không biết đổi ra tiền thật được bao nhiêu.")

	-- phòng 2: học cách trốn tủ
	info = hop(hero, r, 2, {{k = "paint", side = 1, z = 25}, {k = "drawer", side = -1, z = 30, coins = 1}, {k = "closet", side = -1, z = 60}})
	hud.Text = "🏨 HOTEL+  |  PHÒNG 2"
	shot(V(9, 9, -4), V(-4, 4, 40), V(-6, 8, 20), 8)
	hero:walk(0, 30, 3)
	D.openDrawer(info.drawers[1])
	collect(hero, info.drawers[1].coins[1], 20)
	hero:walk(-3, 52, 2.5)
	talk(hero, "Cái tủ này nhìn như cái hộp bánh quy khổng lồ.")
	system("Mẹo: Tủ là nơi an toàn duy nhất khi quái xuất hiện.\nChui vào tủ và nhìn qua các khe hở.", 6)
	talk(hero, "Để tui thử chui cho quen tay.")
	closetEnter(hero, info.closets[1])
	closetPeek(hero, info.closets[1], 40)
	narrate("Qua khe tủ, hành lang chỉ còn là những vạch sáng mỏng manh.")
	narrate("Cảm giác y hệt trốn mẹ lúc mẹ gọi dậy rửa chén.")
	closetLeave(hero, info.closets[1])
	talk(hero, "Chui tủ thì ổn. Chỉ mong đừng có thứ gì bắt tui chui hoài.")

	-- phòng 3: điềm báo
	info = hop(hero, r, 3, {{k = "paint", side = -1, z = 35}, {k = "paint", side = 1, z = 70}, {k = "drawer", side = 1, z = 50, coins = 2}})
	hud.Text = "🏨 HOTEL+  |  PHÒNG 3"
	shot(V(-9, 8, -6), V(0, 4, 40), V(9, 8, 0), 8)
	hero:walk(0, 44, 3)
	D.openDrawer(info.drawers[1])
	collect(hero, info.drawers[1].coins[1], 10)
	collect(hero, info.drawers[1].coins[2], 10)
	hero:walk(0, 70, 2)
	task.spawn(flicker, r, 2.2)
	talk(hero, "Đèn sao chớp chớp vậy? Tiền điện chưa đóng hả?")
	talk(hero, "Tự nhiên thấy lạnh sống lưng. Chắc tại cái khách sạn này không có máy sưởi.")
	narrate("Ở phía xa, tiếng gió rít nhỏ bắt đầu vang lên. Nhỏ thôi, nhưng ngày càng gần.")
end

-- =================================================
-- CHƯƠNG 2: RUSH
-- =================================================
function Ch.c2()
	chapter("CHƯƠNG 2: RUSH", 0)
	local r = newHall(110, 4)
	local info = D.dress(r, {{k = "paint", side = -1, z = 18}, {k = "drawer", side = 1, z = 30, coins = 2}, {k = "closet", side = -1, z = 62}, {k = "paint", side = 1, z = 85}})
	local c = info.closets[1]
	local hero = mkHero()
	flashlight(hero)
	hero:place(0, 4, 0, r.L)
	setRoom(4)
	setGold(gold)
	hud.Text = "🏨 HOTEL+  |  PHÒNG 4"
	shot(V(-9, 8, -6), V(0, 4, 30), V(9, 8, -2), 9)
	fade(false)
	narrate("Phòng bốn. Hành lang dài, một cái tủ ở giữa, và một cảm giác chẳng lành.")
	hero:walk(0, 26, 2.5)
	D.openDrawer(info.drawers[1])
	collect(hero, info.drawers[1].coins[1], 15)
	collect(hero, info.drawers[1].coins[2], 15)
	narrate("Đèn bắt đầu nhấp nháy. Từng bóng một.")
	task.spawn(flicker, r, 4)
	talk(hero, "Lại chập điện. Khách sạn này nên mời thợ điện đi.")
	system("CẢNH BÁO: RUSH ĐANG TỚI!\nNấp ngay vào tủ gần nhất!", 4)
	talk(hero, "Rush hả? Nghe tên là biết nhanh. Tui cũng đâu có sợ... KHOAN, NÓ NHANH THẬT À?!")
	narrate("Từ cuối hành lang, một tiếng rít kéo dài, như tàu hỏa lao vào hầm.")
	dashIn(hero, c)
	closetPeek(hero, c, c.z + 24)
	narrate("Trong khe tủ chỉ thấy hành lang tối om. Rồi đèn tắt phụt, từng bóng một.")
	rushPass(r, -70, r.L + 70, 1.4, 1.2)
	D.allLamps(r, true)
	wait_(.6)
	closetLeave(hero, c)
	talk(hero, "Hù... hết rồi hả? Cái gì vừa chạy qua vậy? Tui chỉ thấy cục đen.")
	talk(hero, "Một hình vuông màu đen. Không mắt, không miệng, không chi tiết nào. Đồ họa tiết kiệm tới mức này luôn hả?")
	talk(hero, "Mà nói thiệt... cái cục đen đó đi ngang mà tui rùng mình tới tận ngón chân.")
	system("Lưu ý: Rush có thể quay lại.\nĐừng chui ra quá sớm!", 4)
	talk(hero, "Quay lại?! Game ơi, mày giỡn hả?")
	task.spawn(flicker, r, 2)
	narrate("Gió rít lên lần nữa, lần này từ phía ngược lại.")
	dashIn(hero, c)
	wait_(.2)
	follow, orbit = nil, nil
	closetView(false)
	hero.stash = hero.root.CFrame
	hero.root.CFrame = hero.root.CFrame + Vector3.new(0, -300, 0)
	cam.CFrame = CFrame.lookAt(V(0, 5, 14), V(0, 5, 70))
	rushPass(r, r.L + 70, -70, 1.4, 1.5)
	flash(C(0, 0, 0))
	hero.root.CFrame = hero.stash
	hero.stash = nil
	D.allLamps(r, true)
	shot(V(8, 7, 30), V(-9, 5, 62), V(4, 7, 40), 6)
	D.openCloset(c, true)
	wait_(.5)
	hero:walk(-3.5, 62, .9)
	D.openCloset(c, false)
	talk(hero, "Hai lần liền! Tui chưa từng thấy ai chạy qua mà làm tắt hết bóng đèn như vậy. Đền điện đi bạn.")
	talk(hero, "Cái hộp đen đó mà gọi là quái vật. Dev này chắc xài chung một cục Part cho cả ngày.")
	talk(hero, "Nhưng thôi, tui hết dám cười. Đứng trúng đường nó là coi như bay màu.")
	narrate("Con số trên cánh cửa đã nhảy lên năm. Rush đi rồi, nhưng khách sạn thì còn rất nhiều bất ngờ.")
end

-- =================================================
-- CHƯƠNG 3: AMBUSH
-- =================================================
function Ch.c3()
	chapter("CHƯƠNG 3: AMBUSH", 0)
	local r = newHall(120, 26)
	local info = D.dress(r, {{k = "paint", side = 1, z = 20}, {k = "drawer", side = -1, z = 30, coins = 2}, {k = "closet", side = 1, z = 55}, {k = "closet", side = -1, z = 95}})
	local c = info.closets[1]
	local hero = mkHero()
	flashlight(hero)
	hero:place(0, 4, 0, r.L)
	setRoom(27)
	setGold(gold)
	hud.Text = "🏨 HOTEL+  |  PHÒNG 27"
	shot(V(-9, 8, -6), V(0, 4, 40), V(9, 8, -2), 9)
	fade(false)
	narrate("Phòng hai mươi bảy. Yên tĩnh. Yên tĩnh đến mức đáng ngờ.")
	hero:walk(0, 26, 2.5)
	D.openDrawer(info.drawers[1])
	collect(hero, info.drawers[1].coins[1], 20)
	collect(hero, info.drawers[1].coins[2], 25)
	talk(hero, "Tui có vàng, tui có đèn pin, tui còn chạy kịp Rush. Hôm nay tui đỉnh quá.")
	task.spawn(glitchScreen, 2.5)
	task.spawn(flicker, r, 2.5)
	talk(hero, "Ủa... sao đèn nháy màu xanh tím vậy? Cái màn hình bị hư hả?")
	system("CẢNH BÁO: AMBUSH!\nSẽ lao qua nhiều lần liên tiếp.\nKhông được chui ra khi chưa chắc chắn!", 5)
	talk(hero, "Nhiều lần? Con này là shipper giao hàng hả?")
	dashIn(hero, c)
	closetPeek(hero, c, c.z + 24)
	thought(hero, "Nín thở... nín thở...", 2.2)
	ambushPass(r, -70, r.L + 70, 1.2, 1.2)
	D.allLamps(r, true)
	thought(hero, "Một. Đi rồi hả? Cái gì xanh xanh tím tím vậy trời...", 3)
	narrate("Màn hình nhiễu như radio bắt sóng sai, và mùi điện cháy thoảng trong không khí.")
	ambushPass(r, r.L + 70, -70, 1.2, 1.2)
	D.allLamps(r, true)
	thought(hero, "Hai. Nó quay lại thiệt luôn.", 2.4)
	closetLeave(hero, c)
	talk(hero, "Chắc hết rồi... tui ra nhìn thử một cái...")
	task.spawn(glitchScreen, 1.5)
	task.spawn(flicker, r, 1.5)
	system("Ambush quay lại!", 2)
	talk(hero, "Ối! Tui chỉ ra coi thôi mà!")
	dashIn(hero, c)
	closetPeek(hero, c, c.z + 24)
	ambushPass(r, -70, r.L + 70, 1, 1.4)
	D.allLamps(r, true)
	thought(hero, "Ba. Tui không ra nữa đâu.", 2.4)
	ambushPass(r, r.L + 70, -70, 1, 1.4)
	D.allLamps(r, true)
	thought(hero, "Bốn... đủ rồi chứ! Tui đếm hết số rồi!", 3)
	system("Ambush đã rời đi.\nBạn an toàn. Phần thưởng: +50 vàng.", 4)
	setGold(gold + 50)
	closetLeave(hero, c)
	talk(hero, "Con này màu xanh lá, có nhiễu tím với đen, nhìn như màn hình bị hư card đồ họa.")
	talk(hero, "Rush là hộp đen, Ambush là hộp xanh. Dev chắc xài chung một cái Part, đổi màu thôi.")
	talk(hero, "Nhưng phải công nhận, hiệu ứng nhiễu nhìn có tâm. Cái này tui cho điểm cộng.")
	narrate("Cánh cửa tiếp theo đã hiện ra. Hành lang sâu hơn, và không khí lạnh hơn.")
end

-- =================================================
-- CHƯƠNG 4: SEEK RƯỢT ĐUỔI
-- =================================================
function Ch.c4()
	chapter("CHƯƠNG 4: SEEK", 0)
	local L = 1240
	local r = D.hall(L, 24, 22, {lampStep = 30, step = 20, range = 30})
	r.door = D.door(r, 43)
	buildObstacles()
	local hero = mkHero()
	flashlight(hero)
	local seek = mkSeek(0, -10, 0, 60)
	hero:place(0, 40, 0, L)
	seek.root.CFrame = CFrame.lookAt(V(0, -7, -10), V(0, -7, 60))
	setRoom(42)
	setGold(gold)
	hud.Text = "🏨 HOTEL+  |  PHÒNG 42"
	shot(V(-9, 8, 14), V(0, 4, 60), V(9, 9, 20), 9)
	fade(false)
	narrate("Phòng bốn mươi hai. Hành lang dài hơn bình thường, dài tới mức nhìn không thấy cuối.")
	hero:walk(0, 55, 4)
	talk(hero, "Hành lang này dài như đường quốc lộ. Ai thiết kế mà không tiếc đất vậy?")
	talk(hero, "Đồ họa thì xấu, mà làm hành lang thì chơi lớn. Chắc dev tiết kiệm ở chỗ khác.")
	narrate("Phía sau lưng, các bóng đèn bắt đầu tắt, từng cái một, nhanh dần.")
	for i = 1, 6 do
		D.lampOff(r.lamps[i])
		wait_(.35)
	end
	system("CẢNH BÁO: SEEK ĐÃ THỨC DẬY!\nChạy về phía cửa cuối hành lang.\nĐừng dừng lại. Đừng nhìn lại.", 6)
	talk(hero, "Seek? Là con nào nữa? Mà cái gì phía sau tui vậy...")
	shot(V(6, 6, 72), V(0, 5, -10), V(-3, 6, 30), 6)
	local sk = seek.root
	tween(sk, 1.8, {CFrame = CFrame.lookAt(V(0, seek.h, -10), V(0, seek.h, 60))})
	burst(V(0, 1, -10), C(10, 0, 10), 18)
	wait_(1.9)
	narrate("Từ sàn nhà, một bóng người đen kịt trồi lên. Không mặt, không áo, không chi tiết gì hết.")
	talk(hero, "Ơ... thằng nhân vật đen thui kia là ai? Nhìn như nhân vật chưa tô màu.")
	talk(hero, "Mấy người làm game quên đổ texture hả? Cái này nhìn giống bản nháp nộp bài trễ.")
	narrate("Bóng đen từ từ ngẩng đầu. Rồi nó cúi người xuống, như vận động viên trước vạch xuất phát.")
	talk(hero, "Khoan, sao nó lấy đà? Tui chưa có nói gì mà!")
	system("Seek bắt đầu rượt!\nChạy tới cuối hành lang. Chướng ngại vật sẽ xuất hiện.", 4)

	-- ===== CHẠY =====
	hero.busy, seek.busy = true, true
	chaseReset(hero, seek, r)
	tween(cam, .6, {FieldOfView = 82})
	chaseLeg(150, 26, 50, 22, "front")
	chaseLeg(330, 30, 22, 16, "side")
	chaseLeg(520, 30, 16, 12, "top")
	chaseLeg(700, 32, 12, 9, "low")
	chaseLeg(900, 33, 9, 8, "chase")
	chaseLeg(1180, 34, 8, 6, "orbit")
	chaseLeg(L + 8, 34, 6, 5, "front")

	-- ===== KẾT THÚC =====
	follow = nil
	sub.Text = ""
	tween(cam, .6, {FieldOfView = 70})
	r.door.close(.2)
	burstSafe(V(0, 5, L), C(255, 220, 140), 20)
	seek:pose(0, 0, 0, 0, .8)
	shot(V(7, 8, L - 34), V(0, 5, L - 6), V(4, 7, L - 22), 6)
	narrate("Cánh cửa đóng sầm. Seek khựng lại ngay trước ngưỡng cửa, hai tay buông xuống.")
	fadeOut(seek, 3)
	narrate("Rồi cái bóng đen tan vào bóng tối, như một vệt mực rớt xuống nước.")
	hero.busy = false
	hero:pose(0, 0, 0, 0, .3)
	hero.root.CFrame = CFrame.lookAt(V(0, hero.h, L + 10), V(0, hero.h, L - 10))
	setJoint(hero, "Waist", 0)
	shot(V(5, 7, L + 26), V(0, 4, L + 10), V(-3, 6, L + 20), 7)
	hero:crouch(2)
	talk(hero, "Hộc... hộc... Một ngàn hai trăm mét... tui chạy hết một ngàn hai trăm mét...")
	talk(hero, "Cái thằng đen thui đó, đồ họa thì xấu, nhưng chạy bộ thì không xấu chút nào.")
	talk(hero, "Không mặt, không áo, mà chạy nhanh hơn tui. Cái hạng gì mà vừa xấu vừa chăm tập thể dục vậy.")
	system("Bạn đã sống sót qua Seek.\nPhần thưởng: +100 vàng.", 4)
	setGold(gold + 100)
	talk(hero, "Khách sạn này cần có xe điện. Hoặc ít nhất là cái thang máy chạy cho Seek.")
	narrate("Con số trên cửa nhảy lên bốn mươi ba. Và trước mặt họ, một thư viện khổng lồ mở ra.")
end

-- =================================================
-- CHƯƠNG 5: THƯ VIỆN VÀ FIGURE
-- =================================================
local BOOKC = {C(150, 40, 40), C(40, 90, 150), C(60, 130, 70), C(200, 160, 50), C(110, 60, 140), C(180, 100, 40)}

local function shelf(x, z)
	part(Vector3.new(4, 16, 20), V(x, 8, z), C(80, 52, 34), WOOD)
	for _, face in ipairs({-1, 1}) do
		for lv = 1, 4 do
			for k = 0, 3 do
				part(Vector3.new(.8, 2.8, 4.2), V(x + face * 2.1, lv * 3.6 + .6, z - 7.5 + k * 5), BOOKC[math.random(1, #BOOKC)], Enum.Material.SmoothPlastic)
			end
		end
	end
end

local function glowBook(x, z)
	local b = part(Vector3.new(1, 3, 1.4), V(x, 6.5, z), C(255, 230, 120), Enum.Material.Neon)
	local li = Instance.new("PointLight", b)
	li.Range, li.Color, li.Brightness = 12, C(255, 230, 120), 1.2
	return b
end

local function buildLibrary(L)
	local lib = {}
	for _, x in ipairs({-30, -15, 0, 15, 30}) do
		for _, z in ipairs({14, 42, 70, 98}) do
			shelf(x, z)
		end
	end
	for _, gx in ipairs({-30, 0, 30}) do
		for _, gz in ipairs({20, 60, 100}) do
			local p = part(Vector3.new(6, .4, 6), V(gx, 25.6, gz), C(255, 235, 200), Enum.Material.Neon)
			local li = Instance.new("PointLight", p)
			li.Range, li.Color, li.Brightness = 45, C(255, 225, 180), 1
		end
	end
	lib.b1 = glowBook(-27.4, 42)
	lib.b2 = glowBook(12.4, 70)
	lib.b3 = glowBook(27.4, 98)
	lib.cA = D.closet(42.8, 114, 1)
	lib.cB = D.closet(-42.8, 114, -1)
	lib.cA.exitX, lib.cB.exitX = 37, -37
	lib.pad = part(Vector3.new(3, 4, .5), V(6, 5, L - 1), C(40, 40, 50), METAL)
	lib.padLabel = D.label(lib.pad, "🔒 ???", C(255, 120, 120), 130, 30, Vector3.new(0, 3, -.5))
	return lib
end

function Ch.c5()
	chapter("CHƯƠNG 5: THƯ VIỆN", 0)
	local L = 120
	local r = D.hall(L, 90, 26, {lampStep = 40, step = 30, range = 40})
	r.door = D.door(r, 51)
	local lib = buildLibrary(L)
	local hero = mkHero()
	flashlight(hero)
	hero:place(0, 0, 0, L)
	local fig = mkFigure(-38, 60)
	local pts = {{-38, 2}, {-38, 114}, {-22.5, 114}, {-22.5, 2}, {-7.5, 2}, {-7.5, 114}, {7.5, 114}, {7.5, 2}, {22.5, 2}, {22.5, 114}, {38, 114}, {38, 2}}
	figurePatrol(fig, pts, G.token)
	setRoom(50)
	setGold(gold)
	hud.Text = "🔇 ĐI NHẸ  |  FIGURE ĐANG TUẦN TRA"
	shot(V(-60, 42, -30), V(0, 6, 60), V(30, 42, -30), 11)
	fade(false)
	narrate("Phòng năm mươi. Cánh cửa dẫn vào thư viện, nơi có hàng ngàn cuốn sách và một vị khách không bao giờ ngủ.")
	system("Thư viện: tìm 3 cuốn sách phát sáng để lấy mật mã mở cửa.\nFigure không có mắt, nhưng nghe rất rõ. Đi chậm. Đừng chạy.", 7)
	talk(hero, "Cái khối nâu to đùng đang đi vòng vòng kia là gì? Nhìn như cái tủ lạnh sơn màu gỗ.")
	talk(hero, "Đồ họa gì mà quái vật là cái hộp gỗ biết đi. Nhưng nó cao gấp ba tui...")
	talk(hero, "Không mắt hả? Vậy tui chỉ cần đi nhẹ như mèo. Nghe có vẻ dễ.")

	-- sách 1
	hero:joint("Waist", -18, 0, .3)
	hero:walk(-23, 2, 3)
	hero:walk(-23, 42, 4)
	hero.root.CFrame = CFrame.lookAt(V(-23, hero.h, 42), V(-27.4, hero.h, 42))
	hero:crouch(.5)
	popup(lib.b1.Position + Vector3.new(0, 4, 0), "Gợi ý: số 3", C(255, 230, 120))
	tween(lib.b1, .8, {Transparency = 1})
	talk(hero, "Cuốn thứ nhất ghi: số ba. Mật mã bắt đầu bằng ba.")

	-- Figure đi tới gần
	hud.Text = "🔇 ĐỨNG YÊN!  |  FIGURE ĐANG TIẾN LẠI GẦN"
	narrate("Tiếng bước chân nặng nề vang lên ở đầu lối đi. Figure đang đi dọc đúng cái lối này.")
	fig.manual = true
	shot(V(-34, 9, 20), V(-22.5, 6, 42), V(-30, 11, 28), 8)
	fig:moveTo(-38, 100, 12)
	fig:moveTo(-22.5, 106, 12)
	fig:moveTo(-22.5, 66, 6)
	thought(hero, "Đừng thở. Đừng thở. Mình là cái tượng...", 2.6)
	fig:moveTo(-22.5, 52, 3)
	fig:sway(3)
	thought(hero, "Cái khối nâu đứng sát rạt tui luôn! Tui nghe cả tiếng gỗ kêu cọt kẹt!", 3)
	thought(hero, "Mày không có mắt mà... sao tui thấy mày nhìn tui chằm chằm?", 3)
	fig:look(-22.5, 20, .8)
	fig:moveTo(-22.5, 20, 6)
	fig:moveTo(-38, 8, 8)
	fig.manual = false
	narrate("Khối nâu đi xa dần. Đấng Sửa Chữ thở ra một hơi dài, đủ để làm rung cả cuốn sách bên cạnh.")
	hud.Text = "🔇 ĐI NHẸ  |  FIGURE ĐANG TUẦN TRA"

	-- sách 2 (gây ồn)
	hero:walk(-23, 2, 4)
	hero:walk(9, 2, 4)
	hero:walk(9, 70, 5)
	hero.root.CFrame = CFrame.lookAt(V(9, hero.h, 70), V(12.4, hero.h, 70))
	hero:crouch(.5)
	popup(lib.b2.Position + Vector3.new(0, 4, 0), "Gợi ý: số 1", C(255, 230, 120))
	tween(lib.b2, .8, {Transparency = 1})
	talk(hero, "Cuốn thứ hai ghi: số một. Ba, một... Còn một cuốn nữa.")
	narrate("Nhưng khi rút cuốn sách ra, cả hàng sách bên cạnh đổ ầm xuống sàn.")
	hud.Text = "🔊 TIẾNG ỒN! FIGURE ĐANG LAO TỚI"
	fig.alert = {7.5, 70}
	for i = 1, 5 do
		burst(V(11 + i, 4 + i % 2, 70 + i - 3), C(255, 180, 80), 5)
	end
	popup(hero.root.Position + Vector3.new(0, 6, 0), "RẦM!!!", C(255, 100, 80))
	talk(hero, "Á! Cái hàng sách này làm bằng giấy bìa hay sao mà đổ dữ vậy!")
	system("Figure đã nghe thấy!\nChạy và nấp vào tủ!", 3)
	shot(V(-6, 16, 62), V(14, 5, 90), V(18, 14, 80), 5)
	hero:dash(9, 114, 2)
	hero:dash(38, 114, 2.2)
	dashIn(hero, lib.cA)
	closetPeek(hero, lib.cA, 114, 36)
	narrate("Tiếng bước chân dồn dập của Figure vọng tới từ phía sau các kệ sách.")
	fig:moveTo(7.5, 70, 18)
	fig:sway(2)
	fig:moveTo(7.5, 114, 12)
	fig:moveTo(34, 114, 12)
	fig:look(42.8, 114, .5)
	narrate("Khối nâu đứng chắn ngay trước tủ. Qua khe hở chỉ còn thấy một mảng nâu to đùng.")
	thought(hero, "Đừng mở. Đừng mở. Tui là cái áo khoác thôi...", 3)
	fig:sway(3.5)
	thought(hero, "Mày mà hít cái là tui nổ tim mất rồi...", 2.6)
	fig:moveTo(34, 80, 7)
	fig:moveTo(22.5, 70, 7)
	fig.manual = false
	closetLeave(hero, lib.cA)
	hud.Text = "🔇 ĐI NHẸ  |  FIGURE ĐANG TUẦN TRA"
	talk(hero, "Hộp gỗ mà nghe giỏi hơn cả tui. Chắc tai nó nằm trong mấy cái vân gỗ.")

	-- sách 3
	hero:walk(25, 114, 3)
	hero:walk(25, 98, 2.5)
	hero.root.CFrame = CFrame.lookAt(V(25, hero.h, 98), V(27.4, hero.h, 98))
	hero:crouch(.5)
	popup(lib.b3.Position + Vector3.new(0, 4, 0), "Gợi ý: số 7", C(255, 230, 120))
	tween(lib.b3, .8, {Transparency = 1})
	talk(hero, "Cuốn thứ ba ghi: số bảy. Ba, một, bảy. Vậy là ba trăm mười bảy!")

	-- mở khóa
	hud.Text = "🔇 ĐI NHẸ  |  MẬT MÃ: 3 - 1 - 7"
	hero:walk(25, 114, 2.5)
	hero:walk(8, 114, 3)
	hero:walk(7, L - 4, 2)
	shot(V(0, 8, L - 22), V(6, 5, L - 1), V(8, 7, L - 12), 6)
	talk(hero, "Ba... một... bảy.")
	popup(lib.pad.Position + Vector3.new(0, 4, 0), "3", C(255, 255, 255))
	wait_(.5)
	popup(lib.pad.Position + Vector3.new(0, 4, 0), "1", C(255, 255, 255))
	wait_(.5)
	popup(lib.pad.Position + Vector3.new(0, 4, 0), "7", C(255, 255, 255))
	wait_(.5)
	lib.padLabel.Text = "✔ MỞ"
	lib.padLabel.TextColor3 = C(120, 255, 150)
	r.door.open(.8)
	system("Mật mã đúng! Cánh cửa phía cuối thư viện đã mở.\nPhần thưởng: +60 vàng.", 5)
	setGold(gold + 60)
	talk(hero, "Tui thề, game nào cũng bắt tui giải đố trước khi cho tui ra khỏi chỗ chết.")
	talk(hero, "Khối nâu thì nghe giỏi, khối đen thì chạy giỏi, khối xanh thì nhiễu giỏi. Đồ họa xấu mà phối hợp đồng đội tốt ghê.")
	hero:walk(0, L + 5, 2)
end

-- =================================================
-- CHƯƠNG 6: LỐI THOÁT
-- =================================================
function Ch.c6()
	chapter("CHƯƠNG 6: LỐI THOÁT", 0)
	local r = newHall(70, 51, 24)
	D.dress(r, {{k = "paint", side = -1, z = 20}, {k = "paint", side = 1, z = 40}})
	local el = D.elevator()
	local hero = mkHero()
	flashlight(hero)
	hero:place(0, 60, 0, 0)
	setRoom(52)
	setGold(gold)
	hud.Text = "🏨 HOTEL+  |  PHÒNG 52"
	shot(V(-8, 7, 66), V(0, 5, 20), V(7, 8, 56), 8)
	fade(false)
	narrate("Phòng năm mươi hai. Không có quái, không có tủ, chỉ có một hành lang ngắn và một chiếc thang máy quen thuộc.")
	hero:walk(0, 30, 4)
	talk(hero, "Thang máy hả? Hồi nãy tui đi vô bằng cái này. Vậy là có đường ra?")
	system("Chúc mừng! Bạn đã sống sót tới phòng 52.\nPhần thưởng đặc biệt: Huy hiệu 'Người Chê Đồ Họa'.\nBạn có muốn tiếp tục tới cửa 100?", 7)
	talk(hero, "Cái huy hiệu này là sỉ nhục hay vinh dự vậy trời?")
	talk(hero, "Tới cửa 100 hả? Tui thấy tui chạy hết một ngàn hai trăm mét, trốn tủ ba lần, nín thở một lần. Tui xin phép về.")
	talk(hero, "Nói thiệt, đồ họa xấu mà dọa thì ác. Cho tui xin lỗi những lời chê hồi nãy nha.")
	system("Lời xin lỗi đã được ghi nhận.\nĐang đưa ký chủ về thế giới thực...", 5)
	hero:walk(0, 4, 4)
	el.open()
	hero:walk(0, -5, 2)
	narrate("Cửa thang máy khép lại. Con số trên bảng nhảy ngược về không.")
	flash(C(255, 255, 255))
end

-- =================================================
-- CHƯƠNG 7: VỀ NHÀ (VÀ MỘT VÁN CHƠI CUỐI)
-- =================================================
function Ch.c7()
	chapter("CHƯƠNG 7: VỀ NHÀ", 18, true)
	local r = D.bedroom()
	local c = r.closet
	local hero = mkHero()
	hero:place(0, 6, 0, 14)
	hero:pose(75, 75, 80, 80, .1)
	hero.root.CFrame = hero.root.CFrame - Vector3.new(0, 1.6, 0)
	hero.busy = true
	r.screenLabel.Text = "BẠN ĐÃ THOÁT"
	setRoom(nil)
	setGold(nil)
	hud.Text = "🌙 CHỦ NHẬT  |  18:47"
	shot(V(-10, 12, -2), V(0, 7, 12), V(8, 10, 2), 9)
	fade(false)
	narrate("Màn hình nhấp nháy. Chiếc ghế quay một vòng, và Đấng Sửa Chữ ngồi bật dậy như vừa rớt từ trên trời xuống.")
	talk(hero, "Hú hồn! Hú hồn! Tui còn sống, tui còn có tay có chân!")
	talk(hero, "Nhìn lại cái đồ họa này đi... Cái cửa là cục gạch, cái tủ là cục gỗ. Vẫn xấu y như cũ.")
	talk(hero, "Mà sao giờ tui nhìn nó... thấy thương thương? Chắc tại sống sót qua nó.")
	system("Doors đã được cài đặt lại.\nBạn đã nhận huy hiệu 'Người Chê Đồ Họa'.\nChúc bạn một buổi tối vui vẻ.", 6)
	talk(hero, "Thôi, hôm nay chơi vậy đủ rồi. Tắt máy, đi ngủ.")
	narrate("Ngay lúc đó, bóng đèn trong phòng nháy một cái. Rồi hai cái.")
	for _ = 1, 4 do
		tween(fader, .08, {BackgroundTransparency = .35})
		wait_(.1)
		tween(fader, .08, {BackgroundTransparency = 1})
		wait_(.12)
	end
	narrate("Ngoài hành lang, có tiếng gió rít kéo dài. Nghe y hệt tiếng gió trong khách sạn.")
	talk(hero, "Không đâu... Không thể nào... Nhà tui chỉ là căn phòng bình thường thôi mà...")
	system("CẢNH BÁO: RUSH ĐANG TỚI!\nNấp vào tủ!", 3)
	talk(hero, "RUSH NÓ THEO TUI VỀ NHÀ LUÔN HẢ?!")
	hero.busy = false
	hero:pose(0, 0, 0, 0, .1)
	hero.root.CFrame = CFrame.lookAt(V(0, hero.h, 6), V(-14, hero.h, 10))
	dashIn(hero, c)
	closetPeek(hero, c, 10, 0)
	narrate("Qua khe tủ, căn phòng quen thuộc bỗng im lặng đến đáng sợ.")
	rushPass({lamps = {}}, -34, 34, 1.2, 1.4)
	wait_(.6)
	narrate("Một khối vuông đen thui lướt ngang qua phòng, đi xuyên qua tường như thể tường chỉ là giấy.")
	thought(hero, "Cái hộp đen đó... lại là mày. Mày bám tui tới tận nhà luôn à.", 3.4)
	thought(hero, "Đồ họa thì xấu. Nhưng tui hết dám chê nữa rồi.", 3)
	closetLeave(hero, c)
	talk(hero, "Đi rồi hả? Đêm nay tui ngủ trong tủ luôn cho chắc ăn.")
	system("Phó bản kết thúc. Hẹn gặp lại ở phòng số 100.", 5)
	card("HẾT PHIM 2", 3)
	card("DOORS: BẢN THẬT CÒN ĐÁNG SỢ HƠN", 4)
end

-- =================================================
-- CHẠY PHIM
-- =================================================
local oldType = cam.CameraType
local oldTime = Lighting.ClockTime
local wasAnchored = myRoot.Anchored

local function movie()
	local order = {"c0", "c1", "c2", "c3", "c4", "c5", "c6", "c7"}
	for _, k in ipairs(order) do
		Ch[k]()
	end
end

myRoot.Anchored = true
cam.CameraType = Enum.CameraType.Scriptable
local ok, err = pcall(movie)
if not ok and not tostring(err):find("SKIP") then warn(err) end

stopped = true
G.token = G.token + 1
conn:Disconnect()
idleConn:Disconnect()
followConn:Disconnect()
set:Destroy()
gui:Destroy()
Lighting.ClockTime = oldTime
Lighting.Ambient, Lighting.Brightness = oldAmbient, oldBright
Lighting.FogEnd, Lighting.FogColor = oldFog, oldFogColor
cam.FieldOfView = oldFov
cam.CameraType = oldType
local hum = myChar:FindFirstChildOfClass("Humanoid")
if hum then cam.CameraSubject = hum end
if myRoot.Parent then myRoot.Anchored = wasAnchored end
