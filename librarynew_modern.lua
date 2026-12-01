--[[
	Tora UI Library - bản thiết kế lại (đen trắng, hiện đại)

	API giữ nguyên như bản gốc:
		local window = library:CreateWindow("Title")
		window:AddLabel / AddToggle / AddButton / AddBind / AddSlider / AddList / AddBox / AddColor / AddFolder
		library:Init()
		library:Close()          -- ẩn / hiện toàn bộ UI
		library.flags

	Mới:
		library.theme            -- bảng màu (sửa trước khi Init nếu muốn)
		library:SetAccent(c)     -- c là Color3 hoặc tên trong library.themes ("White", "Crimson", ...)
]]

local library = {flags = {}, windows = {}, open = true, zIndex = 1}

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
local WIDTH = isMobile and 224 or 244
local GAP = 14
local START_X, START_Y = 20, 20
local HEADER_H = 42
local FOLDER_H = 34
local ROW_H = 34
local POPUP_Z = 10000

--Theme (đen trắng)
library.themes = {
	White = Color3.fromRGB(255, 255, 255),
	Silver = Color3.fromRGB(190, 190, 190),
	Crimson = Color3.fromRGB(255, 65, 65),
	Indigo = Color3.fromRGB(112, 120, 255),
	Emerald = Color3.fromRGB(46, 204, 133),
}

local theme = {
	Background = Color3.fromRGB(10, 10, 10),
	Header = Color3.fromRGB(16, 16, 16),
	Folder = Color3.fromRGB(14, 14, 14),
	Element = Color3.fromRGB(23, 23, 23),
	ElementHover = Color3.fromRGB(33, 33, 33),
	Track = Color3.fromRGB(38, 38, 38),
	Stroke = Color3.fromRGB(40, 40, 40),
	StrokeHover = Color3.fromRGB(80, 80, 80),
	Muted = Color3.fromRGB(100, 100, 100),
	SubText = Color3.fromRGB(145, 145, 145),
	Dim = Color3.fromRGB(190, 190, 190),
	Text = Color3.fromRGB(242, 242, 242),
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

--From: https://devforum.roblox.com/t/how-to-create-a-simple-rainbow-effect-using-tweenService/221849/2
local chromaColor = Color3.fromRGB(255, 0, 0)
local rainbowTime = 5
runService.Heartbeat:Connect(function()
	chromaColor = Color3.fromHSV(tick() % rainbowTime / rainbowTime, 1, 1)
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

--Theme helpers
local refreshers = {}
local function onTheme(fn)
	table.insert(refreshers, fn)
	return fn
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

--UI helpers
local function corner(parent, radius)
	return library:Create("UICorner", {CornerRadius = UDim.new(0, radius), Parent = parent})
end

local function stroke(parent, color, thickness, transparency)
	return library:Create("UIStroke", {
		Color = color or theme.Stroke,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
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

local function setChevronColor(chevron, color)
	for _, arm in ipairs(chevron.arms) do
		tween(arm, 0.2, {BackgroundColor3 = color})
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
	stroke(body, theme.Stroke, 1)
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

--Nút nhỏ dùng trong color picker
local function miniButton(parent, text, x, y, w, h, primary)
	local btn = library:Create("TextButton", {
		Position = UDim2.new(0, x, 0, y),
		Size = UDim2.new(0, w, 0, h),
		BackgroundColor3 = theme.Element,
		Parent = parent
	})
	corner(btn, 7)
	local btnStroke = stroke(btn, theme.Stroke, 1)
	local fill = library:Create("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = primary and 0 or 1,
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
		TextColor3 = primary and theme.OnAccent or theme.Text,
		Parent = btn
	})
	local hovering = false
	local function render()
		if primary then
			tween(fill, 0.15, {BackgroundTransparency = hovering and 0.12 or 0})
		else
			tween(btn, 0.15, {BackgroundColor3 = hovering and theme.ElementHover or theme.Element})
			tween(btnStroke, 0.15, {Color = hovering and theme.StrokeHover or theme.Stroke})
		end
	end
	onTheme(function()
		if primary then label.TextColor3 = theme.OnAccent end
		render()
	end)
	btn.InputBegan:Connect(function(input)
		if input.UserInputType == moveInput then
			hovering = true
			render()
		end
	end)
	btn.InputEnded:Connect(function(input)
		if input.UserInputType == moveInput then
			hovering = false
			render()
		end
	end)
	return btn, label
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
	local card, header, titleLabel

	if subHolder then
		parentTable.main = library:Create("Frame", {
			LayoutOrder = parentTable.position,
			Size = UDim2.new(1, 0, 0, size),
			BackgroundColor3 = theme.Folder,
			ClipsDescendants = true,
			Parent = parent
		})
		corner(parentTable.main, 8)
		stroke(parentTable.main, theme.Stroke, 1, 0.3)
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
			ClipsDescendants = true,
			Active = true,
			Parent = parentTable.main
		})
		corner(card, 10)
		stroke(card, theme.Stroke, 1)

		header = library:Create("TextButton", {
			Size = UDim2.new(1, 0, 0, size),
			BackgroundColor3 = theme.Header,
			Parent = card
		})
		corner(header, 10)
		--che góc bo phía dưới của header
		library:Create("Frame", {
			Position = UDim2.new(0, 0, 0.5, 0),
			Size = UDim2.new(1, 0, 0.5, 0),
			BackgroundColor3 = theme.Header,
			Parent = header
		})
		--đường kẻ chân header: nét nhấn duy nhất, mờ dần sang phải
		local hairline = library:Create("Frame", {
			Position = UDim2.new(0, 0, 1, -1),
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Parent = header
		})
		local hairGradient = accentGradient(hairline, 0)
		hairGradient.Transparency = NumberSequence.new(0.25, 1)

		--hiệu ứng xuất hiện nhẹ
		local intro = library:Create("UIScale", {Scale = 0.95, Parent = parentTable.main})
		task.delay(0.06 * (parentTable.position or 0), function()
			tween(intro, 0.4, {Scale = 1}, Enum.EasingStyle.Back)
		end)
	end

	titleLabel = library:Create("TextLabel", {
		Position = UDim2.new(0, subHolder and 12 or 14, 0, 0),
		Size = UDim2.new(1, -52, 1, 0),
		BackgroundTransparency = 1,
		Text = holderTitle,
		TextSize = subHolder and 12 or 14,
		Font = subHolder and Enum.Font.GothamSemibold or Enum.Font.GothamBold,
		TextColor3 = (subHolder and not parentTable.open) and theme.SubText or theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = header
	})

	local chevronBox = library:Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -20, 0.5, 0),
		Size = UDim2.new(0, 20, 0, 20),
		BackgroundTransparency = 1,
		Parent = header
	})
	local chevron = createChevron(chevronBox, 12, theme.SubText)
	chevron.holder.Rotation = parentTable.open and 0 or -90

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
			ScrollBarImageTransparency = 0.45,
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

	local function setOpen(state)
		parentTable.open = state
		tween(chevron.holder, 0.22, {Rotation = state and 0 or -90})
		if subHolder then
			tween(titleLabel, 0.2, {TextColor3 = state and theme.Text or theme.SubText})
		end
		local h = targetHeight()
		tween(parentTable.main, 0.25, {Size = subHolder and UDim2.new(1, 0, 0, h) or UDim2.new(0, WIDTH, 0, h)})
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

local function createToggle(option, parent)
	local hovering = false

	local main = library:Create("TextButton", {
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, ROW_H),
		BackgroundColor3 = theme.ElementHover,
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
		BackgroundColor3 = theme.Track,
		Parent = main
	})
	corner(track, 10)
	local trackStroke = stroke(track, theme.Stroke, 1)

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

	local function render(animated)
		local on = option.state
		local t = animated and 0.2 or 0
		tween(knob, t, {
			Position = on and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
			BackgroundColor3 = on and theme.OnAccent or theme.SubText
		})
		tween(fill, t, {BackgroundTransparency = on and 0 or 1})
		tween(trackStroke, t, {Color = on and theme.Accent or (hovering and theme.StrokeHover or theme.Stroke)})
		tween(main, animated and 0.12 or 0, {BackgroundTransparency = hovering and 0.4 or 1})
	end
	render(false)
	onTheme(function() render(false) end)

	main.InputBegan:Connect(function(input)
		if input.UserInputType == moveInput then
			hovering = true
			render(true)
		end
	end)
	main.InputEnded:Connect(function(input)
		if input.UserInputType == moveInput then
			hovering = false
			render(true)
		end
	end)
	main.Activated:Connect(function()
		option:SetState(not option.state)
	end)

	function option:SetState(state)
		library.flags[self.flag] = state
		self.state = state
		render(true)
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
	local hovering, pressing = false, false

	local main = library:Create("TextButton", {
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundColor3 = theme.Element,
		Parent = parent.content
	})
	corner(main, 8)
	local mainStroke = stroke(main, theme.Stroke, 1)

	local fill = library:Create("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		Parent = main
	})
	corner(fill, 8)
	accentGradient(fill, 0)

	local label = library:Create("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 13,
		Font = Enum.Font.GothamSemibold,
		Parent = main
	})

	local function render()
		tween(main, 0.15, {BackgroundColor3 = hovering and theme.ElementHover or theme.Element})
		tween(mainStroke, 0.15, {Color = (hovering or pressing) and theme.StrokeHover or theme.Stroke})
		tween(fill, pressing and 0.08 or 0.3, {BackgroundTransparency = pressing and 0 or 1})
		tween(label, pressing and 0.08 or 0.3, {TextColor3 = pressing and theme.OnAccent or theme.Text})
	end
	onTheme(render)

	main.InputBegan:Connect(function(input)
		if input.UserInputType == moveInput then
			hovering = true
			render()
		elseif isPress(input) then
			pressing = true
			render()
		end
	end)
	main.InputEnded:Connect(function(input)
		if input.UserInputType == moveInput then
			hovering = false
			pressing = false
			render()
		elseif isPress(input) then
			pressing = false
			render()
		end
	end)
	main.Activated:Connect(function()
		library.flags[option.flag] = true
		option.callback()
	end)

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
	local hovering = false
	local loop
	local text = formatKey(option.key)

	local main = library:Create("TextButton", {
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, ROW_H),
		BackgroundColor3 = theme.ElementHover,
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
		BackgroundColor3 = theme.Element,
		Parent = main
	})
	corner(chip, 6)
	local chipStroke = stroke(chip, theme.Stroke, 1)

	local bindinput = library:Create("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = text,
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		Parent = chip
	})

	local function render()
		tween(main, 0.12, {BackgroundTransparency = (hovering and not binding) and 0.4 or 1})
		tween(chip, 0.15, {BackgroundColor3 = binding and theme.Accent or (hovering and theme.ElementHover or theme.Element)})
		tween(chipStroke, 0.15, {Color = binding and theme.Accent or (hovering and theme.StrokeHover or theme.Stroke)})
		tween(bindinput, 0.15, {TextColor3 = binding and theme.OnAccent or theme.Text})
	end
	onTheme(render)

	main.InputBegan:Connect(function(input)
		if input.UserInputType == moveInput then
			hovering = true
			render()
		end
	end)

	main.InputEnded:Connect(function(input)
		if isPress(input) then
			binding = true
			bindinput.Text = "..."
			sizeLabel(chipWidth("..."))
			tween(chip, 0.2, {Size = UDim2.new(0, chipWidth("..."), 0, 22)})
			render()
		elseif input.UserInputType == moveInput then
			hovering = false
			render()
		end
	end)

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
		render()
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
	local sliding, hovering, activeInput

	local function getRange()
		local r = option.max - option.min
		return r == 0 and 1 or r
	end

	local main = library:Create("Frame", {
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, 50),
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
		BackgroundColor3 = theme.Element,
		Parent = main
	})
	corner(valueRound, 6)
	local valueStroke = stroke(valueRound, theme.Stroke, 1)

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
		Position = UDim2.new(0, 10, 0, 36),
		Size = UDim2.new(1, -20, 0, 6),
		BackgroundColor3 = theme.Track,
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
	local knobStroke = stroke(knob, theme.Background, 2)

	local hit = library:Create("Frame", {
		Position = UDim2.new(0, 0, 0, 26),
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundTransparency = 1,
		Parent = main
	})

	local function frac(v)
		return (v - option.min) / getRange()
	end

	local function render(animated)
		local t = animated and 0.08 or 0
		local zero = math.clamp(0, option.min, option.max)
		local a = frac(math.min(zero, option.value))
		local b = frac(math.max(zero, option.value))
		tween(fill, t, {Position = UDim2.new(a, 0, 0, 0), Size = UDim2.new(b - a, 0, 1, 0)})
		tween(knob, t, {Position = UDim2.new(frac(option.value), 0, 0.5, 0)})
	end

	local function highlight()
		local big = sliding or hovering
		tween(knob, 0.15, {Size = big and UDim2.new(0, 16, 0, 16) or UDim2.new(0, 12, 0, 12)})
		tween(valueStroke, 0.15, {Color = sliding and theme.Accent or theme.Stroke})
	end

	local function setFromInput(input)
		local x = (input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1)
		option:SetValue(option.min + math.clamp(x, 0, 1) * getRange())
	end

	hit.InputBegan:Connect(function(input)
		if isPress(input) then
			sliding = true
			activeInput = input
			lockScroll(parent, true)
			highlight()
			setFromInput(input)
		elseif input.UserInputType == moveInput then
			hovering = true
			highlight()
		end
	end)

	hit.InputEnded:Connect(function(input)
		if input.UserInputType == moveInput then
			hovering = false
			highlight()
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
			highlight()
		end
	end)

	inputvalue.Focused:Connect(function()
		tween(valueStroke, 0.15, {Color = theme.Accent})
	end)

	inputvalue.FocusLost:Connect(function()
		tween(valueStroke, 0.15, {Color = theme.Stroke})
		option:SetValue(tonumber(inputvalue.Text) or option.value)
	end)

	onTheme(function()
		knobStroke.Color = theme.Background
		highlight()
	end)

	function option:SetValue(value)
		value = roundTo(value, self.float)
		value = math.clamp(value, self.min, self.max)
		library.flags[self.flag] = value
		self.value = value
		inputvalue.Text = tostring(value)
		render(true)
		self.callback(value)
	end

	render(false)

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
	local ITEM_H, MAX_ITEMS = 30, 5
	option.items = {}

	local main = library:Create("TextButton", {
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, 46),
		BackgroundColor3 = theme.Element,
		Parent = parent.content
	})
	corner(main, 8)
	local mainStroke = stroke(main, theme.Stroke, 1)

	local caption = library:Create("TextLabel", {
		Position = UDim2.new(0, 12, 0, 7),
		Size = UDim2.new(1, -44, 0, 13),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 11,
		TextColor3 = theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = main
	})

	local listvalue = library:Create("TextLabel", {
		Position = UDim2.new(0, 12, 0, 22),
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

	local wrapper, body, scale = createPopup(WIDTH - 16, 100)

	local content = library:Create("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = theme.Accent,
		ScrollBarImageTransparency = 0.45,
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

	local function contentHeight()
		if valueCount == 0 then return 36 end
		return math.min(valueCount, MAX_ITEMS) * (ITEM_H + 2) + 6
	end

	local function resizePopup()
		wrapper.Size = UDim2.new(0, wrapper.Size.X.Offset, 0, contentHeight())
		content.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 8)
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(resizePopup)

	local hovering = false
	local function render()
		tween(main, 0.15, {BackgroundColor3 = hovering and theme.ElementHover or theme.Element})
		tween(mainStroke, 0.15, {Color = option.open and theme.Accent or (hovering and theme.StrokeHover or theme.Stroke)})
		tween(chevron.holder, 0.2, {Rotation = option.open and 180 or 0})
		setChevronColor(chevron, option.open and theme.Text or theme.SubText)
	end
	onTheme(render)

	setupPopup(option, main, wrapper, scale, function()
		local w = main.AbsoluteSize.X
		local h = contentHeight()
		wrapper.Size = UDim2.new(0, w, 0, h)
		content.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 8)
		return w, h, 0
	end, function() render() end)

	main.InputBegan:Connect(function(input)
		if input.UserInputType == moveInput then
			hovering = true
			render()
		end
	end)
	main.InputEnded:Connect(function(input)
		if input.UserInputType == moveInput then
			hovering = false
			render()
		end
	end)
	main.Activated:Connect(function()
		if option.open then
			option:Close()
		else
			option:Open()
		end
	end)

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
			BackgroundColor3 = theme.ElementHover,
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
				tween(btn, 0.12, {BackgroundTransparency = 0.35})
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
	local hovering, focused = false, false

	local main = library:Create("TextButton", {
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, 46),
		BackgroundColor3 = theme.Element,
		Parent = parent.content
	})
	corner(main, 8)
	local outline = stroke(main, theme.Stroke, 1)

	local caption = library:Create("TextLabel", {
		Position = UDim2.new(0, 12, 0, 7),
		Size = UDim2.new(1, -24, 0, 13),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 11,
		TextColor3 = theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = main
	})

	local inputvalue = library:Create("TextBox", {
		Position = UDim2.new(0, 12, 0, 22),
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

	local function render()
		tween(main, 0.15, {BackgroundColor3 = hovering and theme.ElementHover or theme.Element})
		tween(outline, 0.15, {Color = focused and theme.Accent or (hovering and theme.StrokeHover or theme.Stroke)})
	end
	onTheme(render)

	main.InputBegan:Connect(function(input)
		if input.UserInputType == moveInput then
			hovering = true
			render()
		end
	end)
	main.InputEnded:Connect(function(input)
		if input.UserInputType == moveInput then
			hovering = false
			render()
		end
	end)
	main.Activated:Connect(function()
		if not focused then inputvalue:CaptureFocus() end
	end)

	inputvalue.Focused:Connect(function()
		focused = true
		render()
	end)

	inputvalue.FocusLost:Connect(function(enter)
		focused = false
		render()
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
	local W, H = WIDTH, 272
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
	corner(option.satval, 6)

	local white = library:Create("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = option.satval
	})
	corner(white, 6)
	library:Create("UIGradient", {Transparency = NumberSequence.new(0, 1), Rotation = 0, Parent = white})

	local black = library:Create("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(0, 0, 0),
		Parent = option.satval
	})
	corner(black, 6)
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
	stroke(svDot, Color3.new(1, 1, 1), 2)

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
		Size = UDim2.new(0, 28, 0, 28),
		BackgroundColor3 = currentColor,
		Parent = body
	})
	corner(option.visualize2, 6)
	stroke(option.visualize2, theme.Stroke, 1)

	local hexHolder = library:Create("Frame", {
		Position = UDim2.new(0, 46, 0, 164),
		Size = UDim2.new(0, svW - 36, 0, 28),
		BackgroundColor3 = theme.Element,
		Parent = body
	})
	corner(hexHolder, 6)
	local hexStroke = stroke(hexHolder, theme.Stroke, 1)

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

	hexBox.Focused:Connect(function() tween(hexStroke, 0.15, {Color = theme.Accent}) end)
	hexBox.FocusLost:Connect(function()
		tween(hexStroke, 0.15, {Color = theme.Stroke})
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
	local resetBtn = miniButton(body, "Reset", 10, 202, half, 26, false)
	local undoBtn = miniButton(body, "Undo", 16 + half, 202, half, 26, false)
	local setBtn = miniButton(body, "Set", 10, 234, half, 26, true)
	local rainbowBtn, rainbowLabel = miniButton(body, "Rainbow", 16 + half, 234, half, 26, false)

	resetBtn.Activated:Connect(function()
		if rainbowEnabled then return end
		previousColors = {originalColor}
		option:SetColor(originalColor)
	end)

	undoBtn.Activated:Connect(function()
		if rainbowEnabled then return end
		local Num = #previousColors == 1 and 0 or 1
		option:SetColor(previousColors[#previousColors - Num])
		if #previousColors ~= 1 then
			table.remove(previousColors, #previousColors)
		end
	end)

	setBtn.Activated:Connect(function()
		if rainbowEnabled then return end
		table.insert(previousColors, currentColor)
		option:SetColor(currentColor)
	end)

	rainbowBtn.Activated:Connect(function()
		rainbowEnabled = not rainbowEnabled
		if rainbowEnabled then
			rainbowLoop = runService.Heartbeat:Connect(function()
				option:SetColor(chromaColor)
				rainbowLabel.TextColor3 = chromaColor
			end)
		else
			if rainbowLoop then
				rainbowLoop:Disconnect()
				rainbowLoop = nil
			end
			option:SetColor(previousColors[#previousColors])
			rainbowLabel.TextColor3 = theme.Text
		end
	end)

	setupPopup(option, option.main, wrapper, scale, function()
		return W, H, -8
	end, function(open)
		if option.swatchStroke then
			tween(option.swatchStroke, 0.15, {Color = open and theme.Accent or theme.Stroke})
		end
	end)

	return option
end

local function createColor(option, parent, holder)
	local hovering = false

	option.main = library:Create("TextButton", {
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, ROW_H),
		BackgroundColor3 = theme.ElementHover,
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
	option.swatchStroke = stroke(option.visualize, theme.Stroke, 1)

	local function render()
		tween(option.main, 0.12, {BackgroundTransparency = hovering and 0.4 or 1})
		tween(option.swatchStroke, 0.15, {Color = (option.open or hovering) and theme.StrokeHover or theme.Stroke})
	end

	option.main.InputBegan:Connect(function(input)
		if input.UserInputType == moveInput then
			hovering = true
			render()
		end
	end)
	option.main.InputEnded:Connect(function(input)
		if input.UserInputType == moveInput then
			hovering = false
			render()
		end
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
	return self.base
end

function library:Close()
	self.open = not self.open
	if self.activePopup then
		self.activePopup:Close()
	end
	for _, window in next, self.windows do
		if window.main then
			window.main.Visible = self.open
		end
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
