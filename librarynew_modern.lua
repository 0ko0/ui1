--[[
	Tora UI Library - v2 (đen trắng, hiện đại)

	API giữ nguyên như bản gốc:
		local window = library:CreateWindow("Title")
		window:AddLabel / AddToggle / AddButton / AddBind / AddSlider / AddList / AddBox / AddColor / AddFolder
		library:Init()
		library:Close()          -- ẩn / hiện toàn bộ UI
		library.flags

	Mới trong v2:
		window:AddDivider()                       -- đường kẻ phân nhóm
		AddToggle({... tooltip = "mô tả"})        -- tooltip khi rê chuột (mọi loại control đều dùng được)
		library:Notify({Title = "", Content = "", Duration = 4})   -- thông báo góc phải dưới
		library:SetAccent(c)                      -- c là Color3 hoặc tên trong library.themes
		library:SetTransparency(0..0.5)           -- độ trong suốt của window
		library.mobileButton = true / false       -- nút tròn bật/tắt UI (mặc định tự bật trên điện thoại)
		library:Destroy()
		library.theme                             -- bảng màu / độ trong suốt
]]

local library = {flags = {}, windows = {}, open = true, zIndex = 1, mobileButton = nil}

--Services
local runService = game:GetService("RunService")
local tweenService = game:GetService("TweenService")
local textService = game:GetService("TextService")
local inputService = game:GetService("UserInputService")
local ui = Enum.UserInputType.MouseButton1
local touchInput = Enum.UserInputType.Touch
local moveInput = Enum.UserInputType.MouseMovement

--Layout
local isMobile = inputService.TouchEnabled and not inputService.KeyboardEnabled
local WIDTH = isMobile and 228 or 248
local GAP = 14
local START_X, START_Y = 20, 20
local HEADER_H = 44
local FOLDER_H = 34
local ROW_H = 36
local BUTTON_H = 38
local FIELD_H = 48
local POPUP_Z = 10000
local NOTIFY_W = 284

--Theme (đen trắng)
--Các control là lớp phủ trắng trong suốt trên nền đen (giống cách Fluent xếp lớp),
--nên hover / viền / trạng thái đều suy ra từ cùng một màu.
library.themes = {
	White = Color3.fromRGB(255, 255, 255),
	Silver = Color3.fromRGB(190, 190, 190),
	Crimson = Color3.fromRGB(255, 65, 65),
	Indigo = Color3.fromRGB(112, 120, 255),
	Emerald = Color3.fromRGB(46, 204, 133),
}

local theme = {
	Background = Color3.fromRGB(9, 9, 9),
	Header = Color3.fromRGB(15, 15, 15),
	Fill = Color3.new(1, 1, 1),
	Text = Color3.fromRGB(242, 242, 242),
	SubText = Color3.fromRGB(138, 138, 138),
	Dim = Color3.fromRGB(188, 188, 188),
	Muted = Color3.fromRGB(92, 92, 92),
	FillAlpha = 0.93,
	FillHover = 0.87,
	FillPress = 0.80,
	LineAlpha = 0.90,
	LineHover = 0.74,
	WindowTransparency = 0.03,
}
library.theme = theme

local function applyAccent(color)
	theme.Accent = color
	theme.Accent2 = color:Lerp(Color3.new(0, 0, 0), 0.22)
	local luma = 0.299 * color.R + 0.587 * color.G + 0.114 * color.B
	theme.OnAccent = luma > 0.6 and Color3.fromRGB(10, 10, 10) or Color3.fromRGB(255, 255, 255)
end
applyAccent(library.themes.White)

--Locals
local dragging, dragInput, dragStart, startPos, dragObject

local blacklistedKeys = {
	Enum.KeyCode.Unknown, Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D,
	Enum.KeyCode.Slash, Enum.KeyCode.Tab, Enum.KeyCode.Escape,
}
local whitelistedMouseinputs = {
	Enum.UserInputType.MouseButton1, Enum.UserInputType.MouseButton2, Enum.UserInputType.MouseButton3,
}

--Functions
local function decimalsOf(step)
	local d = 0
	while d < 8 and math.abs(step * 10 ^ d - math.floor(step * 10 ^ d + 0.5)) > 1e-7 do
		d = d + 1
	end
	return d
end

local function roundTo(num, step)
	step = (type(step) == "number" and step > 0) and step or 1
	local r = math.floor(num / step + 0.5) * step
	r = tonumber(string.format("%." .. decimalsOf(step) .. "f", r)) or r
	if r == 0 then return 0 end
	return r
end

local function keyCheck(x, x1)
	for _, v in next, x1 do
		if v == x then
			return true
		end
	end
end

local function mix(a, b, t)
	return a + (b - a) * t
end

local function c01(t)
	return t < 0 and 0 or (t > 1 and 1 or t)
end

local function isPress(input)
	local t = input.UserInputType
	return t == ui or t == touchInput
end

local function tween(obj, time, props, style, direction)
	local t = tweenService:Create(obj, TweenInfo.new(time, style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function insideObj(obj, pos)
	local a, s = obj.AbsolutePosition, obj.AbsoluteSize
	return pos.X >= a.X and pos.X <= a.X + s.X and pos.Y >= a.Y and pos.Y <= a.Y + s.Y
end

local function update(input)
	local delta = input.Position - dragStart
	local screen = library.base and library.base.AbsoluteSize or Vector2.new(1280, 720)
	local x = math.clamp(startPos.X.Offset + delta.X, 60 - WIDTH, math.max(60, screen.X - 60))
	local y = math.clamp(startPos.Y.Offset + delta.Y, -36, math.max(0, screen.Y - 50))
	dragObject:TweenPosition(UDim2.new(startPos.X.Scale, x, startPos.Y.Scale, y), "Out", "Quint", 0.1, true)
end

--Theme helpers
local refreshers = {}
local function onTheme(fn)
	table.insert(refreshers, fn)
	return fn
end

--Motor: một giá trị số chạy theo lò xo, mỗi bước gọi apply(v). Có thể bị ngắt giữa chừng
--(hover / nhấn / thả liên tục vẫn mượt) - cảm giác như Fluent dùng Flipper.
local springs = {}

local function stepSprings(dt)
	dt = math.min(dt, 1 / 20)
	local h = dt / 4
	for s in next, springs do
		local w = s.w
		for _ = 1, 4 do
			local acc = w * w * (s.goal - s.pos) - 2 * s.d * w * s.vel
			s.vel = s.vel + acc * h
			s.pos = s.pos + s.vel * h
		end
		if math.abs(s.goal - s.pos) < 5e-4 and math.abs(s.vel) < 5e-3 then
			s.pos, s.vel = s.goal, 0
			springs[s] = nil
		end
		if not pcall(s.apply, s.pos) then
			springs[s] = nil
		end
	end
end

local function motor(initial, apply, frequency, damping)
	local m = {pos = initial, vel = 0, goal = initial, w = frequency or 18, d = damping or 1, apply = apply}
	function m:Goal(v)
		if v == self.goal then return end
		self.goal = v
		springs[self] = true
	end
	function m:Snap(v)
		self.pos, self.goal, self.vel = v, v, 0
		springs[self] = nil
		self.apply(v)
	end
	table.insert(refreshers, function() m.apply(m.pos) end)
	apply(initial)
	return m
end

--From: https://devforum.roblox.com/t/how-to-create-a-simple-rainbow-effect-using-tweenService/221849/2
local chromaColor = Color3.fromRGB(255, 0, 0)
local rainbowTime = 5
runService.Heartbeat:Connect(function(dt)
	chromaColor = Color3.fromHSV(tick() % rainbowTime / rainbowTime, 1, 1)
	if next(springs) then
		stepSprings(dt or 1 / 60)
	end
end)

function library:Create(class, properties)
	properties = typeof(properties) == "table" and properties or {}
	local inst = Instance.new(class)
	if inst:IsA("GuiObject") then
		inst.BorderSizePixel = 0
		if inst:IsA("GuiButton") then
			inst.AutoButtonColor = false
		end
		if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
			inst.Text = ""
			inst.Font = Enum.Font.GothamMedium
			inst.TextSize = 13
			inst.TextColor3 = theme.Text
		end
	end
	local parent = properties.Parent
	for property, value in next, properties do
		if property ~= "Parent" then
			inst[property] = value
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function accentSeq()
	return ColorSequence.new(theme.Accent, theme.Accent2)
end

function library:SetAccent(color)
	if typeof(color) == "string" then
		color = library.themes[color]
	end
	if typeof(color) ~= "Color3" then return end
	applyAccent(color)
	for _, fn in next, refreshers do
		pcall(fn)
	end
end

function library:SetTransparency(value)
	theme.WindowTransparency = math.clamp(tonumber(value) or 0, 0, 0.6)
	for _, fn in next, refreshers do
		pcall(fn)
	end
end

--UI helpers
local function corner(parent, radius)
	return library:Create("UICorner", {CornerRadius = UDim.new(0, radius), Parent = parent})
end

local function stroke(parent, color, thickness, transparency)
	return library:Create("UIStroke", {
		Color = color or theme.Fill,
		Thickness = thickness or 1,
		Transparency = transparency or theme.LineAlpha,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent
	})
end

local function padding(parent, left, right, top, bottom)
	return library:Create("UIPadding", {
		PaddingLeft = UDim.new(0, left or 0),
		PaddingRight = UDim.new(0, right or 0),
		PaddingTop = UDim.new(0, top or 0),
		PaddingBottom = UDim.new(0, bottom or 0),
		Parent = parent
	})
end

local function accentGradient(parent, rotation)
	local g = library:Create("UIGradient", {Color = accentSeq(), Rotation = rotation or 0, Parent = parent})
	onTheme(function() g.Color = accentSeq() end)
	return g
end

--Theo dõi hover / nhấn của một GuiObject
local function interact(gui, handler)
	local hover, down = false, false
	gui.InputBegan:Connect(function(input)
		if input.UserInputType == moveInput then
			hover = true
			handler(hover, down)
		elseif isPress(input) then
			down = true
			handler(hover, down)
		end
	end)
	gui.InputEnded:Connect(function(input)
		if input.UserInputType == moveInput then
			hover = false
			down = false
			handler(hover, down)
		elseif isPress(input) then
			down = false
			handler(hover, down)
		end
	end)
end

--Mũi tên chevron vẽ bằng 2 thanh xoay (không cần asset). Rotation 0 = hướng xuống.
local function createChevron(parent, size, color)
	local holder = library:Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, size, 0, size),
		BackgroundTransparency = 1,
		Parent = parent
	})
	local length = size * 0.5
	local dx = length * 0.3536
	local arms = {}
	for index, data in ipairs({{-dx, 45}, {dx, -45}}) do
		local arm = library:Create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, data[1], 0.5, 0),
			Size = UDim2.new(0, length, 0, 2),
			Rotation = data[2],
			BackgroundColor3 = color,
			Parent = holder
		})
		corner(arm, 1)
		arms[index] = arm
	end
	return {holder = holder, arms = arms}
end

local function paintChevron(chevron, color)
	for _, arm in ipairs(chevron.arms) do
		arm.BackgroundColor3 = color
	end
end

--Bóng đổ giả bằng các lớp bo góc mờ chồng nhau (không cần asset)
local function shadow(parent)
	local layers = {{2, 0.88}, {6, 0.93}, {11, 0.96}, {17, 0.98}}
	for _, layer in ipairs(layers) do
		local e = layer[1]
		local frame = library:Create("Frame", {
			Name = "Shadow",
			Position = UDim2.new(0, -e, 0, -e + 5),
			Size = UDim2.new(1, e * 2, 1, e * 2),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = layer[2],
			Parent = parent
		})
		corner(frame, 10 + e)
	end
end

local function screenSize()
	local s = library.base and library.base.AbsoluteSize or Vector2.new(0, 0)
	if s.X <= 0 or s.Y <= 0 then
		local cam = workspace.CurrentCamera
		s = cam and cam.ViewportSize or Vector2.new(1280, 720)
	end
	return s
end

local function maxWindowHeight()
	return math.max(160, screenSize().Y - START_Y - 16)
end

local function popupPosition(anchor, w, h, alignX)
	local origin = library.origin and library.origin.AbsolutePosition or Vector2.new(0, 0)
	local rel = anchor.AbsolutePosition - origin
	local screen = screenSize()
	local x = math.clamp(rel.X + (alignX or 0), 6, math.max(6, screen.X - w - 6))
	local y = rel.Y + anchor.AbsoluteSize.Y + 6
	if y + h > screen.Y - 6 then
		y = math.max(6, rel.Y - h - 6)
	end
	return x, y
end

local function createPopup(w, h)
	local wrapper = library:Create("Frame", {
		ZIndex = POPUP_Z,
		Size = UDim2.new(0, w, 0, h),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = library.base
	})
	shadow(wrapper)
	local body = library:Create("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = theme.Header,
		ClipsDescendants = true,
		Active = true,
		Parent = wrapper
	})
	corner(body, 10)
	stroke(body, theme.Fill, 1, 0.88)
	local scale = library:Create("UIScale", {Scale = 1, Parent = wrapper})
	return wrapper, body, scale
end

--Gắn hành vi mở / đóng popup cho option (list, color)
local function setupPopup(option, anchor, wrapper, scale, prepare, onState)
	option.mainHolder = wrapper
	option.anchor = anchor

	function option:Open()
		if library.activePopup and library.activePopup ~= self then
			library.activePopup:Close()
		end
		local w, h, alignX = prepare()
		local x, y = popupPosition(anchor, w, h, alignX)
		scale.Scale = 0.94
		wrapper.Position = UDim2.fromOffset(x, y - 6)
		wrapper.Visible = true
		self.open = true
		library.activePopup = self
		tween(wrapper, 0.22, {Position = UDim2.fromOffset(x, y)})
		tween(scale, 0.22, {Scale = 1})
		if onState then onState(true) end
	end

	function option:Close()
		if library.activePopup == self then
			library.activePopup = nil
		end
		if not self.open then return end
		self.open = false
		tween(scale, 0.14, {Scale = 0.96})
		if onState then onState(false) end
		task.delay(0.14, function()
			if not self.open then
				wrapper.Visible = false
			end
		end)
	end
end

--Tooltip (rê chuột lên control có option.tooltip)
local tipState = {token = 0}

local function ensureTip()
	if tipState.frame or not library.base then return end
	local frame = library:Create("Frame", {
		ZIndex = POPUP_Z + 5,
		Size = UDim2.new(0, 100, 0, 26),
		BackgroundColor3 = theme.Header,
		Visible = false,
		Parent = library.base
	})
	corner(frame, 6)
	stroke(frame, theme.Fill, 1, 0.85)
	tipState.frame = frame
	tipState.label = library:Create("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		TextSize = 12,
		TextColor3 = theme.Dim,
		Parent = frame
	})
end

local function moveTip(input)
	local f = tipState.frame
	if not f or not f.Visible then return end
	local origin = library.origin and library.origin.AbsolutePosition or Vector2.new(0, 0)
	local screen = screenSize()
	local x = math.clamp(input.Position.X - origin.X + 14, 4, math.max(4, screen.X - f.AbsoluteSize.X - 4))
	local y = math.clamp(input.Position.Y - origin.Y + 18, 4, math.max(4, screen.Y - f.AbsoluteSize.Y - 4))
	f.Position = UDim2.fromOffset(x, y)
end

local function hideTip()
	tipState.token = tipState.token + 1
	if tipState.frame then
		tipState.frame.Visible = false
	end
end

local function attachTooltip(gui, option)
	gui.InputBegan:Connect(function(input)
		if input.UserInputType == moveInput and option.tooltip then
			tipState.token = tipState.token + 1
			local token = tipState.token
			task.delay(0.45, function()
				if token ~= tipState.token then return end
				ensureTip()
				if not tipState.frame then return end
				local text = tostring(option.tooltip)
				tipState.label.Text = text
				local w = textService:GetTextSize(text, 12, Enum.Font.GothamMedium, Vector2.new(260, 1000)).X + 22
				tipState.frame.Size = UDim2.new(0, w, 0, 26)
				tipState.frame.Visible = true
				moveTip(input)
			end)
		end
	end)
	gui.InputChanged:Connect(function(input)
		if input.UserInputType == moveInput then
			moveTip(input)
		end
	end)
	gui.InputEnded:Connect(function(input)
		if input.UserInputType == moveInput then
			hideTip()
		end
	end)
end

--Nút nhỏ dùng trong color picker
local function miniButton(parent, text, x, y, w, h, primary)
	local hoverV, pressV = 0, 0
	local ctl = {}

	local btn = library:Create("TextButton", {
		Position = UDim2.new(0, x, 0, y),
		Size = UDim2.new(0, w, 0, h),
		BackgroundColor3 = theme.Fill,
		Parent = parent
	})
	corner(btn, 7)
	local line = stroke(btn, theme.Fill, 1, theme.LineAlpha)
	local fill = library:Create("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		Parent = btn
	})
	corner(fill, 7)
	accentGradient(fill, 0)
	local label = library:Create("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = text,
		TextSize = 12,
		Font = Enum.Font.GothamSemibold,
		Parent = btn
	})

	local function paint()
		btn.BackgroundTransparency = primary and 1 or c01(mix(theme.FillAlpha, theme.FillHover, hoverV))
		line.Transparency = primary and 1 or c01(mix(theme.LineAlpha, theme.LineHover, hoverV))
		fill.BackgroundTransparency = primary and c01(mix(0, 0.15, hoverV)) or c01(1 - pressV)
		label.TextColor3 = ctl.tint or ((primary and theme.OnAccent) or theme.Text:Lerp(theme.OnAccent, c01(pressV)))
	end
	local hoverM = motor(0, function(v) hoverV = v; paint() end, 22, 1)
	local pressM = motor(0, function(v) pressV = v; paint() end, 26, 1)
	interact(btn, function(h, d)
		hoverM:Goal(h and 1 or 0)
		pressM:Goal(d and 1 or 0)
	end)

	ctl.button, ctl.label, ctl.paint = btn, label, paint
	return ctl
end

--Khoá cuộn của window khi đang kéo slider (chống cuộn nhầm trên điện thoại)
local function lockScroll(holder, locked)
	local root = holder.root or holder
	if root.scroller then
		root.scroller.ScrollingEnabled = not locked
	end
end

local function createOptionHolder(holderTitle, parent, parentTable, subHolder)
	local size = subHolder and FOLDER_H or HEADER_H
	local padY = subHolder and 8 or 14
	local hasContent = #parentTable.options > 0
	local card, header, titleLabel, cover, hairline

	if subHolder then
		parentTable.main = library:Create("Frame", {
			LayoutOrder = parentTable.position,
			Size = UDim2.new(1, 0, 0, size),
			BackgroundColor3 = theme.Fill,
			BackgroundTransparency = 0.965,
			ClipsDescendants = true,
			Parent = parent
		})
		corner(parentTable.main, 8)
		stroke(parentTable.main, theme.Fill, 1, 0.93)
		card = parentTable.main
		header = library:Create("TextButton", {
			Size = UDim2.new(1, 0, 0, size),
			BackgroundTransparency = 1,
			Parent = card
		})
	else
		parentTable.main = library:Create("Frame", {
			Position = UDim2.new(0, START_X + ((WIDTH + GAP) * (parentTable.position or 0)), 0, START_Y),
			Size = UDim2.new(0, WIDTH, 0, size),
			BackgroundTransparency = 1,
			Parent = parent
		})
		shadow(parentTable.main)
		card = library:Create("Frame", {
			Name = "Card",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = theme.Background,
			BackgroundTransparency = theme.WindowTransparency,
			ClipsDescendants = true,
			Active = true,
			Parent = parentTable.main
		})
		corner(card, 12)
		stroke(card, theme.Fill, 1, 0.9)
		onTheme(function() card.BackgroundTransparency = theme.WindowTransparency end)

		header = library:Create("TextButton", {
			Size = UDim2.new(1, 0, 0, size),
			BackgroundColor3 = theme.Header,
			Parent = card
		})
		corner(header, 12)
		--phần che góc bo phía dưới của header. Roblox không cắt ClipsDescendants theo UICorner,
		--nên chỉ hiện khi window đang mở và có nội dung (lúc đó đáy header nằm giữa card).
		cover = library:Create("Frame", {
			Position = UDim2.new(0, 0, 0.5, 0),
			Size = UDim2.new(1, 0, 0.5, 0),
			BackgroundColor3 = theme.Header,
			Visible = hasContent and parentTable.open,
			Parent = header
		})
		parentTable.cover = cover
		--đường kẻ chân header: nét nhấn duy nhất, mờ dần sang phải. Thụt vào 14px để không chạm góc bo.
		hairline = library:Create("Frame", {
			Position = UDim2.new(0, 14, 1, -1),
			Size = UDim2.new(1, -28, 0, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
			Parent = header
		})
		local hairGradient = accentGradient(hairline, 0)
		hairGradient.Transparency = NumberSequence.new(0.2, 1)

		--hiệu ứng xuất hiện (và ẩn / hiện khi gọi library:Close)
		local intro = library:Create("UIScale", {Scale = 0.94, Parent = parentTable.main})
		parentTable.introM = motor(0.94, function(v) intro.Scale = v end, 14, 0.72)
		task.delay(0.07 * (parentTable.position or 0), function()
			parentTable.introM:Goal(1)
		end)
	end

	titleLabel = library:Create("TextLabel", {
		Position = UDim2.new(0, subHolder and 12 or 16, 0, 0),
		Size = UDim2.new(1, -58, 1, 0),
		BackgroundTransparency = 1,
		Text = holderTitle,
		TextSize = subHolder and 12 or 14,
		Font = subHolder and Enum.Font.GothamSemibold or Enum.Font.GothamBold,
		TextColor3 = theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = header
	})

	--nút chevron tròn, sáng lên khi rê chuột vào header; ẩn nếu window / folder chưa có gì để thu gọn
	local chevBtn = library:Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -22, 0.5, 0),
		Size = UDim2.new(0, 28, 0, 28),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 1,
		Visible = hasContent,
		Parent = header
	})
	corner(chevBtn, 14)
	local chevron = createChevron(chevBtn, 12, theme.SubText)
	parentTable.chevBtn = chevBtn

	local headHoverM = motor(0, function(v)
		chevBtn.BackgroundTransparency = c01(mix(1, 0.92, v))
		paintChevron(chevron, theme.SubText:Lerp(theme.Text, c01(v)))
	end, 22, 1)
	interact(header, function(h)
		headHoverM:Goal(h and 1 or 0)
	end)

	local openM = motor(parentTable.open and 1 or 0, function(v)
		chevron.holder.Rotation = -90 * (1 - v)
		if subHolder then
			titleLabel.TextColor3 = theme.SubText:Lerp(theme.Text, c01(v))
		end
	end, 16, 0.9)

	if subHolder then
		parentTable.content = library:Create("Frame", {
			Position = UDim2.new(0, 0, 0, size),
			Size = UDim2.new(1, 0, 0, 0),
			BackgroundTransparency = 1,
			Parent = card
		})
		padding(parentTable.content, 6, 6, 2, 6)
	else
		parentTable.content = library:Create("ScrollingFrame", {
			Position = UDim2.new(0, 0, 0, size),
			Size = UDim2.new(1, 0, 1, -size),
			BackgroundTransparency = 1,
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = theme.Accent,
			ScrollBarImageTransparency = 0.5,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ElasticBehavior = Enum.ElasticBehavior.Never,
			CanvasSize = UDim2.new(0, 0, 0, 0),
			Parent = card
		})
		parentTable.scroller = parentTable.content
		padding(parentTable.content, 8, 8, 6, 8)
		onTheme(function() parentTable.content.ScrollBarImageColor3 = theme.Accent end)
		parentTable.content:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			if library.activePopup then
				library.activePopup:Close()
			end
		end)
	end

	local layout = library:Create("UIListLayout", {
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = parentTable.content
	})

	local function targetHeight()
		if #parentTable.options > 0 and parentTable.open then
			local h = layout.AbsoluteContentSize.Y + padY + size
			if not subHolder then
				h = math.min(h, maxWindowHeight())
			end
			return h
		end
		return size
	end

	local function refreshLayout()
		local contentH = layout.AbsoluteContentSize.Y + padY
		if subHolder then
			parentTable.content.Size = UDim2.new(1, 0, 0, contentH)
			parentTable.main.Size = UDim2.new(1, 0, 0, targetHeight())
		else
			parentTable.content.CanvasSize = UDim2.new(0, 0, 0, contentH)
			parentTable.main.Size = UDim2.new(0, WIDTH, 0, targetHeight())
		end
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(refreshLayout)

	--đường kẻ + phần che góc của header theo trạng thái mở / thu gọn
	local hairM, coverToken
	coverToken = 0
	if not subHolder then
		hairM = motor((hasContent and parentTable.open) and 1 or 0, function(v)
			hairline.BackgroundTransparency = c01(1 - v)
		end, 20, 1)
	end
	local function setChrome(expanded)
		if subHolder then return end
		coverToken = coverToken + 1
		local token = coverToken
		hairM:Goal(expanded and 1 or 0)
		if expanded then
			cover.Visible = true
		else
			task.delay(0.1, function()
				if token == coverToken then
					cover.Visible = false
				end
			end)
		end
	end

	local function setOpen(state)
		if not hasContent then return end
		parentTable.open = state
		openM:Goal(state and 1 or 0)
		setChrome(state)
		local h = targetHeight()
		tween(parentTable.main, 0.28, {Size = subHolder and UDim2.new(1, 0, 0, h) or UDim2.new(0, WIDTH, 0, h)})
	end

	if subHolder then
		header.Activated:Connect(function()
			setOpen(not parentTable.open)
		end)
	else
		--kéo header để di chuyển, bấm nhẹ (không kéo) để thu gọn / mở rộng
		local pressPos
		header.InputBegan:Connect(function(input)
			if isPress(input) then
				pressPos = input.Position
				dragObject = parentTable.main
				dragging = true
				dragInput = input.UserInputType == touchInput and input or nil
				dragStart = input.Position
				startPos = dragObject.Position
				library.zIndex = library.zIndex + 1
				parentTable.main.ZIndex = library.zIndex
				if library.activePopup then
					library.activePopup:Close()
				end
			end
		end)
		header.InputEnded:Connect(function(input)
			if isPress(input) and pressPos then
				if (input.Position - pressPos).Magnitude < 5 then
					setOpen(not parentTable.open)
				end
				pressPos = nil
			end
		end)
	end

	function parentTable:SetTitle(newTitle)
		titleLabel.Text = tostring(newTitle)
	end

	return parentTable
end

local function createLabel(option, parent)
	local main = library:Create("TextLabel", {
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 12,
		Font = Enum.Font.GothamMedium,
		TextColor3 = theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		Parent = parent.content
	})
	padding(main, 10, 10, 0, 0)

	local function fit()
		main.Size = UDim2.new(1, 0, 0, math.max(24, main.TextBounds.Y + 8))
	end
	main:GetPropertyChangedSignal("TextBounds"):Connect(fit)
	fit()
	onTheme(function() main.TextColor3 = theme.SubText end)
	attachTooltip(main, option)

	function option:SetText(text)
		main.Text = tostring(text)
	end

	setmetatable(option, {__newindex = function(t, i, v)
		if i == "Text" then
			main.Text = tostring(v)
		else
			rawset(t, i, v)
		end
	end})
end

local function createDivider(option, parent)
	local main = library:Create("Frame", {
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, 9),
		BackgroundTransparency = 1,
		Parent = parent.content
	})
	library:Create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.new(1, -20, 0, 1),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 0.92,
		Parent = main
	})
end

local function createToggle(option, parent)
	local onP, hoverV, pressV = option.state and 1 or 0, 0, 0

	local main = library:Create("TextButton", {
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, ROW_H),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 1,
		Parent = parent.content
	})
	corner(main, 8)

	local label = library:Create("TextLabel", {
		Position = UDim2.new(0, 10, 0, 0),
		Size = UDim2.new(1, -66, 1, 0),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = main
	})

	local track = library:Create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0, 38, 0, 20),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 0.86,
		Parent = main
	})
	corner(track, 10)
	local trackStroke = stroke(track, theme.Fill, 1, 0.85)

	local fill = library:Create("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		Parent = track
	})
	corner(fill, 10)
	accentGradient(fill, 0)

	local knob = library:Create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 3, 0.5, 0),
		Size = UDim2.new(0, 14, 0, 14),
		BackgroundColor3 = theme.SubText,
		Parent = track
	})
	corner(knob, 7)

	local function paint()
		local q = c01(onP)
		local w = 14 + 4 * pressV
		knob.Size = UDim2.new(0, w, 0, 14)
		knob.Position = UDim2.new(0, mix(3, 35 - w, onP), 0.5, 0)
		knob.BackgroundColor3 = theme.SubText:Lerp(theme.OnAccent, q)
		fill.BackgroundTransparency = 1 - q
		trackStroke.Color = theme.Fill:Lerp(theme.Accent, q)
		trackStroke.Transparency = c01(mix(0.85, 0, q))
		main.BackgroundTransparency = c01(mix(1, 0.94, hoverV))
	end
	local onM = motor(onP, function(v) onP = v; paint() end, 18, 0.8)
	local hoverM = motor(0, function(v) hoverV = v; paint() end, 22, 1)
	local pressM = motor(0, function(v) pressV = v; paint() end, 26, 0.8)

	interact(main, function(h, d)
		hoverM:Goal(h and 1 or 0)
		pressM:Goal(d and 1 or 0)
	end)
	main.Activated:Connect(function()
		option:SetState(not option.state)
	end)
	attachTooltip(main, option)

	function option:SetState(state)
		library.flags[self.flag] = state
		self.state = state
		onM:Goal(state and 1 or 0)
		self.callback(state)
	end

	if option.state then
		task.delay(1, function() option.callback(true) end)
	end

	setmetatable(option, {__newindex = function(t, i, v)
		if i == "Text" then
			label.Text = tostring(v)
		else
			rawset(t, i, v)
		end
	end})
end

local function createButton(option, parent)
	local hoverV, pressV = 0, 0

	local main = library:Create("TextButton", {
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, BUTTON_H),
		BackgroundTransparency = 1,
		Parent = parent.content
	})

	local face = library:Create("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = theme.FillAlpha,
		Parent = main
	})
	corner(face, 8)
	local line = stroke(face, theme.Fill, 1, theme.LineAlpha)

	local fill = library:Create("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		Parent = face
	})
	corner(fill, 8)
	accentGradient(fill, 0)

	local label = library:Create("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 13,
		Font = Enum.Font.GothamSemibold,
		Parent = face
	})

	--khi nhấn, mặt nút lún vào 1.5px và đổi sang màu nhấn
	local function paint()
		local inset = 1.5 * pressV
		face.Position = UDim2.new(0, inset, 0, inset)
		face.Size = UDim2.new(1, -2 * inset, 1, -2 * inset)
		face.BackgroundTransparency = c01(mix(theme.FillAlpha, theme.FillHover, hoverV))
		line.Transparency = c01(mix(theme.LineAlpha, theme.LineHover, hoverV))
		fill.BackgroundTransparency = c01(1 - pressV)
		label.TextColor3 = theme.Text:Lerp(theme.OnAccent, c01(pressV))
	end
	local hoverM = motor(0, function(v) hoverV = v; paint() end, 22, 1)
	local pressM = motor(0, function(v) pressV = v; paint() end, 28, 1)

	interact(main, function(h, d)
		hoverM:Goal(h and 1 or 0)
		pressM:Goal(d and 1 or 0)
	end)
	main.Activated:Connect(function()
		library.flags[option.flag] = true
		option.callback()
	end)
	attachTooltip(main, option)

	setmetatable(option, {__newindex = function(t, i, v)
		if i == "Text" then
			label.Text = tostring(v)
		else
			rawset(t, i, v)
		end
	end})
end

local function formatKey(key)
	key = tostring(key)
	if string.match(key, "Mouse") then
		return string.sub(key, 1, 5) .. string.sub(key, 12, 13)
	end
	return key
end

local function chipWidth(text)
	return math.max(34, textService:GetTextSize(text, 12, Enum.Font.GothamBold, Vector2.new(9e9, 9e9)).X + 20)
end

local function createBind(option, parent)
	local binding
	local hoverV, bindV = 0, 0
	local loop
	local text = formatKey(option.key)

	local main = library:Create("TextButton", {
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, ROW_H),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 1,
		Parent = parent.content
	})
	corner(main, 8)

	local label = library:Create("TextLabel", {
		Position = UDim2.new(0, 10, 0, 0),
		Size = UDim2.new(1, -84, 1, 0),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = main
	})

	local function sizeLabel(chipW)
		label.Size = UDim2.new(1, -(chipW + 24), 1, 0)
	end
	sizeLabel(chipWidth(text))

	local chip = library:Create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0, chipWidth(text), 0, 22),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = theme.FillAlpha,
		Parent = main
	})
	corner(chip, 6)
	local chipStroke = stroke(chip, theme.Fill, 1, theme.LineAlpha)

	local chipFill = library:Create("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		Parent = chip
	})
	corner(chipFill, 6)
	accentGradient(chipFill, 0)

	local bindinput = library:Create("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = text,
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		Parent = chip
	})

	local function paint()
		main.BackgroundTransparency = c01(mix(1, 0.94, hoverV * (1 - bindV)))
		chip.BackgroundTransparency = c01(mix(theme.FillAlpha, theme.FillHover, hoverV))
		chipFill.BackgroundTransparency = c01(1 - bindV)
		chipStroke.Color = theme.Fill:Lerp(theme.Accent, c01(bindV))
		chipStroke.Transparency = c01(mix(mix(theme.LineAlpha, theme.LineHover, hoverV), 0, c01(bindV)))
		bindinput.TextColor3 = theme.Text:Lerp(theme.OnAccent, c01(bindV))
	end
	local hoverM = motor(0, function(v) hoverV = v; paint() end, 22, 1)
	local bindM = motor(0, function(v) bindV = v; paint() end, 22, 1)

	main.InputBegan:Connect(function(input)
		if input.UserInputType == moveInput then
			hoverM:Goal(1)
		end
	end)

	main.InputEnded:Connect(function(input)
		if isPress(input) then
			binding = true
			bindinput.Text = "..."
			sizeLabel(chipWidth("..."))
			tween(chip, 0.2, {Size = UDim2.new(0, chipWidth("..."), 0, 22)})
			bindM:Goal(1)
		elseif input.UserInputType == moveInput then
			hoverM:Goal(0)
		end
	end)
	attachTooltip(main, option)

	inputService.InputBegan:Connect(function(input)
		if inputService:GetFocusedTextBox() then return end
		if (input.KeyCode.Name == option.key or input.UserInputType.Name == option.key) and not binding then
			if option.hold then
				loop = runService.Heartbeat:Connect(function()
					if binding then
						option.callback(true)
						loop:Disconnect()
						loop = nil
					else
						option.callback()
					end
				end)
			else
				option.callback()
			end
		elseif binding then
			local key
			pcall(function()
				if not keyCheck(input.KeyCode, blacklistedKeys) then
					key = input.KeyCode
				end
			end)
			pcall(function()
				if keyCheck(input.UserInputType, whitelistedMouseinputs) and not key then
					key = input.UserInputType
				end
			end)
			key = key or option.key
			option:SetKey(key)
		end
	end)

	inputService.InputEnded:Connect(function(input)
		if input.KeyCode.Name == option.key or input.UserInputType.Name == option.key or input.UserInputType.Name == "MouseMovement" then
			if loop then
				loop:Disconnect()
				loop = nil
				option.callback(true)
			end
		end
	end)

	function option:SetKey(key)
		binding = false
		if loop then
			loop:Disconnect()
			loop = nil
		end
		self.key = key or self.key
		self.key = self.key.Name or self.key
		library.flags[self.flag] = self.key
		bindinput.Text = formatKey(self.key)
		sizeLabel(chipWidth(bindinput.Text))
		tween(chip, 0.2, {Size = UDim2.new(0, chipWidth(bindinput.Text), 0, 22)})
		bindM:Goal(0)
	end

	setmetatable(option, {__newindex = function(t, i, v)
		if i == "Text" then
			label.Text = tostring(v)
		else
			rawset(t, i, v)
		end
	end})
end

local function createSlider(option, parent)
	local sliding, activeInput
	local fracV, hoverV, slideV = 0, 0, 0

	local function getRange()
		local r = option.max - option.min
		return r == 0 and 1 or r
	end

	local function frac(v)
		return (v - option.min) / getRange()
	end

	local main = library:Create("Frame", {
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, 52),
		BackgroundTransparency = 1,
		Parent = parent.content
	})

	local title = library:Create("TextLabel", {
		Position = UDim2.new(0, 10, 0, 5),
		Size = UDim2.new(1, -84, 0, 22),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = main
	})

	local valueRound = library:Create("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 5),
		Size = UDim2.new(0, 58, 0, 22),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = theme.FillAlpha,
		Parent = main
	})
	corner(valueRound, 6)
	local valueStroke = stroke(valueRound, theme.Fill, 1, theme.LineAlpha)

	local inputvalue = library:Create("TextBox", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = tostring(option.value),
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		ClearTextOnFocus = false,
		Parent = valueRound
	})

	local track = library:Create("Frame", {
		Position = UDim2.new(0, 10, 0, 38),
		Size = UDim2.new(1, -20, 0, 6),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 0.88,
		Parent = main
	})
	corner(track, 3)

	local fill = library:Create("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = track
	})
	corner(fill, 3)
	accentGradient(fill, 0)

	local knob = library:Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.new(0, 12, 0, 12),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = track
	})
	corner(knob, 8)
	local knobStroke = stroke(knob, theme.Background, 2, 0)

	local hit = library:Create("Frame", {
		Position = UDim2.new(0, 0, 0, 28),
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundTransparency = 1,
		Parent = main
	})

	local function paint()
		local zero = frac(math.clamp(0, option.min, option.max))
		local a, b = math.min(zero, fracV), math.max(zero, fracV)
		fill.Position = UDim2.new(a, 0, 0, 0)
		fill.Size = UDim2.new(b - a, 0, 1, 0)
		local grow = c01(slideV + hoverV * 0.6)
		local sz = mix(12, 17, grow)
		knob.Size = UDim2.new(0, sz, 0, sz)
		knob.Position = UDim2.new(fracV, 0, 0.5, 0)
		knobStroke.Color = theme.Background
		valueStroke.Color = theme.Fill:Lerp(theme.Accent, c01(slideV))
		valueStroke.Transparency = c01(mix(theme.LineAlpha, 0, c01(slideV)))
	end
	local valueM = motor(frac(option.value), function(v) fracV = v; paint() end, 30, 1)
	local hoverM = motor(0, function(v) hoverV = v; paint() end, 22, 1)
	local slideM = motor(0, function(v) slideV = v; paint() end, 26, 0.85)

	local function setFromInput(input)
		local x = (input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1)
		option:SetValue(option.min + math.clamp(x, 0, 1) * getRange())
	end

	hit.InputBegan:Connect(function(input)
		if isPress(input) then
			sliding = true
			activeInput = input
			lockScroll(parent, true)
			slideM:Goal(1)
			setFromInput(input)
		elseif input.UserInputType == moveInput then
			hoverM:Goal(1)
		end
	end)

	hit.InputEnded:Connect(function(input)
		if input.UserInputType == moveInput then
			hoverM:Goal(0)
		end
	end)

	inputService.InputChanged:Connect(function(input)
		if not sliding then return end
		if input.UserInputType == moveInput or (input.UserInputType == touchInput and input == activeInput) then
			setFromInput(input)
		end
	end)

	inputService.InputEnded:Connect(function(input)
		if sliding and isPress(input) then
			sliding = false
			activeInput = nil
			lockScroll(parent, false)
			slideM:Goal(0)
		end
	end)

	inputvalue.Focused:Connect(function()
		tween(valueStroke, 0.15, {Color = theme.Accent, Transparency = 0})
	end)

	inputvalue.FocusLost:Connect(function()
		tween(valueStroke, 0.15, {Color = theme.Fill, Transparency = theme.LineAlpha})
		option:SetValue(tonumber(inputvalue.Text) or option.value)
	end)
	attachTooltip(main, option)

	function option:SetValue(value)
		value = roundTo(value, self.float)
		value = math.clamp(value, self.min, self.max)
		library.flags[self.flag] = value
		self.value = value
		inputvalue.Text = tostring(value)
		valueM:Goal(frac(value))
		self.callback(value)
	end

	setmetatable(option, {__newindex = function(t, i, v)
		if i == "Text" then
			title.Text = tostring(v)
		else
			rawset(t, i, v)
		end
	end})
end

local function createList(option, parent, holder)
	local valueCount = 0
	local ITEM_H, MAX_ITEMS, SEARCH_MIN = 30, 5, 7
	local hoverV, openV = 0, 0
	option.items = {}

	local main = library:Create("TextButton", {
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, FIELD_H),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = theme.FillAlpha,
		Parent = parent.content
	})
	corner(main, 8)
	local line = stroke(main, theme.Fill, 1, theme.LineAlpha)

	local caption = library:Create("TextLabel", {
		Position = UDim2.new(0, 12, 0, 8),
		Size = UDim2.new(1, -44, 0, 13),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 11,
		TextColor3 = theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = main
	})
	onTheme(function() caption.TextColor3 = theme.SubText end)

	local listvalue = library:Create("TextLabel", {
		Position = UDim2.new(0, 12, 0, 23),
		Size = UDim2.new(1, -44, 0, 18),
		BackgroundTransparency = 1,
		Text = option.value,
		TextSize = 13,
		Font = Enum.Font.GothamSemibold,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = main
	})

	local chevronBox = library:Create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0, 20, 0, 20),
		BackgroundTransparency = 1,
		Parent = main
	})
	local chevron = createChevron(chevronBox, 12, theme.SubText)

	local function paint()
		main.BackgroundTransparency = c01(mix(theme.FillAlpha, theme.FillHover, hoverV))
		line.Color = theme.Fill:Lerp(theme.Accent, c01(openV))
		line.Transparency = c01(mix(mix(theme.LineAlpha, theme.LineHover, hoverV), 0, c01(openV)))
		chevron.holder.Rotation = 180 * openV
		paintChevron(chevron, theme.SubText:Lerp(theme.Text, c01(openV)))
	end
	local hoverM = motor(0, function(v) hoverV = v; paint() end, 22, 1)
	local openM = motor(0, function(v) openV = v; paint() end, 20, 0.9)

	local wrapper, body, scale = createPopup(WIDTH - 16, 100)

	--ô tìm kiếm (chỉ hiện khi list dài)
	local searchHolder = library:Create("Frame", {
		Position = UDim2.new(0, 6, 0, 6),
		Size = UDim2.new(1, -12, 0, 26),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = theme.FillAlpha,
		Visible = false,
		Parent = body
	})
	corner(searchHolder, 6)
	stroke(searchHolder, theme.Fill, 1, theme.LineAlpha)
	local searchBox = library:Create("TextBox", {
		Position = UDim2.new(0, 9, 0, 0),
		Size = UDim2.new(1, -18, 1, 0),
		BackgroundTransparency = 1,
		PlaceholderText = "Tìm kiếm...",
		PlaceholderColor3 = theme.Muted,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		Parent = searchHolder
	})

	local content = library:Create("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = theme.Accent,
		ScrollBarImageTransparency = 0.5,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		Parent = body
	})
	padding(content, 4, 4, 4, 4)
	onTheme(function() content.ScrollBarImageColor3 = theme.Accent end)

	local layout = library:Create("UIListLayout", {
		Padding = UDim.new(0, 2),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = content
	})

	local function searchH()
		return valueCount > SEARCH_MIN and 38 or 0
	end

	local function visibleCount()
		local n = 0
		for _, item in next, option.items do
			if item.button.Visible ~= false then
				n = n + 1
			end
		end
		return n
	end

	local function contentHeight()
		local n = visibleCount()
		local h = n == 0 and 36 or (math.min(n, MAX_ITEMS) * (ITEM_H + 2) + 6)
		return h + searchH()
	end

	local function resizePopup()
		local sh = searchH()
		searchHolder.Visible = sh > 0
		content.Position = UDim2.new(0, 0, 0, sh)
		content.Size = UDim2.new(1, 0, 1, -sh)
		wrapper.Size = UDim2.new(0, wrapper.Size.X.Offset, 0, contentHeight())
		content.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 8)
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(resizePopup)

	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		local q = string.lower(searchBox.Text)
		for name, item in next, option.items do
			item.button.Visible = q == "" or string.find(string.lower(name), q, 1, true) ~= nil
		end
		resizePopup()
	end)

	setupPopup(option, main, wrapper, scale, function()
		if searchBox.Text ~= "" then
			searchBox.Text = ""
		end
		resizePopup()
		local w = main.AbsoluteSize.X
		wrapper.Size = UDim2.new(0, w, 0, contentHeight())
		return w, contentHeight(), 0
	end, function(open) openM:Goal(open and 1 or 0) end)

	interact(main, function(h)
		hoverM:Goal(h and 1 or 0)
	end)
	main.Activated:Connect(function()
		if option.open then
			option:Close()
		else
			option:Open()
		end
	end)
	attachTooltip(main, option)

	local function refreshSelection()
		for name, item in next, option.items do
			local selected = name == option.value
			tween(item.text, 0.15, {TextColor3 = selected and theme.Text or theme.Dim})
			tween(item.dot, 0.15, {BackgroundTransparency = selected and 0 or 1})
		end
	end
	onTheme(refreshSelection)

	function option:AddValue(value)
		value = tostring(value)
		if self.items[value] then return end
		valueCount = valueCount + 1

		local btn = library:Create("TextButton", {
			LayoutOrder = valueCount,
			Size = UDim2.new(1, 0, 0, ITEM_H),
			BackgroundColor3 = theme.Fill,
			BackgroundTransparency = 1,
			Parent = content
		})
		corner(btn, 6)

		local text = library:Create("TextLabel", {
			Position = UDim2.new(0, 10, 0, 0),
			Size = UDim2.new(1, -32, 1, 0),
			BackgroundTransparency = 1,
			Text = value,
			TextSize = 13,
			TextColor3 = theme.Dim,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = btn
		})

		local dot = library:Create("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0, 6, 0, 6),
			BackgroundColor3 = theme.Accent,
			BackgroundTransparency = 1,
			Parent = btn
		})
		corner(dot, 3)

		btn.InputBegan:Connect(function(input)
			if input.UserInputType == moveInput then
				tween(btn, 0.12, {BackgroundTransparency = 0.92})
			end
		end)
		btn.InputEnded:Connect(function(input)
			if input.UserInputType == moveInput then
				tween(btn, 0.12, {BackgroundTransparency = 1})
			end
		end)
		btn.Activated:Connect(function()
			self:SetValue(value)
			self:Close()
		end)

		self.items[value] = {button = btn, text = text, dot = dot}
		refreshSelection()
		resizePopup()
	end

	if not table.find(option.values, option.value) then
		option:AddValue(option.value)
	end

	for _, value in next, option.values do
		option:AddValue(tostring(value))
	end

	function option:RemoveValue(value)
		value = tostring(value)
		local item = self.items[value]
		if item then
			item.button:Destroy()
			self.items[value] = nil
			valueCount = valueCount - 1
			resizePopup()
		end
		if self.value == value then
			self:SetValue("")
		end
	end

	function option:SetValue(value)
		library.flags[self.flag] = tostring(value)
		self.value = tostring(value)
		listvalue.Text = self.value
		refreshSelection()
		self.callback(value)
	end

	refreshSelection()
	return option
end

local function createBox(option, parent)
	local hoverV, focusV = 0, 0
	local focused = false

	local main = library:Create("TextButton", {
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, FIELD_H),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = theme.FillAlpha,
		Parent = parent.content
	})
	corner(main, 8)
	local line = stroke(main, theme.Fill, 1, theme.LineAlpha)

	local caption = library:Create("TextLabel", {
		Position = UDim2.new(0, 12, 0, 8),
		Size = UDim2.new(1, -24, 0, 13),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 11,
		TextColor3 = theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = main
	})
	onTheme(function() caption.TextColor3 = theme.SubText end)

	local inputvalue = library:Create("TextBox", {
		Position = UDim2.new(0, 12, 0, 23),
		Size = UDim2.new(1, -24, 0, 18),
		BackgroundTransparency = 1,
		Text = option.value,
		PlaceholderText = option.placeholder or "",
		PlaceholderColor3 = theme.Muted,
		TextSize = 13,
		Font = Enum.Font.GothamSemibold,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ClipsDescendants = true,
		Parent = main
	})

	local function paint()
		main.BackgroundTransparency = c01(mix(theme.FillAlpha, theme.FillHover, hoverV))
		line.Color = theme.Fill:Lerp(theme.Accent, c01(focusV))
		line.Transparency = c01(mix(mix(theme.LineAlpha, theme.LineHover, hoverV), 0, c01(focusV)))
	end
	local hoverM = motor(0, function(v) hoverV = v; paint() end, 22, 1)
	local focusM = motor(0, function(v) focusV = v; paint() end, 22, 1)

	interact(main, function(h)
		hoverM:Goal(h and 1 or 0)
	end)
	main.Activated:Connect(function()
		if not focused then inputvalue:CaptureFocus() end
	end)
	attachTooltip(main, option)

	inputvalue.Focused:Connect(function()
		focused = true
		focusM:Goal(1)
	end)

	inputvalue.FocusLost:Connect(function(enter)
		focused = false
		focusM:Goal(0)
		option:SetValue(inputvalue.Text, enter)
	end)

	function option:SetValue(value, enter)
		library.flags[self.flag] = tostring(value)
		self.value = tostring(value)
		inputvalue.Text = self.value
		self.callback(value, enter)
	end
end

local function createColorPickerWindow(option)
	local W, H = WIDTH, 276
	local svW = W - 20
	local wrapper, body, scale = createPopup(W, H)

	local hue, sat, val = Color3.toHSV(option.color)
	local currentColor = option.color
	local previousColors = {option.color}
	local originalColor = option.color
	local rainbowEnabled, rainbowLoop
	local editingHue, editingSV, activeInput

	--vùng chọn saturation / value
	option.satval = library:Create("Frame", {
		Position = UDim2.new(0, 10, 0, 10),
		Size = UDim2.new(0, svW, 0, 120),
		BackgroundColor3 = Color3.fromHSV(hue, 1, 1),
		Parent = body
	})
	corner(option.satval, 7)

	local white = library:Create("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = option.satval
	})
	corner(white, 7)
	library:Create("UIGradient", {Transparency = NumberSequence.new(0, 1), Rotation = 0, Parent = white})

	local black = library:Create("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(0, 0, 0),
		Parent = option.satval
	})
	corner(black, 7)
	library:Create("UIGradient", {Transparency = NumberSequence.new(1, 0), Rotation = 90, Parent = black})

	option.satvalSlider = library:Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(sat, 0, 1 - val, 0),
		Size = UDim2.new(0, 16, 0, 16),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.6,
		Parent = option.satval
	})
	corner(option.satvalSlider, 8)
	local svDot = library:Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 10, 0, 10),
		BackgroundColor3 = currentColor,
		Parent = option.satvalSlider
	})
	corner(svDot, 5)
	stroke(svDot, Color3.new(1, 1, 1), 2, 0)

	--thanh hue
	option.hue = library:Create("Frame", {
		Position = UDim2.new(0, 10, 0, 138),
		Size = UDim2.new(0, svW, 0, 14),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = body
	})
	corner(option.hue, 7)
	local keypoints = {}
	for i = 0, 6 do
		table.insert(keypoints, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6 >= 1 and 0 or i / 6, 1, 1)))
	end
	library:Create("UIGradient", {Color = ColorSequence.new(keypoints), Parent = option.hue})

	option.hueSlider = library:Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(hue, 0, 0.5, 0),
		Size = UDim2.new(0, 8, 0, 20),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = option.hue
	})
	corner(option.hueSlider, 4)
	stroke(option.hueSlider, Color3.new(0, 0, 0), 1, 0.5)

	--xem trước + hex
	option.visualize2 = library:Create("Frame", {
		Position = UDim2.new(0, 10, 0, 164),
		Size = UDim2.new(0, 30, 0, 30),
		BackgroundColor3 = currentColor,
		Parent = body
	})
	corner(option.visualize2, 7)
	stroke(option.visualize2, theme.Fill, 1, 0.8)

	local hexHolder = library:Create("Frame", {
		Position = UDim2.new(0, 48, 0, 164),
		Size = UDim2.new(0, svW - 38, 0, 30),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = theme.FillAlpha,
		Parent = body
	})
	corner(hexHolder, 7)
	local hexStroke = stroke(hexHolder, theme.Fill, 1, theme.LineAlpha)

	local hexBox = library:Create("TextBox", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = "#" .. currentColor:ToHex(),
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		ClearTextOnFocus = false,
		Parent = hexHolder
	})

	local function setHSV(h, s, v)
		hue, sat, val = h, s, v
		currentColor = Color3.fromHSV(h, s, v)
		option.satval.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
		option.satvalSlider.Position = UDim2.new(s, 0, 1 - v, 0)
		option.hueSlider.Position = UDim2.new(h, 0, 0.5, 0)
		svDot.BackgroundColor3 = currentColor
		option.visualize2.BackgroundColor3 = currentColor
		hexBox.Text = "#" .. currentColor:ToHex()
	end

	function option:updateVisuals(Color)
		local h, s, v = Color3.toHSV(Color)
		if s <= 0 or v <= 0 then
			h = hue
		end
		setHSV(h, s, v)
		currentColor = Color
		option.visualize2.BackgroundColor3 = Color
		hexBox.Text = "#" .. Color:ToHex()
	end

	hexBox.Focused:Connect(function() tween(hexStroke, 0.15, {Color = theme.Accent, Transparency = 0}) end)
	hexBox.FocusLost:Connect(function()
		tween(hexStroke, 0.15, {Color = theme.Fill, Transparency = theme.LineAlpha})
		local text = hexBox.Text:gsub("#", ""):gsub("%s", "")
		if #text == 6 and not text:find("[^%x]") then
			local r = tonumber(text:sub(1, 2), 16)
			local g = tonumber(text:sub(3, 4), 16)
			local b = tonumber(text:sub(5, 6), 16)
			option:updateVisuals(Color3.fromRGB(r, g, b))
		else
			hexBox.Text = "#" .. currentColor:ToHex()
		end
	end)

	local function updateSV(input)
		local x = math.clamp((input.Position.X - option.satval.AbsolutePosition.X) / math.max(option.satval.AbsoluteSize.X, 1), 0, 1)
		local y = math.clamp((input.Position.Y - option.satval.AbsolutePosition.Y) / math.max(option.satval.AbsoluteSize.Y, 1), 0, 1)
		setHSV(hue, x, 1 - y)
	end

	local function updateHue(input)
		local x = math.clamp((input.Position.X - option.hue.AbsolutePosition.X) / math.max(option.hue.AbsoluteSize.X, 1), 0, 1)
		setHSV(math.min(x, 0.999), sat, val)
	end

	option.satval.InputBegan:Connect(function(input)
		if isPress(input) then
			editingSV = true
			activeInput = input
			updateSV(input)
		end
	end)

	option.hue.InputBegan:Connect(function(input)
		if isPress(input) then
			editingHue = true
			activeInput = input
			updateHue(input)
		end
	end)

	inputService.InputChanged:Connect(function(input)
		if not (editingHue or editingSV) then return end
		if input.UserInputType == moveInput or (input.UserInputType == touchInput and input == activeInput) then
			if editingHue then
				updateHue(input)
			else
				updateSV(input)
			end
		end
	end)

	inputService.InputEnded:Connect(function(input)
		if isPress(input) then
			editingHue = false
			editingSV = false
			activeInput = nil
		end
	end)

	--nút điều khiển
	local half = (svW - 6) / 2
	local resetBtn = miniButton(body, "Reset", 10, 204, half, 28, false)
	local undoBtn = miniButton(body, "Undo", 16 + half, 204, half, 28, false)
	local setBtn = miniButton(body, "Set", 10, 238, half, 28, true)
	local rainbowBtn = miniButton(body, "Rainbow", 16 + half, 238, half, 28, false)

	resetBtn.button.Activated:Connect(function()
		if rainbowEnabled then return end
		previousColors = {originalColor}
		option:SetColor(originalColor)
	end)

	undoBtn.button.Activated:Connect(function()
		if rainbowEnabled then return end
		local Num = #previousColors == 1 and 0 or 1
		option:SetColor(previousColors[#previousColors - Num])
		if #previousColors ~= 1 then
			table.remove(previousColors, #previousColors)
		end
	end)

	setBtn.button.Activated:Connect(function()
		if rainbowEnabled then return end
		table.insert(previousColors, currentColor)
		option:SetColor(currentColor)
	end)

	rainbowBtn.button.Activated:Connect(function()
		rainbowEnabled = not rainbowEnabled
		if rainbowEnabled then
			rainbowLoop = runService.Heartbeat:Connect(function()
				option:SetColor(chromaColor)
				rainbowBtn.tint = chromaColor
				rainbowBtn.label.TextColor3 = chromaColor
			end)
		else
			if rainbowLoop then
				rainbowLoop:Disconnect()
				rainbowLoop = nil
			end
			option:SetColor(previousColors[#previousColors])
			rainbowBtn.tint = nil
			rainbowBtn.paint()
		end
	end)

	setupPopup(option, option.main, wrapper, scale, function()
		return W, H, -8
	end, function(open)
		if option.setSwatchOpen then
			option.setSwatchOpen(open)
		end
	end)

	return option
end

local function createColor(option, parent, holder)
	local hoverV, openV = 0, 0

	option.main = library:Create("TextButton", {
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, ROW_H),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 1,
		Parent = parent.content
	})
	corner(option.main, 8)

	local label = library:Create("TextLabel", {
		Position = UDim2.new(0, 10, 0, 0),
		Size = UDim2.new(1, -62, 1, 0),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = option.main
	})

	option.visualize = library:Create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0, 32, 0, 18),
		BackgroundColor3 = option.color,
		Parent = option.main
	})
	corner(option.visualize, 5)
	option.swatchStroke = stroke(option.visualize, theme.Fill, 1, 0.8)

	local function paint()
		option.main.BackgroundTransparency = c01(mix(1, 0.94, hoverV))
		option.swatchStroke.Color = theme.Fill:Lerp(theme.Accent, c01(openV))
		option.swatchStroke.Transparency = c01(mix(mix(0.8, 0.5, hoverV), 0, c01(openV)))
	end
	local hoverM = motor(0, function(v) hoverV = v; paint() end, 22, 1)
	local openM = motor(0, function(v) openV = v; paint() end, 22, 1)
	option.setSwatchOpen = function(open) openM:Goal(open and 1 or 0) end

	interact(option.main, function(h)
		hoverM:Goal(h and 1 or 0)
	end)
	option.main.Activated:Connect(function()
		if not option.mainHolder then
			createColorPickerWindow(option)
		end
		if option.open then
			option:Close()
		else
			option:Open()
		end
	end)
	attachTooltip(option.main, option)

	function option:SetColor(newColor)
		if self.mainHolder then
			self:updateVisuals(newColor)
		end
		self.visualize.BackgroundColor3 = newColor
		library.flags[self.flag] = newColor
		self.color = newColor
		self.callback(newColor)
	end

	setmetatable(option, {__newindex = function(t, i, v)
		if i == "Text" then
			label.Text = tostring(v)
		else
			rawset(t, i, v)
		end
	end})
end

local function loadOptions(option, holder)
	for _, newOption in next, option.options do
		if newOption.type == "label" then
			createLabel(newOption, option)
		elseif newOption.type == "divider" then
			createDivider(newOption, option)
		elseif newOption.type == "toggle" then
			createToggle(newOption, option)
		elseif newOption.type == "button" then
			createButton(newOption, option)
		elseif newOption.type == "list" then
			createList(newOption, option, holder)
		elseif newOption.type == "box" then
			createBox(newOption, option)
		elseif newOption.type == "bind" then
			createBind(newOption, option)
		elseif newOption.type == "slider" then
			createSlider(newOption, option)
		elseif newOption.type == "color" then
			createColor(newOption, option, holder)
		elseif newOption.type == "folder" then
			newOption:init()
		end
	end
end

local function getFnctions(parent)
	function parent:AddLabel(option)
		option = typeof(option) == "table" and option or {}
		option.text = tostring(option.text)
		option.type = "label"
		option.position = #self.options
		table.insert(self.options, option)

		return option
	end

	function parent:AddDivider()
		local option = {type = "divider", position = #self.options}
		table.insert(self.options, option)

		return option
	end

	function parent:AddToggle(option)
		option = typeof(option) == "table" and option or {}
		option.text = tostring(option.text)
		option.state = typeof(option.state) == "boolean" and option.state or false
		option.callback = typeof(option.callback) == "function" and option.callback or function() end
		option.type = "toggle"
		option.position = #self.options
		option.flag = option.flag or option.text
		library.flags[option.flag] = option.state
		table.insert(self.options, option)

		return option
	end

	function parent:AddButton(option)
		option = typeof(option) == "table" and option or {}
		option.text = tostring(option.text)
		option.callback = typeof(option.callback) == "function" and option.callback or function() end
		option.type = "button"
		option.position = #self.options
		option.flag = option.flag or option.text
		table.insert(self.options, option)

		return option
	end

	function parent:AddBind(option)
		option = typeof(option) == "table" and option or {}
		option.text = tostring(option.text)
		option.key = (option.key and option.key.Name) or option.key or "F"
		option.hold = typeof(option.hold) == "boolean" and option.hold or false
		option.callback = typeof(option.callback) == "function" and option.callback or function() end
		option.type = "bind"
		option.position = #self.options
		option.flag = option.flag or option.text
		library.flags[option.flag] = option.key
		table.insert(self.options, option)

		return option
	end

	function parent:AddSlider(option)
		option = typeof(option) == "table" and option or {}
		option.text = tostring(option.text)
		option.min = typeof(option.min) == "number" and option.min or 0
		option.max = typeof(option.max) == "number" and option.max or 0
		option.dual = typeof(option.dual) == "boolean" and option.dual or false
		option.value = math.clamp(typeof(option.value) == "number" and option.value or option.min, option.min, option.max)
		option.value2 = typeof(option.value2) == "number" and option.value2 or option.max
		option.callback = typeof(option.callback) == "function" and option.callback or function() end
		option.float = typeof(option.value) == "number" and option.float or 1
		option.type = "slider"
		option.position = #self.options
		option.flag = option.flag or option.text
		library.flags[option.flag] = option.value
		table.insert(self.options, option)

		return option
	end

	function parent:AddList(option)
		option = typeof(option) == "table" and option or {}
		option.text = tostring(option.text)
		option.values = typeof(option.values) == "table" and option.values or {}
		option.value = tostring(option.value or option.values[1] or "")
		option.callback = typeof(option.callback) == "function" and option.callback or function() end
		option.open = false
		option.type = "list"
		option.position = #self.options
		option.flag = option.flag or option.text
		library.flags[option.flag] = option.value
		table.insert(self.options, option)

		return option
	end

	function parent:AddBox(option)
		option = typeof(option) == "table" and option or {}
		option.text = tostring(option.text)
		option.value = tostring(option.value or "")
		option.callback = typeof(option.callback) == "function" and option.callback or function() end
		option.type = "box"
		option.position = #self.options
		option.flag = option.flag or option.text
		library.flags[option.flag] = option.value
		table.insert(self.options, option)

		return option
	end

	function parent:AddColor(option)
		option = typeof(option) == "table" and option or {}
		option.text = tostring(option.text)
		option.color = typeof(option.color) == "table" and Color3.new(tonumber(option.color[1]), tonumber(option.color[2]), tonumber(option.color[3])) or option.color or Color3.new(1, 1, 1)
		option.callback = typeof(option.callback) == "function" and option.callback or function() end
		option.open = false
		option.type = "color"
		option.position = #self.options
		option.flag = option.flag or option.text
		library.flags[option.flag] = option.color
		table.insert(self.options, option)

		return option
	end

	function parent:AddFolder(title)
		local option = {}
		option.title = tostring(title)
		option.options = {}
		option.open = false
		option.type = "folder"
		option.position = #self.options
		option.root = parent.root or parent
		table.insert(self.options, option)

		getFnctions(option)

		function option:init()
			createOptionHolder(self.title, parent.content, self, true)
			loadOptions(self, parent)
		end

		return option
	end
end

function library:CreateWindow(title)
	local window = {title = tostring(title), options = {}, open = true, canInit = true, init = false, position = #self.windows}
	getFnctions(window)

	table.insert(library.windows, window)

	return window
end

--Thông báo góc phải dưới
function library:Notify(info, duration)
	if type(info) ~= "table" then
		info = {Content = tostring(info), Duration = duration}
	end
	if not self.base then
		self.pendingNotify = self.pendingNotify or {}
		table.insert(self.pendingNotify, info)
		return
	end

	local title = info.Title or info.title
	local content = info.Content or info.Description or info.Text or info.content or ""
	local lifetime = tonumber(info.Duration or info.Time or info.duration) or 4

	if not self.notifyHolder then
		self.notifyHolder = library:Create("Frame", {
			Name = "Notifications",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -16, 1, -16),
			Size = UDim2.new(0, NOTIFY_W, 1, -32),
			BackgroundTransparency = 1,
			ZIndex = POPUP_Z + 20,
			Parent = self.base
		})
		library:Create("UIListLayout", {
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			Parent = self.notifyHolder
		})
		self.notifyCount = 0
	end
	self.notifyCount = self.notifyCount + 1

	local innerW = NOTIFY_W - 32
	local titleH = title and 18 or 0
	local contentH = content ~= "" and textService:GetTextSize(content, 12, Enum.Font.GothamMedium, Vector2.new(innerW, 1000)).Y or 0
	local gap = (title and content ~= "") and 3 or 0
	local height = 16 + titleH + gap + contentH + 16 + 3

	local wrapper = library:Create("Frame", {
		LayoutOrder = self.notifyCount,
		Size = UDim2.new(1, 0, 0, height),
		BackgroundTransparency = 1,
		Parent = self.notifyHolder
	})
	local slide = library:Create("Frame", {
		Position = UDim2.new(0, 340, 0, 0),
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Parent = wrapper
	})
	shadow(slide)
	local toast = library:Create("TextButton", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = theme.Header,
		ClipsDescendants = true,
		Parent = slide
	})
	corner(toast, 10)
	stroke(toast, theme.Fill, 1, 0.86)

	local y = 14
	if title then
		library:Create("TextLabel", {
			Position = UDim2.new(0, 16, 0, y),
			Size = UDim2.new(1, -32, 0, 18),
			BackgroundTransparency = 1,
			Text = tostring(title),
			TextSize = 13,
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = toast
		})
		y = y + titleH + gap
	end
	if content ~= "" then
		library:Create("TextLabel", {
			Position = UDim2.new(0, 16, 0, y),
			Size = UDim2.new(1, -32, 0, contentH),
			BackgroundTransparency = 1,
			Text = tostring(content),
			TextSize = 12,
			TextColor3 = theme.Dim,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Parent = toast
		})
	end

	--thanh thời gian chạy ngắn dần
	local bar = library:Create("Frame", {
		Position = UDim2.new(0, 16, 1, -7),
		Size = UDim2.new(1, -32, 0, 2),
		BackgroundColor3 = theme.Accent,
		BackgroundTransparency = 0.25,
		Parent = toast
	})
	corner(bar, 1)

	local closed = false
	local slideM
	local function dismiss()
		if closed then return end
		closed = true
		slideM:Goal(340)
		task.delay(0.45, function()
			wrapper:Destroy()
		end)
	end
	slideM = motor(340, function(v) slide.Position = UDim2.new(0, v, 0, 0) end, 14, 0.85)
	slideM:Goal(0)
	tween(bar, lifetime, {Size = UDim2.new(0, 0, 0, 2)}, Enum.EasingStyle.Linear)
	task.delay(lifetime, dismiss)
	toast.Activated:Connect(dismiss)

	return {Close = dismiss}
end

--Nút tròn bật / tắt UI trên điện thoại (kéo được)
local function createMobileButton()
	if library.mobileGui or not library.base then return end
	local btn = library:Create("TextButton", {
		Name = "MobileToggle",
		ZIndex = POPUP_Z - 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 36, 0, 90),
		Size = UDim2.new(0, 44, 0, 44),
		BackgroundColor3 = theme.Header,
		Parent = library.base
	})
	corner(btn, 22)
	stroke(btn, theme.Fill, 1, 0.8)
	for i = -1, 1 do
		local bar = library:Create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, i * 5),
			Size = UDim2.new(0, 16, 0, 2),
			BackgroundColor3 = theme.Text,
			Parent = btn
		})
		corner(bar, 1)
	end
	library.mobileGui = btn

	local startInput, startMouse, startPosV, moved
	btn.InputBegan:Connect(function(input)
		if isPress(input) then
			startInput = input
			startMouse = input.Position
			startPosV = btn.Position
			moved = false
		end
	end)
	inputService.InputChanged:Connect(function(input)
		if not startInput then return end
		if input.UserInputType == moveInput or (input.UserInputType == touchInput and input == startInput) then
			local d = input.Position - startMouse
			if d.Magnitude > 6 then
				moved = true
			end
			if moved then
				local screen = screenSize()
				btn.Position = UDim2.new(0, math.clamp(startPosV.X.Offset + d.X, 22, math.max(22, screen.X - 22)), 0, math.clamp(startPosV.Y.Offset + d.Y, 22, math.max(22, screen.Y - 22)))
			end
		end
	end)
	inputService.InputEnded:Connect(function(input)
		if startInput and isPress(input) then
			if not moved then
				library:Close()
			end
			startInput = nil
		end
	end)
end

function library:Init()
	self.base = self.base or self:Create("ScreenGui")
	self.base.Name = "ToraScript"
	self.base.ResetOnSpawn = false
	self.base.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local container
	if syn and syn.protect_gui then
		pcall(syn.protect_gui, self.base)
	elseif get_hidden_gui then
		pcall(get_hidden_gui, self.base)
	elseif gethui then
		local ok, hidden = pcall(gethui)
		if ok and typeof(hidden) == "Instance" then
			container = hidden
		end
	end
	local ok = pcall(function()
		self.base.Parent = container or game:GetService("CoreGui")
	end)
	if not ok or not self.base.Parent then
		self.base.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	end

	--điểm gốc để tính vị trí popup, không phụ thuộc vào GuiInset
	self.origin = self.origin or self:Create("Frame", {
		Name = "Origin",
		Size = UDim2.new(0, 0, 0, 0),
		BackgroundTransparency = 1,
		Parent = self.base
	})

	for _, window in next, self.windows do
		if window.canInit and not window.init then
			window.init = true
			createOptionHolder(window.title, self.base, window)
			loadOptions(window)
		end
	end

	if self.mobileButton == true or (self.mobileButton == nil and isMobile) then
		createMobileButton()
	end

	if self.pendingNotify then
		local queued = self.pendingNotify
		self.pendingNotify = nil
		for _, info in ipairs(queued) do
			self:Notify(info)
		end
	end
	return self.base
end

function library:Close()
	self.open = not self.open
	if self.activePopup then
		self.activePopup:Close()
	end
	hideTip()
	for _, window in next, self.windows do
		if window.main then
			if self.open then
				window.main.Visible = true
				if window.introM then
					window.introM:Snap(0.95)
					window.introM:Goal(1)
				end
			else
				if window.introM then
					window.introM:Goal(0.95)
				end
				task.delay(0.12, function()
					if not library.open then
						window.main.Visible = false
					end
				end)
			end
		end
	end
end

function library:Destroy()
	if self.activePopup then
		self.activePopup:Close()
	end
	if self.base then
		self.base:Destroy()
	end
end

--Đóng popup khi bấm ra ngoài
inputService.InputBegan:Connect(function(input)
	if isPress(input) and library.activePopup then
		local popup = library.activePopup
		local pos = input.Position
		local inPopup = popup.mainHolder and insideObj(popup.mainHolder, pos)
		local inAnchor = popup.anchor and insideObj(popup.anchor, pos)
		if not inPopup and not inAnchor then
			popup:Close()
		end
	end
end)

--Kéo window
inputService.InputChanged:Connect(function(input)
	if not dragging then return end
	if input.UserInputType == moveInput or (input.UserInputType == touchInput and input == dragInput) then
		update(input)
	end
end)

inputService.InputEnded:Connect(function(input)
	if dragging and isPress(input) then
		dragging = false
		dragInput = nil
	end
end)

--Chống AFK
task.spawn(function()
	task.wait(1)
	pcall(function()
		local VirtualUser = game:GetService("VirtualUser")
		game:GetService("Players").LocalPlayer.Idled:Connect(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end)
end)

return library
