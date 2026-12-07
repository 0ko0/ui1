local library = {
	flags = {}, windows = {}, open = true, zIndex = 1, mobileButton = nil,
	uiScale = 1, scaleSetting = "auto", toggleKey = nil, notifyPosition = nil,
	useIcons = true,
}

--Services
local runService = game:GetService("RunService")
local tweenService = game:GetService("TweenService")
local textService = game:GetService("TextService")
local inputService = game:GetService("UserInputService")
local guiService = game:GetService("GuiService")
local ui = Enum.UserInputType.MouseButton1
local touchInput = Enum.UserInputType.Touch
local moveInput = Enum.UserInputType.MouseMovement

--Theo dõi các kết nối toàn cục để library:Destroy() dọn sạch được
local connections = {}
local function bind(signal, fn)
	local c = signal:Connect(fn)
	connections[#connections + 1] = c
	return c
end

--Icon module (Footagesus/Icons): lucide / solar / craft / geist / sfsymbols / gravity
--Gói icon chỉ tải khi có icon được dùng lần đầu. Tải lỗi thì UI tự quay về dạng không icon.
local IconModule = (function()
	local cloneref = (cloneref or clonereference or function(instance)
		return instance
	end)
	local HttpService = cloneref(game:GetService("HttpService"))

	local function IsExploit()
		return (request or http_request or (syn and syn.request) or (http and http.request)) and true or false
	end

	local function Get(url)
		if IsExploit() then
			return game:HttpGet(url)
		end
		return HttpService:GetAsync(url)
	end

	local PACK_URL = "https://raw.githubusercontent.com/Footagesus/Icons/refs/heads/main/%s/dist/Icons.lua"
	local KNOWN_PACKS = { lucide = true, solar = true, craft = true, geist = true, sfsymbols = true, gravity = true }
	local failedPacks = {}

	local IconModule = {
		IconsType = "lucide",

		New = nil,
		IconThemeTag = nil,
	}

	--IconModule.Icons.lucide / .solar / ...: gói được tải ở lần truy cập đầu tiên
	IconModule.Icons = setmetatable({}, {
		__index = function(icons, packName)
			if not KNOWN_PACKS[packName] or failedPacks[packName] then
				return nil
			end
			local ok, pack = pcall(function()
				return loadstring(Get(string.format(PACK_URL, packName)))()
			end)
			if ok and type(pack) == "table" then
				rawset(icons, packName, pack)
				return pack
			end
			failedPacks[packName] = true
			return nil
		end,
	})

	local function parseIconString(iconString)
		if type(iconString) == "string" then
			local splitIndex = iconString:find(":")
			if splitIndex then
				local iconType = iconString:sub(1, splitIndex - 1)
				local iconName = iconString:sub(splitIndex + 1)
				return iconType, iconName
			end
		end
		return nil, iconString
	end

	function IconModule.AddIcons(packName, iconsData)
		if type(packName) ~= "string" or type(iconsData) ~= "table" then
			error("AddIcons: packName must be string, iconsData must be table")
			return
		end

		if not IconModule.Icons[packName] then
			IconModule.Icons[packName] = {
				Icons = {},
				Spritesheets = {},
			}
		end

		for iconName, iconValue in pairs(iconsData) do
			if type(iconValue) == "number" or (type(iconValue) == "string" and iconValue:match("^rbxassetid://")) then
				local imageId = iconValue
				if type(iconValue) == "number" then
					imageId = "rbxassetid://" .. tostring(iconValue)
				end

				IconModule.Icons[packName].Icons[iconName] = {
					Image = imageId,
					ImageRectSize = Vector2.new(0, 0),
					ImageRectPosition = Vector2.new(0, 0),
					Parts = nil,
				}
				IconModule.Icons[packName].Spritesheets[imageId] = imageId
			elseif type(iconValue) == "table" then
				if iconValue.Image and iconValue.ImageRectSize and iconValue.ImageRectPosition then
					local imageId = iconValue.Image
					if type(imageId) == "number" then
						imageId = "rbxassetid://" .. tostring(imageId)
					end

					IconModule.Icons[packName].Icons[iconName] = {
						Image = imageId,
						ImageRectSize = iconValue.ImageRectSize,
						ImageRectPosition = iconValue.ImageRectPosition,
						Parts = iconValue.Parts,
					}

					if not IconModule.Icons[packName].Spritesheets[imageId] then
						IconModule.Icons[packName].Spritesheets[imageId] = imageId
					end
				else
					warn("AddIcons: Invalid spritesheet data format for icon '" .. iconName .. "'")
				end
			else
				warn("AddIcons: Unsupported data type for icon '" .. iconName .. "': " .. type(iconValue))
			end
		end
	end

	function IconModule.SetIconsType(iconType)
		IconModule.IconsType = iconType
	end

	function IconModule.Init(New, IconThemeTag)
		IconModule.New = New
		IconModule.IconThemeTag = IconThemeTag

		return IconModule
	end

	function IconModule.Icon(Icon, Type, DefaultFormat)
		DefaultFormat = DefaultFormat ~= false

		--số hoặc rbxassetid://...: dùng thẳng, không cần gói icon
		if type(Icon) == "number" then
			Icon = "rbxassetid://" .. tostring(Icon)
		end
		if type(Icon) == "string" and string.find(Icon, "^rbxassetid://") then
			return DefaultFormat
					and { Icon, { ImageRectSize = Vector2.new(0, 0), ImageRectPosition = Vector2.new(0, 0) } }
				or Icon
		end

		local iconType, iconName = parseIconString(Icon)

		local targetType = iconType or Type or IconModule.IconsType
		local targetName = iconName

		local iconSet = IconModule.Icons[targetType]

		if iconSet and iconSet.Icons and iconSet.Icons[targetName] then
			local sheet = iconSet.Spritesheets and iconSet.Spritesheets[tostring(iconSet.Icons[targetName].Image)]
			if sheet then
				return {
					sheet,
					iconSet.Icons[targetName],
				}
			end
		elseif iconSet and type(iconSet[targetName]) == "string" and string.find(iconSet[targetName], "rbxassetid://") then
			return DefaultFormat
					and {
						iconSet[targetName],
						{ ImageRectSize = Vector2.new(0, 0), ImageRectPosition = Vector2.new(0, 0) },
					}
				or iconSet[targetName]
		end
		return nil
	end

	function IconModule.GetIcon(Icon, Type)
		return IconModule.Icon(Icon, Type, false)
	end

	function IconModule.Icon2(Icon, Type, DefaultFormat)
		return IconModule.Icon(Icon, Type, true)
	end

	function IconModule.Image(IconConfig)
		local Icon = {
			Icon = IconConfig.Icon or nil,
			Type = IconConfig.Type,
			Colors = IconConfig.Colors or { (IconModule.IconThemeTag or Color3.new(1, 1, 1)), Color3.new(1, 1, 1) },
			Size = IconConfig.Size or UDim2.new(0, 24, 0, 24),

			IconFrame = nil,
		}

		local Colors = {}
		for index, color in next, Icon.Colors do
			Colors[index] = {
				ThemeTag = typeof(color) == "string" and color or nil,
				Color = typeof(color) == "Color3" and color or nil,
			}
		end
		local function colorAt(index)
			return Colors[index] or Colors[#Colors] or { Color = Color3.new(1, 1, 1) }
		end

		local IconLabel = IconModule.Icon2(Icon.Icon, Icon.Type)
		if not IconLabel then
			return Icon
		end
		local isrbxassetid = typeof(IconLabel) == "string" and string.find(IconLabel, "rbxassetid://") ~= nil
		local data = (not isrbxassetid) and IconLabel[2] or nil

		--dựng một ImageLabel: có IconModule.New (kèm ThemeTag) thì dùng New, không thì Instance.new
		local function make(props, color, parent)
			local New = IconModule.New
			if New then
				props.ImageColor3 = color.Color or nil
				props.ThemeTag = color.ThemeTag and { ImageColor3 = color.ThemeTag } or nil
				props.Parent = parent
				return New("ImageLabel", props)
			end
			local inst = Instance.new("ImageLabel")
			inst.BackgroundTransparency = 1
			inst.ImageColor3 = color.Color or Color3.new(1, 1, 1)
			for property, value in next, props do
				inst[property] = value
			end
			inst.Parent = parent
			return inst
		end

		local IconFrame = make({
			Size = Icon.Size,
			BackgroundTransparency = 1,
			Image = isrbxassetid and IconLabel or IconLabel[1],
			ImageRectSize = data and data.ImageRectSize or nil,
			ImageRectOffset = data and data.ImageRectPosition or nil,
		}, colorAt(1))

		if data and data.Parts then
			for index, part in next, data.Parts do
				local IconPartLabel = IconModule.Icon(part, Icon.Type)
				if IconPartLabel then
					make({
						Size = UDim2.new(1, 0, 1, 0),
						BackgroundTransparency = 1,
						Image = IconPartLabel[1],
						ImageRectSize = IconPartLabel[2].ImageRectSize,
						ImageRectOffset = IconPartLabel[2].ImageRectPosition,
					}, colorAt(1 + index), IconFrame)
				end
			end
		end

		Icon.IconFrame = IconFrame

		return Icon
	end

	return IconModule
end)()

--Layout (applyMetrics() chỉnh lại theo thiết bị trước khi dựng UI)
local WIDTH = 248
local GAP = 14
local START_X, START_Y = 20, 20
local HEADER_H = 44
local FOLDER_H = 34
local ROW_H = 36
local BUTTON_H = 38
local FIELD_H = 48
local ITEM_H = 30
local SLIDER_H = 52
local VALUE_H = 22
local TOUCH = false --true: đang dùng cảm ứng -> control to hơn, ngón tay bấm dễ hơn

--library.compact: bộ kích thước GỌN cho điện thoại (tự bật khi device == "Phone"; đặt true / false trước Init để ép).
--_pick(giá trị cảm ứng, giá trị chuột, giá trị gọn): chế độ gọn lấy giá trị thứ 3, còn lại như cũ.
function library._pick(touchValue, mouseValue, compactValue)
	if library.compact and compactValue ~= nil then
		return compactValue
	end
	if TOUCH then
		return touchValue
	end
	return mouseValue
end
--Chiều cao nội dung của một khung xếp bằng UIListLayout, theo đơn vị gốc của UI (đơn vị của Size / CanvasSize).
--AbsolutePosition / AbsoluteSize là pixel thật, đã nhân mọi UIScale phía trên (UIScale của root + hiệu ứng xuất hiện
--của window). Gán thẳng pixel đó vào CanvasSize thì khi scale < 1 canvas bị ngắn và cuộn không tới cuối,
--nên phải chia lại cho đúng hệ số co giãn thực tế của khung.
function library._contentHeight(frame)
	local k = 1
	local inst = frame
	while inst and inst ~= library.base do
		local sc = inst:FindFirstChildOfClass("UIScale")
		if sc and sc.Scale > 0 then
			k = k * sc.Scale
		end
		inst = inst.Parent
	end
	local top, bottom
	for _, child in ipairs(frame:GetChildren()) do
		if child:IsA("GuiObject") and child.Visible then
			local y0 = child.AbsolutePosition.Y
			local y1 = y0 + child.AbsoluteSize.Y
			if not top or y0 < top then top = y0 end
			if not bottom or y1 > bottom then bottom = y1 end
		end
	end
	if not top then return 0 end
	return math.max(0, math.ceil((bottom - top) / k - 0.01))
end

local POPUP_Z = 10000
local NOTIFY_W = 284

--Thiết bị & kích thước màn hình
--Kích thước thật của màn hình (pixel vật lý, chưa chia UIScale)
local function physicalSize()
	local s = library.base and library.base.AbsoluteSize or Vector2.new(0, 0)
	if s.X <= 0 or s.Y <= 0 then
		local cam = workspace.CurrentCamera
		s = (cam and cam.ViewportSize.X > 0 and cam.ViewportSize.Y > 0) and cam.ViewportSize or Vector2.new(1280, 720)
	end
	return s
end

--Kích thước màn hình theo đơn vị của UI (đã chia UIScale): mọi phép tính bố cục dùng giá trị này
local function screenSize()
	return physicalSize() / library.uiScale
end

local function detectDevice()
	local touch, keyboard, mouse = inputService.TouchEnabled, inputService.KeyboardEnabled, inputService.MouseEnabled
	if touch and not keyboard and not mouse then
		local s = physicalSize()
		return math.min(s.X, s.Y) >= 600 and "Tablet" or "Phone"
	end
	return "Desktop"
end

local function detectTouch()
	local device = library.device
	if device == "Phone" or device == "Tablet" then
		return true
	end
	return inputService.TouchEnabled and inputService:GetLastInputType() == Enum.UserInputType.Touch
end

--Thiết bị không có bàn phím (điện thoại / máy tính bảng thuần cảm ứng)
local function noKeyboard()
	return inputService.TouchEnabled and not inputService.KeyboardEnabled
end

local function applyMetrics()
	local device = library.device
	local compact = library.compact == true
	WIDTH = compact and 216 or (device == "Phone" and 228 or 248)
	START_X = (device == "Phone" or device == "Tablet") and 28 or 20
	START_Y = 20
	NOTIFY_W = compact and 244 or 284
	if compact then
		--điện thoại: nhỏ hơn bộ "cảm ứng" nhưng vẫn đủ chạm (kết hợp scale tự động 0.9 bên dưới)
		HEADER_H, FOLDER_H, ROW_H, BUTTON_H, FIELD_H, ITEM_H, SLIDER_H, VALUE_H = 42, 34, 38, 38, 48, 34, 54, 22
	elseif TOUCH then
		HEADER_H, FOLDER_H, ROW_H, BUTTON_H, FIELD_H, ITEM_H, SLIDER_H, VALUE_H = 46, 40, 42, 44, 52, 38, 62, 26
	else
		HEADER_H, FOLDER_H, ROW_H, BUTTON_H, FIELD_H, ITEM_H, SLIDER_H, VALUE_H = 44, 34, 36, 38, 48, 30, 52, 22
	end
end

--Hệ số co giãn tự động theo độ phân giải / loại thiết bị
local function computeAutoScale()
	local s = physicalSize()
	local device = library.device
	local base
	if device == "Tablet" then
		base = math.clamp(s.Y / 768, 1, 1.5)
	elseif device == "Phone" then
		base = 1
	else
		base = math.clamp(s.Y / 1080, 1, 3) --1080p = 100%, 4K khoảng 200%
	end
	if library.compact then
		base = base * 0.9 --chế độ gọn (điện thoại): thu nhỏ toàn bộ UI thêm 10%
	end
	--luôn đủ chỗ cho ít nhất 1 window (chiều ngang) và color picker (chiều dọc)
	local fitW = s.X / (WIDTH + START_X * 2)
	local fitH = s.Y / 330
	return math.clamp(math.min(base, fitW, fitH), 0.55, 3)
end

local function applyScale()
	if not (library.root and library.scaleObj) then return end
	local s = library.scaleSetting
	if type(s) ~= "number" then
		s = computeAutoScale()
	end
	s = math.clamp(s, 0.4, 4)
	library.uiScale = s
	library.scaleObj.Scale = s
	library.root.Size = UDim2.new(1 / s, 0, 1 / s, 0)
end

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
local dragging, dragInput, dragStart, startPos, dragObject, dragWindow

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
	--input.Position tính bằng pixel thật, chia UIScale để ra đơn vị của UI
	local delta = (input.Position - dragStart) / library.uiScale
	if dragWindow and delta.Magnitude > 4 then
		dragWindow.moved = true
	end
	local screen = screenSize()
	local x = math.clamp(startPos.X.Offset + delta.X, 60 - WIDTH, math.max(60, screen.X - 60))
	local y = math.clamp(startPos.Y.Offset + delta.Y, 0, math.max(0, screen.Y - 50))
	dragObject:TweenPosition(UDim2.new(startPos.X.Scale, x, startPos.Y.Scale, y), "Out", "Quint", 0.1, true)
	if dragWindow and dragWindow.main == dragObject then
		dragWindow.targetY = y
		if dragWindow.refreshLayout then
			dragWindow.refreshLayout()
		end
	end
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
	local refresher = function() m.apply(m.pos) end
	function m:Goal(v)
		if self.dead or v == self.goal then return end
		self.goal = v
		springs[self] = true
	end
	function m:Snap(v)
		if self.dead then return end
		self.pos, self.goal, self.vel = v, v, 0
		springs[self] = nil
		self.apply(v)
	end
	--Huỷ motor: gỡ khỏi lò xo + danh sách refresh (control / toast bị xoá thì không rò bộ nhớ)
	function m:Destroy()
		self.dead = true
		springs[self] = nil
		for i = #refreshers, 1, -1 do
			if refreshers[i] == refresher then
				table.remove(refreshers, i)
				break
			end
		end
	end
	table.insert(refreshers, refresher)
	apply(initial)
	return m
end

--From: https://devforum.roblox.com/t/how-to-create-a-simple-rainbow-effect-using-tweenService/221849/2
local rainbowTime = 5
local function chroma()
	return Color3.fromHSV(tick() % rainbowTime / rainbowTime, 1, 1)
end
bind(runService.Heartbeat, function(dt)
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

--Icon helpers: dựng ImageLabel từ module icon ở trên.
--name: "gói:tên" (vd "lucide:home"), "tên" (gói mặc định), rbxassetid://... hoặc số.
--Có thể truyền bảng {"tên1", "tên2"}: tên nào có thì dùng. Không có icon / tải lỗi -> nil (UI tự quay về dạng không icon).
local function resolveIcon(name)
	if library.useIcons == false or name == nil or name == "" then
		return nil
	end
	local list = type(name) == "table" and name or {name}
	for _, candidate in ipairs(list) do
		local ok, found = pcall(IconModule.Icon, candidate)
		if ok and found then
			return candidate
		end
	end
	return nil
end

local function createIcon(parent, name, size, color)
	local resolved = resolveIcon(name)
	if not resolved then
		return nil
	end
	local ok, result = pcall(IconModule.Image, {
		Icon = resolved,
		Size = UDim2.new(0, size, 0, size),
		Colors = {color, color},
	})
	local frame = ok and type(result) == "table" and result.IconFrame
	if not frame then
		return nil
	end
	frame.Name = "Icon"
	frame.BorderSizePixel = 0
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.new(0.5, 0, 0.5, 0)
	local layers = {frame}
	for _, child in ipairs(frame:GetChildren()) do
		if child:IsA("ImageLabel") then
			layers[#layers + 1] = child
		end
	end
	frame.Parent = parent
	return {holder = frame, layers = layers}
end

local function paintIcon(icon, color)
	if not icon then return end
	for _, layer in ipairs(icon.layers) do
		layer.ImageColor3 = color
	end
end

local function setIconTransparency(icon, value)
	if not icon then return end
	for _, layer in ipairs(icon.layers) do
		layer.ImageTransparency = value
	end
end

--Icon cho một dòng control: đặt bên trái, trả về (icon, độ dịch chữ sang phải)
local ICON_SHIFT = 24
local function rowIcon(option, parent, x, yScale, yOffset)
	local icon = createIcon(parent, option.icon, 16, theme.SubText)
	if not icon then
		return nil, 0
	end
	icon.holder.AnchorPoint = Vector2.new(0, 0.5)
	icon.holder.Position = UDim2.new(0, x, yScale, yOffset)
	return icon, ICON_SHIFT
end

--Icon API công khai
library.icons = IconModule

function library:SetIconPack(pack)
	IconModule.SetIconsType(pack)
end

function library:AddIcons(pack, data)
	IconModule.AddIcons(pack, data)
end

function library:GetIcon(name, pack)
	return IconModule.GetIcon(name, pack)
end

function library:CreateIcon(parent, name, size, color)
	local icon = createIcon(parent, name, size or 16, color or theme.Text)
	return icon and icon.holder or nil
end

--Mũi tên chevron vẽ bằng 2 thanh xoay (dự phòng khi không có icon). Rotation 0 = hướng xuống.
local function drawChevron(parent, size, color)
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

--Mũi tên: ưu tiên icon lucide, không có icon thì quay về dạng vẽ tay. Rotation 0 = hướng xuống.
local function createChevron(parent, size, color)
	local icon = createIcon(parent, {"lucide:chevron-down"}, size + 4, color)
	if icon then
		return {holder = icon.holder, arms = {}, icon = icon}
	end
	return drawChevron(parent, size, color)
end

local function paintChevron(chevron, color)
	paintIcon(chevron.icon, color)
	for _, arm in ipairs(chevron.arms) do
		arm.BackgroundColor3 = color
	end
end

--Bóng đổ giả bằng các lớp bo góc mờ chồng nhau (không cần asset)
local function shadow(parent)
	if library.lite then return end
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

local function maxWindowHeight()
	return math.max(160, screenSize().Y - START_Y - 16)
end

--Vị trí mặc định của window thứ index: xếp ngang cho vừa màn hình, hết chỗ thì xếp chồng lệch (cascade)
local function windowSlot(index)
	local sw = screenSize().X
	local cols = math.max(1, math.floor((sw - START_X * 2 + GAP) / (WIDTH + GAP)))
	local col = index % cols
	local layer = math.floor(index / cols)
	local x = START_X + col * (WIDTH + GAP) + layer * 18
	local y = START_Y + layer * (HEADER_H + 10)
	return math.clamp(x, 0, math.max(0, sw - WIDTH)), y
end

local function popupPosition(anchor, w, h, alignX)
	local origin = library.origin and library.origin.AbsolutePosition or Vector2.new(0, 0)
	local scale = library.uiScale
	local rel = (anchor.AbsolutePosition - origin) / scale
	local screen = screenSize()
	local x = math.clamp(rel.X + (alignX or 0), 6, math.max(6, screen.X - w - 6))
	local y = rel.Y + anchor.AbsoluteSize.Y / scale + 6
	if y + h > screen.Y - 6 then
		y = math.max(6, rel.Y - h - 6)
	end
	return x, math.clamp(y, 6, math.max(6, screen.Y - h - 6))
end

local function createPopup(w, h)
	local wrapper = library:Create("Frame", {
		ZIndex = POPUP_Z,
		Size = UDim2.new(0, w, 0, h),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = library.root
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
	if tipState.frame or not library.root then return end
	local frame = library:Create("Frame", {
		ZIndex = POPUP_Z + 5,
		Size = UDim2.new(0, 100, 0, 26),
		BackgroundColor3 = theme.Header,
		Visible = false,
		Parent = library.root
	})
	corner(frame, 6)
	stroke(frame, theme.Fill, 1, 0.85)
	tipState.frame = frame
	tipState.label = library:Create("TextLabel", {
		Position = UDim2.new(0, 8, 0, 0),
		Size = UDim2.new(1, -16, 1, 0),
		BackgroundTransparency = 1,
		TextSize = 12,
		TextColor3 = theme.Dim,
		TextWrapped = true,
		Parent = frame
	})
end

local function moveTip(input)
	local f = tipState.frame
	if not f or not f.Visible then return end
	local origin = library.origin and library.origin.AbsolutePosition or Vector2.new(0, 0)
	local screen = screenSize()
	local px = (input.Position.X - origin.X) / library.uiScale
	local py = (input.Position.Y - origin.Y) / library.uiScale
	local w, h = f.Size.X.Offset, f.Size.Y.Offset
	local touch = input.UserInputType == touchInput
	--cảm ứng: hiện phía trên ngón tay để ngón không che chữ
	local x = touch and (px - w / 2) or (px + 14)
	local y = touch and (py - h - 30) or (py + 18)
	f.Position = UDim2.fromOffset(
		math.clamp(x, 4, math.max(4, screen.X - w - 4)),
		math.clamp(y, 4, math.max(4, screen.Y - h - 4))
	)
end

local function hideTip()
	tipState.token = tipState.token + 1
	if tipState.frame then
		tipState.frame.Visible = false
	end
end

local function attachTooltip(gui, option)
	local touchStart

	local function show(input, delay)
		tipState.token = tipState.token + 1
		local token = tipState.token
		task.delay(delay, function()
			if token ~= tipState.token or not option.tooltip then return end
			ensureTip()
			if not tipState.frame then return end
			local text = tostring(option.tooltip)
			local maxW = math.max(120, math.min(260, screenSize().X - 48))
			local bounds = textService:GetTextSize(text, 12, Enum.Font.GothamMedium, Vector2.new(maxW, 1000))
			tipState.label.Text = text
			tipState.frame.Size = UDim2.new(0, bounds.X + 22, 0, bounds.Y + 14)
			tipState.frame.Visible = true
			moveTip(input)
			if input.UserInputType == touchInput then
				task.delay(2.5, function()
					if token == tipState.token then
						hideTip()
					end
				end)
			end
		end)
	end

	gui.InputBegan:Connect(function(input)
		if not option.tooltip then return end
		if input.UserInputType == moveInput then
			show(input, 0.45)
		elseif input.UserInputType == touchInput then
			--cảm ứng: nhấn giữ để xem tooltip
			touchStart = input.Position
			show(input, 0.5)
		end
	end)
	gui.InputChanged:Connect(function(input)
		if input.UserInputType == moveInput then
			moveTip(input)
		elseif input.UserInputType == touchInput and touchStart and (input.Position - touchStart).Magnitude > 14 then
			--ngón tay đang kéo / cuộn: huỷ tooltip
			touchStart = nil
			hideTip()
		end
	end)
	gui.InputEnded:Connect(function(input)
		if input.UserInputType == moveInput then
			hideTip()
		elseif input.UserInputType == touchInput then
			touchStart = nil
			if tipState.frame and tipState.frame.Visible then
				local token = tipState.token
				task.delay(1.2, function() --giữ lại một lúc để kịp đọc
					if token == tipState.token then
						hideTip()
					end
				end)
			else
				tipState.token = tipState.token + 1 --chạm nhanh: không hiện tooltip
			end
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
	local padY = subHolder and 8 or 18 --= UIPadding trên + dưới của khung nội dung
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
			Position = UDim2.fromOffset(windowSlot(parentTable.position or 0)),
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

	--icon cạnh tiêu đề (window: CreateWindow(title, icon); folder: AddFolder(title, icon))
	local titleX = subHolder and 12 or 16
	local titleShift = 0
	local titleIcon
	if parentTable.icon then
		local iconSize = subHolder and 14 or 16
		titleIcon = createIcon(header, parentTable.icon, iconSize, subHolder and theme.SubText or theme.Text)
		if titleIcon then
			titleIcon.holder.AnchorPoint = Vector2.new(0, 0.5)
			titleIcon.holder.Position = UDim2.new(0, titleX, 0.5, 0)
			titleShift = iconSize + 8
		end
	end

	titleLabel = library:Create("TextLabel", {
		Position = UDim2.new(0, titleX + titleShift, 0, 0),
		Size = UDim2.new(1, -58 - titleShift, 1, 0),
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
			paintIcon(titleIcon, titleLabel.TextColor3)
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
			ScrollBarThickness = library._pick(4, 3, 3),
			ScrollBarImageColor3 = theme.Accent,
			ScrollBarImageTransparency = 0.5,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ElasticBehavior = Enum.ElasticBehavior.Never,
			CanvasSize = UDim2.new(0, 0, 0, 0),
			Parent = card
		})
		parentTable.scroller = parentTable.content
		padding(parentTable.content, 8, 8, 6, 12)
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

	--chiều cao tối đa của window: từ vị trí hiện tại tới đáy màn hình. Window xếp lệch (cascade) hoặc bị kéo xuống
	--vẫn nằm gọn trong màn hình, phần dư cuộn bên trong, nên luôn cuộn tới được mục cuối.
	local function windowMaxH()
		local y = parentTable.targetY
		if not y and parentTable.main then
			y = parentTable.main.Position.Y.Offset
		end
		return math.max(size + 80, screenSize().Y - (y or START_Y) - 12)
	end

	local function targetHeight()
		if #parentTable.options > 0 and parentTable.open then
			local h = library._contentHeight(parentTable.content) + padY + size
			if not subHolder then
				h = math.min(h, windowMaxH())
			end
			return h
		end
		return size
	end

	local function refreshLayout()
		local contentH = library._contentHeight(parentTable.content) + padY
		if subHolder then
			parentTable.content.Size = UDim2.new(1, 0, 0, contentH)
			parentTable.main.Size = UDim2.new(1, 0, 0, targetHeight())
		else
			parentTable.content.CanvasSize = UDim2.new(0, 0, 0, contentH)
			parentTable.main.Size = UDim2.new(0, WIDTH, 0, targetHeight())
		end
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(refreshLayout)
	parentTable.refreshLayout = refreshLayout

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
				dragWindow = parentTable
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
				if (input.Position - pressPos).Magnitude < (TOUCH and 10 or 5) * library.uiScale then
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

--Màu chữ / icon đặt lên nền c: nền sáng -> chữ tối, nền tối -> chữ sáng
local function onColor(c)
	local luma = 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
	return luma > 0.6 and Color3.fromRGB(10, 10, 10) or Color3.fromRGB(255, 255, 255)
end

--Làm mờ một độ trong suốt theo mức vô hiệu hoá dis (0..1)
local function fade(t, dis)
	return c01(t + (1 - t) * 0.6 * dis)
end

--Danh sách lắng nghe (option:OnChanged / option:OnClick): trả về {Disconnect}
local function addListener(option, fn)
	if typeof(fn) ~= "function" then return {Disconnect = function() end} end
	option.listeners = option.listeners or {}
	local entry = {fn = fn}
	table.insert(option.listeners, entry)
	return {Disconnect = function()
		for i, e in ipairs(option.listeners) do
			if e == entry then
				table.remove(option.listeners, i)
				break
			end
		end
	end}
end

local function fireListeners(option, ...)
	if not option.listeners then return end
	local copy = {}
	for i, e in ipairs(option.listeners) do copy[i] = e end
	for _, e in ipairs(copy) do
		local ok, err = pcall(e.fn, ...)
		if not ok then warn("[Tora UI] listener lỗi: " .. tostring(err)) end
	end
end

--Bộ hàm dùng được ngay sau AddToggle / AddButton, kể cả trước library:Init().
--Trước Init chúng chỉ đặt dữ liệu ban đầu; khi control được dựng (Init) thì createToggle / createButton
--ghi đè các hàm có hiệu ứng (SetState, SetText, SetIcon, ...) bằng bản điều khiển giao diện thật.
local function preInitText(option)
	setmetatable(option, {__newindex = function(t, i, v)
		if i == "Text" then
			rawset(t, "text", tostring(v))
		else
			rawset(t, i, v)
		end
	end})
end

local function toggleApi(option)
	function option:SetState(state)
		state = state and true or false
		library.flags[self.flag] = state
		self.state = state
	end
	function option:GetState() return self.state end
	function option:Toggle() self:SetState(not self.state) end
	function option:SetText(text) self.text = tostring(text) end
	function option:GetText() return self.text end
	function option:SetIcon(icon) self.icon = icon end
	function option:SetTooltip(text) self.tooltip = text end
	function option:SetCallback(fn)
		if typeof(fn) == "function" then self.callback = fn end
	end
	function option:SetDisabled(state) self.disabled = state and true or false end
	function option:IsDisabled() return self.disabled == true end
	function option:SetVisible(state) self.visible = state ~= false end
	function option:Destroy()
		self.destroyed = true
		library.flags[self.flag] = nil
	end
	function option:OnChanged(fn) return addListener(self, fn) end
	preInitText(option)
end

local function buttonApi(option)
	function option:Fire()
		library.flags[self.flag] = true
		self.callback()
		fireListeners(self)
	end
	function option:Click() return self:Fire() end
	function option:SetText(text) self.text = tostring(text) end
	function option:GetText() return self.text end
	function option:SetIcon(icon) self.icon = icon end
	function option:SetTooltip(text) self.tooltip = text end
	function option:SetCallback(fn)
		if typeof(fn) == "function" then self.callback = fn end
	end
	function option:SetStyle(style, color)
		self.style = style
		self.color = color
	end
	function option:SetDisabled(state) self.disabled = state and true or false end
	function option:IsDisabled() return self.disabled == true end
	function option:SetLoading(state) self.loading = state and true or false end
	function option:IsLoading() return self.loading == true end
	function option:SetVisible(state) self.visible = state ~= false end
	function option:Destroy()
		self.destroyed = true
		library.flags[self.flag] = nil
	end
	function option:OnClick(fn) return addListener(self, fn) end
	preInitText(option)
end

--Vệt sáng quét ngang mặt control khi bấm. Chỉ là UIGradient của chính Frame nên tự theo bo góc, không tràn ra ngoài.
--Trả về hàm chạy hiệu ứng (bỏ qua ở chế độ lite cho máy yếu).
local function createSheen(parent, radius)
	local sheen = library:Create("Frame", {
		Name = "Sheen",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0,
		Parent = parent
	})
	corner(sheen, radius)
	local g = library:Create("UIGradient", {
		Rotation = 18,
		Offset = Vector2.new(-1, 0),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.8),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = sheen
	})
	local function play()
		if library.lite then return end
		g.Offset = Vector2.new(-1, 0)
		tween(g, 0.55, {Offset = Vector2.new(1, 0)}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	end
	return play, g --g: để nút đang loading tự điều khiển vệt sáng chạy liên tục
end

--Bộ hiệu ứng dùng chung của Toggle / Button, đặt trong library._fx để không tốn thêm biến local ở cấp file (Lua giới hạn 200 biến).
--  layer(parent, props, radius, gradient)       lớp phủ bo góc (+ UIGradient tuỳ chọn)
--  glow(parent, position, sizeFn, radius, spread) vầng sáng mềm nhiều lớp quanh control, .paint(color, amount, dis)
--  spot(face, host, radius)                     đốm sáng + viền sáng chạy theo con trỏ chuột, .setHover(h) / .paint(...)
--  ring(parent, position, w, h)                 vòng xung nở ra rồi tan, trả về hàm play(color, alpha)
--Ở chế độ lite (máy yếu) các hàm trả về đối tượng rỗng: ghi thuộc tính vào bảng thường, không dựng Instance,
--nên nơi gọi không cần kiểm tra nil.
library._fx = (function()
	local kit = {}
	local NK = NumberSequenceKeypoint.new
	local GLOW_W = {0.62, 0.38} --độ đậm tương đối của từng lớp, lớp trong đậm nhất

	--radius: số px hoặc UDim (UDim.new(0.5, 0) = viên thuốc luôn tròn dù kích thước đổi)
	function kit.layer(parent, props, radius, gradient)
		if library.lite then return {} end
		props.Parent = parent
		local frame = library:Create("Frame", props)
		library:Create("UICorner", {
			CornerRadius = typeof(radius) == "UDim" and radius or UDim.new(0, radius or 0),
			Parent = frame
		})
		local grad
		if gradient then
			gradient.Parent = frame
			grad = library:Create("UIGradient", gradient)
		end
		return frame, grad
	end

	--Vầng sáng: 2 lớp bo góc đồng tâm, lớp ngoài mờ hơn -> gần giống blur mà không cần ảnh.
	--paint(color, amount, dis): amount 0..1 là độ đậm của lớp trong cùng (0.15 ~ vầng nhẹ)
	function kit.glow(parent, position, sizeFn, radius, spread)
		local g = {layers = {}}
		if library.lite then
			g.paint = function() end
			return g
		end
		local n = #GLOW_W
		for i = n, 1, -1 do --dựng lớp ngoài trước để nó nằm dưới
			local grow = spread * i / n
			g.layers[i] = kit.layer(parent, {
				Name = "Glow" .. i,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = position,
				Size = sizeFn(grow),
				BackgroundColor3 = theme.Accent,
				BackgroundTransparency = 1,
			}, radius + grow)
		end
		function g.paint(color, amount, dis)
			for i = 1, n do
				local f = g.layers[i]
				f.BackgroundColor3 = color
				f.BackgroundTransparency = fade(c01(1 - amount * GLOW_W[i]), dis or 0)
			end
		end
		return g
	end

	--Đốm sáng chạy theo con trỏ: một Frame phủ mặt control và một viền mảnh, cả hai là UIGradient ngang
	--có đỉnh sáng ở giữa; Offset bám theo vị trí chuột qua lò xo nên di chuột là vệt sáng trượt theo rất mượt.
	--Chỉ chạy khi chuột đang ở trên host; thiết bị thuần cảm ứng không dựng lớp này.
	--paint(amount, dis, fillK, edgeK, color): amount 0..1 (thường là mức hover); fillK / edgeK là độ đậm tối đa
	function kit.spot(face, host, radius)
		local s = {hover = false}
		if library.lite or noKeyboard() then --máy yếu / thuần cảm ứng: không có con trỏ để bám theo
			s.setHover = function() end
			s.paint = function() end
			return s
		end
		local fill, fillGrad = kit.layer(face, {
			Name = "Spot",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
		}, radius, {
			Transparency = NumberSequence.new({NK(0, 1), NK(0.26, 0.98), NK(0.5, 0.87), NK(0.74, 0.98), NK(1, 1)})
		})
		local edge = kit.layer(face, {
			Name = "SpotEdge",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
		}, radius)
		local edgeStroke = stroke(edge, Color3.new(1, 1, 1), 1, 1)
		local edgeGrad = library:Create("UIGradient", {
			Transparency = NumberSequence.new({NK(0, 1), NK(0.3, 0.94), NK(0.5, 0.4), NK(0.7, 0.94), NK(1, 1)}),
			Parent = edgeStroke
		})

		local m = motor(0.5, function(v)
			local off = Vector2.new(v - 0.5, 0)
			fillGrad.Offset = off
			edgeGrad.Offset = off
		end, 13, 1)

		local function fraction(x)
			local w = host.AbsoluteSize.X
			if w <= 0 then return nil end
			return c01((x - host.AbsolutePosition.X) / w)
		end

		function s.setHover(h)
			h = h and true or false
			if h and not s.hover then
				--vừa chạm vào: đặt thẳng đốm sáng vào chỗ con trỏ, không trượt từ chỗ cũ sang
				local ok, loc = pcall(inputService.GetMouseLocation, inputService)
				local x = ok and fraction(loc.X)
				if x then m:Snap(x) end
			end
			s.hover = h
		end

		host.InputChanged:Connect(function(input)
			if input.UserInputType ~= moveInput or not s.hover then return end
			local x = fraction(input.Position.X)
			if x then m:Goal(x) end
		end)

		function s.paint(amount, dis, fillK, edgeK, color)
			dis = dis or 0
			if color then
				fill.BackgroundColor3 = color
				edgeStroke.Color = color
			end
			fill.BackgroundTransparency = fade(c01(1 - amount * (fillK or 1)), dis)
			edgeStroke.Transparency = fade(c01(1 - amount * (edgeK or 0.6)), dis)
		end
		return s
	end

	--Vòng viền nở ra rồi tan (viên thuốc, luôn tròn). play(color, alpha): alpha 0..1 là độ đậm lúc bắt đầu
	function kit.ring(parent, position, w, h)
		if library.lite then return function() end end
		local ring = kit.layer(parent, {
			Name = "Pulse",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = position,
			Size = UDim2.new(0, w, 0, h),
			BackgroundTransparency = 1,
		}, UDim.new(0.5, 0))
		local line = stroke(ring, theme.Accent, 1.5, 1)
		return function(color, alpha)
			line.Color = color
			line.Transparency = c01(1 - alpha)
			ring.Size = UDim2.new(0, w, 0, h)
			tween(ring, 0.6, {Size = UDim2.new(0, w + 14, 0, h + 14)})
			tween(line, 0.6, {Transparency = 1})
		end
	end

	return kit
end)()

--Bộ chạy hiệu ứng liên tục dùng chung (vệt sáng quay quanh viền nút, vòng xoay loading...).
--Cả UI chỉ có MỘT kết nối Heartbeat; mỗi hiệu ứng tự đăng ký khi cần (hover / loading) và tự gỡ khi hàm trả về false,
--nên lúc nghỉ gần như không tốn gì. Đặt trong library._live để không tốn thêm biến local ở cấp file (Lua giới hạn 200 biến).
library._live = (function()
	local live, items = {}, {}
	bind(runService.Heartbeat, function(dt)
		if next(items) == nil then return end
		dt = math.min(dt or 1 / 60, 1 / 15)
		for fn in next, items do
			local ok, keep = pcall(fn, dt)
			if not ok or keep == false then
				items[fn] = nil
			end
		end
	end)
	function live.start(fn) items[fn] = true end
	function live.stop(fn) items[fn] = nil end
	return live
end)()

--Toggle "công tắc hai ngăn" (segmented switch): đèn báo + ngăn OFF | ON có thanh trượt dạng chất lỏng.
--  Hàng:   đèn LED bên trái (tắt: vòng rỗng xám / bật: chấm đặc màu nhấn + quầng sáng + gợn sóng lan ra), chữ, rồi công tắc bên phải.
--  Công tắc: rãnh tối bo góc vuông mềm, hai ngăn chữ OFF / ON; thanh trượt dãn ra giữa đường đi rồi co lại (hiệu ứng giọt chất lỏng),
--            tắt: thanh mờ xám, bật: thanh màu nhấn đặc + vầng sáng dưới thanh + viền rãnh ăn màu nhấn.
--  Hover:  nền hàng sáng nhẹ + viền mảnh hiện ra. Nhấn: công tắc co nhẹ, thanh trượt phồng về phía sắp trượt tới.
--  Đổi trạng thái: viền hàng lóe một nhịp. Tuỳ chọn: option.onText / option.offText đổi chữ trên hai ngăn.
--Cảm ứng: công tắc và đèn to hơn; cả hàng đều bấm được. Chế độ lite bỏ quầng sáng / gợn sóng.
local function createToggle(option, parent)
	local onP, hoverV, pressV, disV = option.state and 1 or 0, 0, 0, 0
	local disabled = option.disabled == true or option.Disabled == true
	option.disabled = disabled
	option.visible = option.visible ~= false and option.Visible ~= false
	local deco = not library.lite
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

	local SEG_W, SEG_H = library._pick(76, 66, 60), library._pick(30, 24, 22)
	local INSET = 3 --khoảng hở giữa thanh trượt và mép rãnh
	local THUMB_W = math.floor((SEG_W - INSET * 2) / 2)
	local THUMB_H = SEG_H - INSET * 2
	local TRAVEL = SEG_W - INSET * 2 - THUMB_W --quãng đường thanh trượt đi
	local SEG_R, THUMB_R = 8, 5 --góc bo đồng tâm: rãnh 8, thanh trượt 5
	local STRETCH = library._pick(5, 4, 3) --thanh trượt phồng thêm khi nhấn
	local RIGHT = 10 --lề phải của công tắc
	local LED = library._pick(9, 8, 7) --đường kính đèn LED
	local LED_X = 11
	local LEAD = LED_X + LED + 8 --chữ / icon bắt đầu từ đây
	local ROW_R = 9
	local BLOOM, BLOOM_A = {5, 2.5}, {0.07, 0.15} --vầng sáng 2 lớp dưới thanh trượt: độ nở và độ đậm
	local SEG_TEXT = library._pick(11, 10, 10)

	--hình tròn đồng tâm với parent
	local function disc(host, size, props)
		props.AnchorPoint = Vector2.new(0.5, 0.5)
		props.Position = UDim2.new(0.5, 0, 0.5, 0)
		props.Size = UDim2.new(0, size, 0, size)
		props.Parent = host
		local f = library:Create("Frame", props)
		library:Create("UICorner", {CornerRadius = UDim.new(0.5, 0), Parent = f})
		return f
	end

	local main = library:Create("TextButton", {
		Name = "Toggle",
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, ROW_H),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 1,
		Visible = option.visible,
		Parent = parent.content
	})
	corner(main, ROW_R)
	option.Instance = main
	local rowLine = stroke(main, theme.Fill, 1, 1) --viền mảnh chỉ hiện khi hover

	--viền lóe khi đổi trạng thái
	local flashLine
	if deco then
		local ring = library:Create("Frame", {
			Name = "Flash",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			Parent = main
		})
		corner(ring, ROW_R)
		flashLine = stroke(ring, theme.Accent, 1, 1)
	end

	--đèn LED: tắt = vòng rỗng, bật = chấm đặc có quầng sáng
	local ledHost = library:Create("Frame", {
		Name = "LED",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, LED_X + LED / 2, 0.5, 0),
		Size = UDim2.new(0, LED, 0, LED),
		BackgroundTransparency = 1,
		Parent = main
	})
	local ledBloomOuter = deco and disc(ledHost, LED + 13, {BackgroundColor3 = theme.Accent, BackgroundTransparency = 1}) or {}
	local ledBloomInner = deco and disc(ledHost, LED + 6, {BackgroundColor3 = theme.Accent, BackgroundTransparency = 1}) or {}
	local ping = deco and disc(ledHost, LED, {BackgroundTransparency = 1}) or nil
	local pingLine = ping and stroke(ping, theme.Accent, 1.5, 1) or nil
	local core = disc(ledHost, LED, {BackgroundColor3 = theme.Accent, BackgroundTransparency = 1})
	local coreRing = stroke(core, theme.Muted, 1.5, 0.3)

	local icon, shift = rowIcon(option, main, LEAD, 0.5, 0)
	local label = library:Create("TextLabel", {
		Name = "Label",
		Position = UDim2.new(0, LEAD + shift, 0, 0),
		Size = UDim2.new(1, -(LEAD + shift + SEG_W + RIGHT + 6), 1, 0),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = main
	})

	--công tắc: segHost giữ chỗ cố định, seg bên trong co lại khi nhấn (UIScale co quanh tâm)
	local segHost = library:Create("Frame", {
		Name = "Switch",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -RIGHT, 0.5, 0),
		Size = UDim2.new(0, SEG_W, 0, SEG_H),
		BackgroundTransparency = 1,
		Parent = main
	})
	local seg = library:Create("Frame", {
		Name = "Well",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 0.4,
		Parent = segHost
	})
	corner(seg, SEG_R)
	local segLine = stroke(seg, theme.Fill, 1, 0.9)
	local segScale = library:Create("UIScale", {Parent = seg})

	--vầng sáng dưới thanh trượt (lớp ngoài dựng trước nên nằm dưới)
	local bloom = {}
	if deco then
		for i = 1, #BLOOM do
			local f = library:Create("Frame", {
				Name = "Bloom" .. i,
				AnchorPoint = Vector2.new(0, 0.5),
				BackgroundColor3 = theme.Accent,
				BackgroundTransparency = 1,
				Parent = seg
			})
			corner(f, THUMB_R + BLOOM[i])
			bloom[i] = f
		end
	end

	local thumb = library:Create("Frame", {
		Name = "Thumb",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, INSET, 0.5, 0),
		Size = UDim2.new(0, THUMB_W, 0, THUMB_H),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.78,
		Parent = seg
	})
	corner(thumb, THUMB_R)
	--mặt thanh trượt hơi tối dần xuống dưới cho có khối (nhân với màu nền, không tốn tính toán mỗi khung hình)
	library:Create("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(WHITE, Color3.fromRGB(196, 196, 196)),
		Parent = thumb
	})

	local function seat(text, x)
		return library:Create("TextLabel", {
			Position = UDim2.new(0, x, 0, 0),
			Size = UDim2.new(0, THUMB_W, 1, 0),
			BackgroundTransparency = 1,
			Text = text,
			Font = Enum.Font.GothamBold,
			TextSize = SEG_TEXT,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = seg
		})
	end
	local offLabel = seat(tostring(option.offText or "OFF"), INSET)
	local onLabel = seat(tostring(option.onText or "ON"), INSET + TRAVEL)

	--gợn sóng từ đèn LED + viền hàng lóe khi đổi trạng thái
	local function flash(state)
		if ping then
			if state then
				pingLine.Color = theme.Accent
				pingLine.Transparency = 0.2
				ping.Size = UDim2.new(0, LED, 0, LED)
				tween(ping, 0.7, {Size = UDim2.new(0, LED + 20, 0, LED + 20)})
				tween(pingLine, 0.7, {Transparency = 1})
			end
		end
		if flashLine then
			flashLine.Color = state and theme.Accent or theme.Fill
			flashLine.Transparency = state and 0.3 or 0.8
			tween(flashLine, 0.75, {Transparency = 1})
		end
	end

	local function paint()
		local q = c01(onP)
		local h, p, dis = hoverV, pressV, disV
		local accent = theme.Accent
		local active = c01(math.max(q, h))

		--thanh trượt dạng giọt: cạnh đi trước chạy nhanh, cạnh đi sau chạy chậm -> dãn ra giữa đường rồi co lại.
		--Nhấn: phồng về phía sắp trượt tới.
		local a = INSET + TRAVEL * q ^ 1.7 - STRETCH * p * q
		local b = INSET + THUMB_W + TRAVEL * q ^ 0.55 + STRETCH * p * (1 - q)
		thumb.Position = UDim2.new(0, a, 0.5, 0)
		thumb.Size = UDim2.new(0, b - a, 0, THUMB_H)
		thumb.BackgroundColor3 = WHITE:Lerp(accent, q)
		thumb.BackgroundTransparency = fade(c01(mix(0.78 - 0.07 * h - 0.04 * p, 0, q)), dis)
		for i, f in ipairs(bloom) do
			local e = BLOOM[i]
			f.Position = UDim2.new(0, a - e, 0.5, 0)
			f.Size = UDim2.new(0, b - a + e * 2, 0, THUMB_H + e * 2)
			f.BackgroundColor3 = accent
			f.BackgroundTransparency = fade(c01(1 - q * BLOOM_A[i] * (1 + 0.5 * h + 0.5 * p)), dis)
		end

		--chữ trên hai ngăn: ngăn đang được thanh trượt phủ lên thì đổi sang màu tương phản
		local idle = theme.Muted:Lerp(theme.Dim, h)
		offLabel.TextColor3 = idle:Lerp(theme.Text, 1 - q)
		onLabel.TextColor3 = idle:Lerp(theme.OnAccent, q)
		offLabel.TextTransparency = 0.5 * dis
		onLabel.TextTransparency = 0.5 * dis

		--rãnh
		segScale.Scale = 1 - 0.04 * p
		seg.BackgroundTransparency = fade(c01(mix(0.4, 0.3, h)), dis)
		segLine.Color = theme.Fill:Lerp(accent, q)
		segLine.Transparency = fade(c01(mix(mix(0.9, 0.78, h), 0.55, q)), dis)

		--đèn LED
		core.BackgroundColor3 = accent
		core.BackgroundTransparency = fade(c01(1 - q), dis)
		coreRing.Color = theme.Muted:Lerp(accent, q)
		coreRing.Transparency = fade(c01(mix(mix(0.3, 0, h), 1, q)), dis)
		ledBloomOuter.BackgroundColor3 = accent
		ledBloomOuter.BackgroundTransparency = fade(c01(1 - 0.09 * q * (1 + h)), dis)
		ledBloomInner.BackgroundColor3 = accent
		ledBloomInner.BackgroundTransparency = fade(c01(1 - 0.2 * q * (1 + h)), dis)

		--hàng
		main.BackgroundTransparency = c01(mix(mix(1, 0.965, h), 0.93, p))
		rowLine.Color = theme.Fill:Lerp(accent, 0.5 * q)
		rowLine.Transparency = c01(mix(1, mix(0.9, 0.74, q), h))
		label.TextColor3 = theme.Dim:Lerp(theme.Text, active)
		label.TextTransparency = 0.55 * dis
		paintIcon(icon, theme.SubText:Lerp(theme.Dim, h):Lerp(accent:Lerp(WHITE, 0.1), q))
		setIconTransparency(icon, 0.55 * dis)
	end
	local onM = motor(onP, function(v) onP = v; paint() end, 22, 1)
	local hoverM = motor(0, function(v) hoverV = v; paint() end, 22, 1)
	local pressM = motor(0, function(v) pressV = v; paint() end, 28, 0.8)
	local disM = motor(disabled and 1 or 0, function(v) disV = v; paint() end, 20, 1)

	interact(main, function(h, d)
		if disabled then h, d = false, false end
		hoverM:Goal(h and 1 or 0)
		pressM:Goal(d and 1 or 0)
	end)
	main.Activated:Connect(function()
		if disabled then return end
		option:SetState(not option.state)
	end)
	attachTooltip(main, option)

	--SetState(state, silent): silent = true thì chỉ đổi giao diện + flag, không gọi callback / OnChanged
	function option:SetState(state, silent)
		if self.destroyed then return end
		state = state and true or false
		local changed = self.state ~= state
		library.flags[self.flag] = state
		self.state = state
		onM:Goal(state and 1 or 0)
		if changed then
			flash(state)
		end
		if not silent then
			self.callback(state)
			fireListeners(self, state)
		end
	end

	function option:SetText(text)
		if self.destroyed then return end
		self.text = tostring(text)
		label.Text = self.text
	end

	--SetLabels(offText, onText): đổi chữ trên hai ngăn của công tắc (mặc định OFF / ON)
	function option:SetLabels(offText, onText)
		if self.destroyed then return end
		self.offText, self.onText = offText, onText
		offLabel.Text = tostring(offText or "OFF")
		onLabel.Text = tostring(onText or "ON")
	end

	--SetIcon(nil) để bỏ icon
	function option:SetIcon(newIcon)
		if self.destroyed then return end
		if icon then icon.holder:Destroy() end
		self.icon = newIcon
		icon, shift = rowIcon(self, main, LEAD, 0.5, 0)
		label.Position = UDim2.new(0, LEAD + shift, 0, 0)
		label.Size = UDim2.new(1, -(LEAD + shift + SEG_W + RIGHT + 6), 1, 0)
		paint()
	end

	function option:SetDisabled(state)
		if self.destroyed then return end
		disabled = state and true or false
		self.disabled = disabled
		disM:Goal(disabled and 1 or 0)
		if disabled then
			hoverM:Goal(0)
			pressM:Goal(0)
		end
	end

	function option:SetVisible(state)
		if self.destroyed then return end
		self.visible = state ~= false
		main.Visible = self.visible
		if not self.visible then hideTip() end
	end

	function option:Destroy()
		if self.destroyed then return end
		self.destroyed = true
		library.flags[self.flag] = nil
		hideTip()
		onM:Destroy()
		hoverM:Destroy()
		pressM:Destroy()
		disM:Destroy()
		main:Destroy()
	end

	if option.state then
		task.delay(1, function()
			if not option.destroyed then option.callback(true) end
		end)
	end

	setmetatable(option, {__newindex = function(t, i, v)
		if i == "Text" then
			option:SetText(v)
		else
			rawset(t, i, v)
		end
	end})
end

--Button: AddButton({text, icon, callback, tooltip, style, color, disabled, visible, loading})
--  style = "default" (mặc định) | "primary" (đặc, màu nhấn) | "danger" (đỏ) | "success" (xanh lá)
--  color = Color3 tự chọn: nút viền / nền nhạt theo màu đó (kết hợp style = "primary" thì nút đặc màu đó)
--Giao diện "hàng hành động": icon + chữ căn TRÁI, bên phải là nút tròn nhỏ chứa mũi tên (kiểu bảng lệnh).
--  Mặt nút phẳng, ánh sáng nhạt dần từ trái sang phải. Hover: một vệt sáng chạy vòng quanh viền, nút tròn đổi sang màu nhấn
--  và mũi tên nhích về phía trước. Nhấn: cả nút co lại rồi nảy ra; bấm xong có gợn sóng lan ra từ nút tròn.
--  Đang loading: mũi tên thành vòng xoay, vệt sáng chạy liên tục quanh viền. Chế độ lite bỏ vệt sáng viền và gợn sóng.
local function createButton(option, parent)
	local hoverV, pressV, disV, loadV = 0, 0, 0, 0
	local disabled = option.disabled == true or option.Disabled == true
	local loading = false
	option.disabled = disabled
	option.visible = option.visible ~= false and option.Visible ~= false
	local deco = not library.lite
	local live = library._live
	local R = 10 --bo góc
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
	local NK = NumberSequenceKeypoint.new
	local CHIP = library._pick(28, 24, 22) --nút tròn bên phải
	local CHIP_M = math.max(4, math.floor((BUTTON_H - 2 - CHIP) / 2)) --lề phải = lề trên/dưới của nút tròn
	local LEFT = 14 --lề trái của icon / chữ
	local ICON_PX, ICON_GAP = 16, 8
	local ARROW_PX = library._pick(14, 12, 12)
	--vệt sáng hẹp, đỉnh ở giữa dải gradient; xoay gradient thì vệt chạy vòng quanh viền
	local BEAM = NumberSequence.new({NK(0, 1), NK(0.36, 1), NK(0.46, 0.4), NK(0.5, 0), NK(0.54, 0.4), NK(0.64, 1), NK(1, 1)})
	local FADE_RIGHT = NumberSequence.new(0, 0.5) --mặt nút sáng bên trái, nhạt dần sang phải

	local styleName, tint, solid, tintOn
	local function resolveStyle()
		styleName = string.lower(tostring(option.style or option.Style or option.variant or option.Variant or "default"))
		tint = typeof(option.color) == "Color3" and option.color or nil
		if not tint then
			if styleName == "danger" or styleName == "error" or styleName == "red" then
				tint = library.themes.Crimson
			elseif styleName == "success" or styleName == "green" then
				tint = library.themes.Emerald
			end
		end
		solid = styleName == "primary" or styleName == "solid"
		tintOn = tint and onColor(tint) or nil
	end
	resolveStyle()

	local main = library:Create("TextButton", {
		Name = "Button",
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, BUTTON_H),
		BackgroundTransparency = 1,
		Visible = option.visible,
		Parent = parent.content
	})
	option.Instance = main

	--mặt nút: neo giữa + UIScale nên co / nảy quanh tâm
	local face = library:Create("Frame", {
		Name = "Face",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(1, -2, 1, -2),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = theme.FillAlpha,
		Parent = main
	})
	corner(face, R)
	local scale = library:Create("UIScale", {Parent = face})
	local line = stroke(face, theme.Fill, 1, theme.LineAlpha)
	local grad = library:Create("UIGradient", {Parent = face})

	--lớp phủ khi nhấn (nút đặc: màu chữ của nó nên tối đi trên nền sáng, sáng lên trên nền tối)
	local overlay = library:Create("Frame", {
		Name = "Press",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1,
		Parent = face
	})
	corner(overlay, R)

	--vệt sáng chạy vòng quanh viền (chỉ hiện khi hover / loading)
	local beamLine, beamGrad
	if deco then
		local beam = library:Create("Frame", {
			Name = "Beam",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			Parent = face
		})
		corner(beam, R)
		beamLine = stroke(beam, WHITE, 1.5, 1)
		beamGrad = library:Create("UIGradient", {Transparency = BEAM, Parent = beamLine})
	end

	--màu theo kiểu nút; tự cập nhật khi đổi accent
	local function applyColors()
		if solid then
			local c = tint or theme.Accent
			face.BackgroundColor3 = WHITE
			grad.Rotation = 45
			grad.Color = tint and ColorSequence.new(tint, tint:Lerp(BLACK, 0.22)) or accentSeq()
			grad.Transparency = NumberSequence.new(0)
			line.Color = c:Lerp(WHITE, 0.25)
			overlay.BackgroundColor3 = tintOn or theme.OnAccent
			if beamLine then beamLine.Color = c:Lerp(WHITE, 0.55) end
		else
			face.BackgroundColor3 = tint or theme.Fill
			grad.Rotation = 0
			grad.Color = ColorSequence.new(WHITE)
			grad.Transparency = FADE_RIGHT
			line.Color = tint or theme.Fill
			overlay.BackgroundColor3 = tint or WHITE
			if beamLine then beamLine.Color = tint and tint:Lerp(WHITE, 0.4) or WHITE end
		end
	end
	applyColors()
	onTheme(applyColors)

	local icon = createIcon(face, option.icon, ICON_PX, theme.Text)
	local function placeIcon()
		if icon then
			icon.holder.AnchorPoint = Vector2.new(0, 0.5)
			icon.holder.Position = UDim2.new(0, LEFT, 0.5, 0)
		end
	end
	placeIcon()

	local label = library:Create("TextLabel", {
		Name = "Label",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 13,
		Font = Enum.Font.GothamSemibold,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = face
	})

	--nút tròn bên phải: mũi tên (hoặc vòng xoay khi loading)
	local chip = library:Create("Frame", {
		Name = "Chip",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -CHIP_M, 0.5, 0),
		Size = UDim2.new(0, CHIP, 0, CHIP),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.92,
		Parent = face
	})
	library:Create("UICorner", {CornerRadius = UDim.new(0.5, 0), Parent = chip})

	--mũi tên: ưu tiên icon lucide, không có icon thì vẽ tay bằng chevron xoay sang phải
	local arrow
	do
		local ico = createIcon(chip, {"lucide:arrow-right", "lucide:chevron-right"}, ARROW_PX, theme.SubText)
		if ico then
			arrow = {holder = ico.holder, paint = function(color, tr)
				paintIcon(ico, color)
				setIconTransparency(ico, tr)
			end}
		else
			local ch = drawChevron(chip, 9, theme.SubText)
			ch.holder.Rotation = -90
			arrow = {holder = ch.holder, paint = function(color, tr)
				for _, arm in ipairs(ch.arms) do
					arm.BackgroundColor3 = color
					arm.BackgroundTransparency = tr
				end
			end}
		end
	end
	--vòng xoay khi loading: vòng viền mờ dần theo một hướng, xoay gradient của viền là vòng quay (không cần icon). Tạo lúc cần.
	local spin, spinStroke, spinGrad
	local SPIN_PX = ARROW_PX + 2
	local function ensureSpin()
		if spin then return end
		spin = library:Create("Frame", {
			Name = "Spinner",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.new(0, SPIN_PX, 0, SPIN_PX),
			BackgroundTransparency = 1,
			Visible = false,
			Parent = chip
		})
		library:Create("UICorner", {CornerRadius = UDim.new(0.5, 0), Parent = spin})
		spinStroke = stroke(spin, theme.Text, 2, 0)
		spinGrad = library:Create("UIGradient", {Transparency = NumberSequence.new(0, 1), Parent = spinStroke})
	end

	--gợn sóng lan ra từ nút tròn khi bấm xong
	local burstLine, burst
	if deco then
		burst = library:Create("Frame", {
			Name = "Burst",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -(CHIP_M + CHIP / 2), 0.5, 0),
			Size = UDim2.new(0, CHIP, 0, CHIP),
			BackgroundTransparency = 1,
			Parent = face
		})
		library:Create("UICorner", {CornerRadius = UDim.new(0.5, 0), Parent = burst})
		burstLine = stroke(burst, WHITE, 1.5, 1)
	end
	local function playBurst()
		if not burst then return end
		burstLine.Color = solid and (tintOn or theme.OnAccent) or (tint or theme.Accent)
		burstLine.Transparency = 0.15
		burst.Size = UDim2.new(0, CHIP, 0, CHIP)
		tween(burst, 0.6, {Size = UDim2.new(0, CHIP + 16, 0, CHIP + 16)})
		tween(burstLine, 0.6, {Transparency = 1})
	end

	local function layout()
		local x = LEFT + (icon and (ICON_PX + ICON_GAP) or 0)
		label.Position = UDim2.new(0, x, 0, 0)
		label.Size = UDim2.new(1, -(x + CHIP + CHIP_M + 8), 1, 0)
		local useSpin = loading and spin ~= nil
		arrow.holder.Visible = not useSpin
		if spin then spin.Visible = useSpin end
	end
	layout()

	local function paint()
		local dis, h, p, ld = disV, hoverV, pressV, loadV
		local onKey = tintOn or theme.OnAccent
		local accent = theme.Accent
		local busy = c01(math.max(h, ld)) --hover hoặc loading: nút tròn "sáng lên", vệt sáng chạy
		scale.Scale = 1 - 0.03 * p

		local labelColor, chipColor, chipTr, arrowColor
		if solid then
			face.BackgroundTransparency = fade(0, dis)
			line.Transparency = fade(c01(mix(0.55, 0.3, h)), dis)
			overlay.BackgroundTransparency = fade(c01(1 - (0.07 * h + 0.12 * p)), dis)
			labelColor = onKey
			chipColor, chipTr = onKey, mix(0.86, 0.66, busy)
			arrowColor = onKey
		elseif tint then
			face.BackgroundTransparency = fade(c01(mix(0.9, 0.82, h)), dis)
			line.Transparency = fade(c01(mix(0.62, 0.36, h)), dis)
			overlay.BackgroundTransparency = c01(1 - 0.16 * p)
			labelColor = tint:Lerp(WHITE, 0.3 + 0.25 * h)
			chipColor, chipTr = WHITE:Lerp(tint, busy), mix(0.9, 0, busy)
			arrowColor = theme.SubText:Lerp(tintOn, busy)
		else
			face.BackgroundTransparency = fade(c01(mix(theme.FillAlpha, theme.FillHover, h)), dis)
			line.Transparency = fade(c01(mix(theme.LineAlpha, theme.LineHover, h)), dis)
			overlay.BackgroundTransparency = c01(1 - 0.1 * p)
			labelColor = theme.Text
			chipColor, chipTr = WHITE:Lerp(accent, busy), mix(0.92, 0, busy)
			arrowColor = theme.SubText:Lerp(theme.OnAccent, busy)
		end
		chip.BackgroundColor3 = chipColor
		chip.BackgroundTransparency = fade(c01(chipTr), dis)
		if beamLine then
			beamLine.Transparency = fade(c01(1 - 0.92 * busy), dis)
		end

		--chữ / icon; vô hiệu hoá mờ cả nút, đang loading thì chữ mờ nhẹ
		label.TextColor3 = labelColor
		label.TextTransparency = c01(math.max(0.55 * dis, 0.35 * ld))
		paintIcon(icon, labelColor)
		setIconTransparency(icon, 0.55 * dis)
		--mũi tên nhích về phía trước khi hover / nhấn
		arrow.holder.Position = UDim2.new(0.5, 2.5 * h + 1.5 * p, 0.5, 0)
		arrow.paint(arrowColor, 0.55 * dis)
		if spinStroke then
			spinStroke.Color = arrowColor
			spinStroke.Transparency = 0.55 * dis
		end
	end

	--hiệu ứng liên tục (chỉ chạy khi hover / loading): xoay vệt sáng quanh viền + xoay vòng loading
	local beamRot, spinRot = 0, 0
	local function tick(dt)
		if beamGrad then
			beamRot = (beamRot + dt * (loading and 300 or 170)) % 360
			beamGrad.Rotation = beamRot
		end
		if spinGrad and loading then
			spinRot = (spinRot + dt * 420) % 360
			spinGrad.Rotation = spinRot
		end
		return hoverV > 0.01 or loadV > 0.01 or loading
	end

	local hoverM = motor(0, function(v) hoverV = v; paint() end, 22, 1)
	local pressM = motor(0, function(v) pressV = v; paint() end, 28, 0.78)
	local disM = motor(disabled and 1 or 0, function(v) disV = v; paint() end, 20, 1)
	local loadM = motor(0, function(v) loadV = v; paint() end, 18, 1)

	interact(main, function(h, d)
		if disabled or loading then h, d = false, false end
		hoverM:Goal(h and 1 or 0)
		pressM:Goal(d and 1 or 0)
		if h then live.start(tick) end
	end)

	local function activate()
		playBurst()
		library.flags[option.flag] = true
		option.callback()
		fireListeners(option)
	end
	main.Activated:Connect(function()
		if disabled or loading then return end
		activate()
	end)
	attachTooltip(main, option)

	--Fire() / Click(): bấm nút bằng code (chạy cả khi đang vô hiệu hoá / loading)
	function option:Fire()
		if self.destroyed then return end
		activate()
	end
	function option:Click() return self:Fire() end

	function option:SetText(text)
		if self.destroyed then return end
		self.text = tostring(text)
		label.Text = self.text
	end

	--SetIcon(nil) để bỏ icon
	function option:SetIcon(newIcon)
		if self.destroyed then return end
		if icon then icon.holder:Destroy() end
		self.icon = newIcon
		icon = createIcon(face, newIcon, ICON_PX, theme.Text)
		placeIcon()
		layout()
		paint()
	end

	--SetStyle("primary" | "danger" | "success" | "default", color)
	function option:SetStyle(style, color)
		if self.destroyed then return end
		self.style = style
		self.color = color
		resolveStyle()
		applyColors()
		paint()
	end

	function option:SetDisabled(state)
		if self.destroyed then return end
		disabled = state and true or false
		self.disabled = disabled
		disM:Goal(disabled and 1 or 0)
		if disabled then
			hoverM:Goal(0)
			pressM:Goal(0)
		end
	end

	--SetLoading(true): mũi tên thành vòng xoay + vệt sáng chạy liên tục quanh viền, chặn bấm.
	--Dùng khi callback chạy lâu / bất đồng bộ.
	function option:SetLoading(state)
		if self.destroyed then return end
		state = state and true or false
		if state == loading then return end
		loading = state
		self.loading = state
		if state then
			ensureSpin()
			hoverM:Goal(0)
			pressM:Goal(0)
			live.start(tick)
		elseif spinGrad then
			spinGrad.Rotation = 0
		end
		loadM:Goal(state and 1 or 0)
		layout()
		paint()
	end

	function option:SetVisible(state)
		if self.destroyed then return end
		self.visible = state ~= false
		main.Visible = self.visible
		if not self.visible then hideTip() end
	end

	function option:Destroy()
		if self.destroyed then return end
		self.destroyed = true
		library.flags[self.flag] = nil
		live.stop(tick)
		hideTip()
		hoverM:Destroy()
		pressM:Destroy()
		disM:Destroy()
		loadM:Destroy()
		main:Destroy()
	end

	setmetatable(option, {__newindex = function(t, i, v)
		if i == "Text" then
			option:SetText(v)
		else
			rawset(t, i, v)
		end
	end})

	--loading = true từ lúc khai báo (hoặc đặt bằng option:SetLoading(true) trước Init)
	if option.loading == true then
		option.loading = false
		option:SetLoading(true)
	end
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
	local text = noKeyboard() and "TAP" or formatKey(option.key)

	local main = library:Create("TextButton", {
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, ROW_H),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 1,
		Parent = parent.content
	})
	corner(main, 8)

	local icon, shift = rowIcon(option, main, 10, 0.5, 0)
	local label = library:Create("TextLabel", {
		Position = UDim2.new(0, 10 + shift, 0, 0),
		Size = UDim2.new(1, -84 - shift, 1, 0),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = main
	})

	local function sizeLabel(chipW)
		label.Size = UDim2.new(1, -(chipW + 24 + shift), 1, 0)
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
		paintIcon(icon, theme.SubText:Lerp(theme.Text, c01(math.max(hoverV, bindV))))
	end
	local hoverM = motor(0, function(v) hoverV = v; paint() end, 22, 1)
	local bindM = motor(0, function(v) bindV = v; paint() end, 22, 1)

	local function startHold()
		if loop then return end
		loop = runService.Heartbeat:Connect(function()
			if binding then
				option.callback(true)
				loop:Disconnect()
				loop = nil
			else
				option.callback()
			end
		end)
	end

	local function stopHold()
		if loop then
			loop:Disconnect()
			loop = nil
			option.callback(true)
		end
	end

	main.InputBegan:Connect(function(input)
		if input.UserInputType == moveInput then
			hoverM:Goal(1)
		elseif isPress(input) and noKeyboard() and option.hold and not binding then
			startHold() --điện thoại: giữ ngón tay = giữ phím
		end
	end)

	main.InputEnded:Connect(function(input)
		if isPress(input) and noKeyboard() then
			--điện thoại / máy tính bảng không có phím để gán: chạm là chạy luôn
			if option.hold then
				stopHold()
			else
				option.callback()
			end
		elseif isPress(input) then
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

	bind(inputService.InputBegan, function(input)
		if inputService:GetFocusedTextBox() then return end
		if (input.KeyCode.Name == option.key or input.UserInputType.Name == option.key) and not binding then
			if option.hold then
				startHold()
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

	bind(inputService.InputEnded, function(input)
		if input.KeyCode.Name == option.key or input.UserInputType.Name == option.key or input.UserInputType.Name == "MouseMovement" or (isPress(input) and noKeyboard()) then
			stopHold()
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

--[[ ============================================================================
	SLIDER & LIST v5  (AddSlider / AddList: giao diện Liquid / Split Pill hoàn toàn mới, logic + API giữ nguyên)
	Cả hai dùng chung một cách làm: dữ liệu + API nằm ở option (dùng được cả TRƯỚC lẫn SAU library:Init()),
	giao diện chỉ đăng ký option._ui để nhận cập nhật. Callback / listener lỗi chỉ in cảnh báo, không làm hỏng UI.
============================================================================ ]]

--Gọi hàm của người dùng an toàn
local function safeCall(what, fn, ...)
	if typeof(fn) ~= "function" then return end
	local ok, err = pcall(fn, ...)
	if not ok then
		warn("[Tora UI] " .. what .. " lỗi: " .. tostring(err))
	end
end

--Sự kiện riêng của option (OnRelease...): trả về {Disconnect}
local function addEvent(option, name, fn)
	if typeof(fn) ~= "function" then return {Disconnect = function() end} end
	option.events = option.events or {}
	local list = option.events[name]
	if not list then
		list = {}
		option.events[name] = list
	end
	local entry = {fn = fn}
	table.insert(list, entry)
	return {Disconnect = function()
		for i, e in ipairs(list) do
			if e == entry then
				table.remove(list, i)
				break
			end
		end
	end}
end

local function fireEvent(option, name, ...)
	local list = option.events and option.events[name]
	if not list then return end
	local copy = {}
	for i, e in ipairs(list) do copy[i] = e end
	for _, e in ipairs(copy) do
		safeCall("sự kiện " .. name, e.fn, ...)
	end
end

--Biểu tượng nhỏ: ưu tiên icon, không có icon thì tự vẽ bằng thanh (kind = "minus" | "plus" | "x")
local function glyph(parent, names, kind, size, color)
	local icon = createIcon(parent, names, size, color)
	if icon then
		return {
			holder = icon.holder,
			paint = function(c) paintIcon(icon, c) end,
			fade = function(t) setIconTransparency(icon, t) end,
			destroy = function() icon.holder:Destroy() end,
		}
	end
	local holder = library:Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, size, 0, size),
		BackgroundTransparency = 1,
		Parent = parent
	})
	local bars = {}
	local len = math.max(6, math.floor(size * 0.8))
	local function bar(w, h, rot, ox, oy)
		local f = library:Create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.floor((ox or 0) + 0.5), 0.5, math.floor((oy or 0) + 0.5)),
			Size = UDim2.new(0, math.floor(w + 0.5), 0, math.floor(h + 0.5)),
			Rotation = rot or 0,
			BackgroundColor3 = color,
			Parent = holder
		})
		corner(f, 1)
		bars[#bars + 1] = f
	end
	if kind == "minus" then
		bar(len, 2)
	elseif kind == "plus" then
		bar(len, 2)
		bar(2, len)
	elseif kind == "check" then
		--dấu ✓ vẽ bằng 2 thanh chung một đỉnh (dự phòng khi không có icon)
		bar(size * 0.42, 2, 45, size * -0.2864, size * 0.1436)
		bar(size * 0.82, 2, -45, size * 0.1378, size * 0.0022)
	else
		bar(len, 2, 45)
		bar(len, 2, -45)
	end
	return {
		holder = holder,
		paint = function(c)
			for _, b in ipairs(bars) do b.BackgroundColor3 = c end
		end,
		fade = function(t)
			for _, b in ipairs(bars) do b.BackgroundTransparency = t end
		end,
		destroy = function() holder:Destroy() end,
	}
end

--Số: nhóm hàng nghìn, tách số từ chuỗi người dùng gõ
local function groupThousands(s)
	local sign, int, rest = string.match(s, "^([-+]?)(%d+)(.*)$")
	if not int then return s end
	local rev = string.reverse(int)
	rev = (string.gsub(rev, "(%d%d%d)", "%1,"))
	rev = (string.gsub(rev, ",$", ""))
	return sign .. string.reverse(rev) .. rest
end

--"20", "20-80", "20 – 80", "1,5", "50%"... -> {số, số}
local function parseNumbers(text, thousands)
	text = tostring(text)
	if thousands then
		text = (string.gsub(text, ",", ""))
	else
		text = (string.gsub(text, ",", "."))
	end
	text = (string.gsub(text, "\226\128[\147\148]", "-")) --gạch ngang dài (en / em dash)
	local a, b = string.match(text, "^%s*([-+]?%d*%.?%d+)%s*[~:%-]%s*([-+]?%d*%.?%d+)%s*$")
	if a and b and tonumber(a) and tonumber(b) then
		return {tonumber(a), tonumber(b)}
	end
	local out = {}
	for token in string.gmatch(text, "[-+]?%d*%.?%d+") do
		local n = tonumber(token)
		if n then out[#out + 1] = n end
	end
	return out
end

--============================== SLIDER: DỮ LIỆU + API ==============================
--AddSlider({
--  text, icon, min, max, value, step (= float, increment), default, flag, callback(value | low, high), tooltip,
--  dual = true (hai núm: value = đầu dưới, value2 = đầu trên, minGap = khoảng cách tối thiểu),
--  decimals, prefix, suffix, thousands, format = function(v) -> chuỗi | "%.1f s",
--  marks = {0, 25, 50} | {[0] = "Tắt", [100] = "Max"} | {{value = 50, label = "Giữa"}}, snapToMarks, showRange,
--  editable (ô nhập số, mặc định true), resettable (nút đặt lại, mặc định true), buttons (nút - / + ), bubble (bóng giá trị khi kéo),
--  live = false (chỉ gọi callback khi thả tay), fillFrom (số - thanh màu bắt đầu từ đó), disabled, visible
--})
local function sliderSnap(option, v)
	v = tonumber(v)
	if v == nil or v ~= v then v = option.min end
	local min, max, step = option.min, option.max, option.step
	if v <= min then return min end
	if v >= max then return max end
	local marks = option.markValues
	if option.snapToMarks and marks and #marks > 0 then
		local best, bestD = marks[1], math.huge
		for _, m in ipairs(marks) do
			local d = math.abs(m - v)
			if d < bestD then best, bestD = m, d end
		end
		return best
	end
	local r = min + math.floor((v - min) / step + 0.5) * step
	if r >= max then return max end
	if r <= min then return min end
	r = tonumber(string.format("%." .. (option._dec or 0) .. "f", r)) or r
	if r == 0 then return 0 end
	return r
end

local function sliderText(option, v)
	local f = option.format
	if typeof(f) == "function" then
		local ok, s = pcall(f, v)
		if ok and s ~= nil then return tostring(s) end
	elseif typeof(f) == "string" and f ~= "" then
		local ok, s = pcall(string.format, f, v)
		if ok then return s end
	end
	local s
	if tonumber(option.decimals) then
		s = string.format("%." .. math.clamp(math.floor(option.decimals), 0, 8) .. "f", v)
	else
		s = tostring(v)
	end
	if option.thousands then s = groupThousands(s) end
	return (option.prefix ~= nil and tostring(option.prefix) or "") .. s .. (option.suffix ~= nil and tostring(option.suffix) or "")
end

local function sliderBuildMarks(option)
	local list = {}
	local src = option.marks
	if type(src) == "table" then
		for k, v in pairs(src) do
			if type(v) == "table" then
				local val = tonumber(v.value or v.Value or v[1])
				local label = v.label or v.Label or v.text or v.Text or v[2]
				if val then list[#list + 1] = {value = val, label = label ~= nil and tostring(label) or nil} end
			elseif type(k) == "number" and type(v) == "string" then
				list[#list + 1] = {value = k, label = v}
			elseif type(v) == "number" then
				list[#list + 1] = {value = v}
			end
		end
	end
	local kept = {}
	for _, m in ipairs(list) do
		if m.value >= option.min and m.value <= option.max then kept[#kept + 1] = m end
	end
	list = kept
	if option.showRange then
		local function ensure(val)
			for _, m in ipairs(list) do
				if m.value == val then
					m.label = m.label or sliderText(option, val)
					return
				end
			end
			list[#list + 1] = {value = val, label = sliderText(option, val), hidden = true}
		end
		ensure(option.min)
		ensure(option.max)
	end
	table.sort(list, function(a, b) return a.value < b.value end)
	while #list > 40 do table.remove(list) end
	option._marks = list
	option.markValues = {}
	for _, m in ipairs(list) do
		if not m.hidden then option.markValues[#option.markValues + 1] = m.value end
	end
end

local function sliderMeta(option)
	option._dec = math.max(decimalsOf(option.step), decimalsOf(option.min))
	sliderBuildMarks(option)
end

local function sliderWriteFlag(option)
	if option.dual then
		library.flags[option.flag] = {option.value, option.value2} --mảng thuần để JSONEncode lưu config được
	else
		library.flags[option.flag] = option.value
	end
end

local function sliderInit(option)
	local min = tonumber(option.min) or 0
	local max = tonumber(option.max)
	if max == nil then max = min + 100 end
	if min > max then min, max = max, min end
	if min == max then max = min + 1 end
	option.min, option.max = min, max

	local step = tonumber(option.step) or tonumber(option.float) or tonumber(option.increment)
	if not step or step <= 0 then
		step = (max - min) <= 1 and 0.01 or 1 --khoảng 0..1 mà bước 1 thì vô nghĩa
	end
	option.step, option.float = step, step
	option.dual = option.dual == true or option.range == true
	sliderMeta(option)

	local d1, d2
	if type(option.default) == "table" then
		d1, d2 = tonumber(option.default[1]), tonumber(option.default[2])
	else
		d1 = tonumber(option.default)
	end
	local v1, v2 = tonumber(option.value), tonumber(option.value2)
	if type(option.value) == "table" then
		v1, v2 = tonumber(option.value[1]), tonumber(option.value[2])
	end
	option.value = sliderSnap(option, v1 or d1 or min)
	if option.dual then
		option.value2 = sliderSnap(option, v2 or d2 or max)
		if option.value > option.value2 then
			option.value, option.value2 = option.value2, option.value
		end
		option.default2 = sliderSnap(option, d2 or option.value2)
	else
		option.value2 = nil
	end
	option.default = sliderSnap(option, d1 or option.value)
	sliderWriteFlag(option)
end

local function sliderEmit(option)
	if option.live == false and option._dragging then
		option._pending = true --chỉ gọi một lần khi thả tay
		return
	end
	if option.dual then
		safeCall("callback", option.callback, option.value, option.value2)
		fireListeners(option, option.value, option.value2)
	else
		safeCall("callback", option.callback, option.value)
		fireListeners(option, option.value)
	end
end

--which: 1 / 2 = đang kéo đầu dưới / đầu trên (không cho hai đầu vượt nhau)
local function sliderCommit(option, lo, hi, silent, force, which)
	local nlo, nhi = option.value, option.value2
	if lo ~= nil then nlo = sliderSnap(option, lo) end
	if option.dual then
		if hi ~= nil then nhi = sliderSnap(option, hi) end
		local gap = tonumber(option.minGap) or 0
		if which == 1 then
			nlo = math.max(option.min, math.min(nlo, nhi - gap))
		elseif which == 2 then
			nhi = math.min(option.max, math.max(nhi, nlo + gap))
		else
			if nlo > nhi then nlo, nhi = nhi, nlo end
			if nhi - nlo < gap then
				nhi = math.min(option.max, nlo + gap)
				nlo = math.max(option.min, math.min(nlo, nhi - gap))
			end
		end
	end
	local changed = nlo ~= option.value or (option.dual and nhi ~= option.value2) or false
	option.value = nlo
	if option.dual then option.value2 = nhi end
	sliderWriteFlag(option)
	local ui = option._ui
	if ui then ui.update() end
	if not silent and (changed or force) then
		sliderEmit(option)
	end
	return changed
end

local function sliderApi(option)
	--SetValue(v, silent) | dual: SetValue(low, high, silent) | SetValue({low, high}, silent)
	function option:SetValue(a, b, c)
		if self.destroyed then return end
		local lo, hi, silent
		if self.dual then
			if type(a) == "table" then
				lo = tonumber(a[1] or a.Low or a.low or a.Min or a.min)
				hi = tonumber(a[2] or a.High or a.high or a.Max or a.max)
				silent = b
			elseif type(b) == "number" then
				lo, hi, silent = tonumber(a), b, c
			else
				lo, silent = tonumber(a), b
			end
		else
			lo, silent = tonumber(a), b
		end
		if lo == nil and hi == nil then return end
		sliderCommit(self, lo, hi, silent, true)
	end
	option.SetValues = option.SetValue
	function option:GetValue()
		if self.dual then return self.value, self.value2 end
		return self.value
	end
	function option:GetValues() return self.value, self.value2 end
	function option:Reset(silent)
		if self.destroyed then return end
		sliderCommit(self, self.default, self.dual and self.default2 or nil, silent, true)
	end
	function option:SetDefault(a, b)
		self.default = sliderSnap(self, a)
		if self.dual then self.default2 = sliderSnap(self, b or self.default2) end
		if self._ui then self._ui.update() end
	end
	function option:SetRange(min, max, silent)
		if self.destroyed then return end
		min, max = tonumber(min) or self.min, tonumber(max) or self.max
		if min > max then min, max = max, min end
		if min == max then max = min + 1 end
		self.min, self.max = min, max
		sliderMeta(self)
		self.default = sliderSnap(self, self.default)
		if self.dual then self.default2 = sliderSnap(self, self.default2) end
		if self._ui then self._ui.layout() end
		sliderCommit(self, self.value, self.dual and self.value2 or nil, silent, false)
	end
	function option:SetMin(v, silent) self:SetRange(v, self.max, silent) end
	function option:SetMax(v, silent) self:SetRange(self.min, v, silent) end
	function option:SetStep(step, silent)
		if self.destroyed then return end
		step = tonumber(step)
		if not step or step <= 0 then return end
		self.step, self.float = step, step
		sliderMeta(self)
		sliderCommit(self, self.value, self.dual and self.value2 or nil, silent, false)
		if self._ui then self._ui.layout() end
	end
	function option:SetMarks(marks, snap)
		self.marks = marks
		if snap ~= nil then self.snapToMarks = snap and true or false end
		sliderBuildMarks(self)
		if self._ui then self._ui.layout() end
	end
	function option:SetShowRange(state)
		self.showRange = state and true or false
		sliderBuildMarks(self)
		if self._ui then self._ui.layout() end
	end
	function option:SetButtons(state)
		self.buttons = state and true or false
		if self._ui then self._ui.layout() end
	end
	local function refresh(self)
		if self._ui then self._ui.update() end
	end
	function option:SetSuffix(s) self.suffix = s; sliderBuildMarks(self); refresh(self); if self._ui then self._ui.layout() end end
	function option:SetPrefix(s) self.prefix = s; sliderBuildMarks(self); refresh(self); if self._ui then self._ui.layout() end end
	function option:SetDecimals(n) self.decimals = n; sliderBuildMarks(self); refresh(self); if self._ui then self._ui.layout() end end
	function option:SetFormat(f) self.format = f; sliderBuildMarks(self); refresh(self); if self._ui then self._ui.layout() end end
	--gọi lại callback + listener với giá trị hiện tại
	function option:Fire()
		if self.destroyed then return end
		sliderEmit(self)
	end
	function option:GetMin() return self.min end
	function option:GetMax() return self.max end
	function option:GetStep() return self.step end
	function option:GetRange() return self.min, self.max end
	function option:GetDefault()
		if self.dual then return self.default, self.default2 end
		return self.default
	end
	function option:IsVisible() return self.visible ~= false end
	function option:SetBubble(state) self.bubble = state ~= false end
	function option:SetLive(state) self.live = state ~= false end
	function option:SetResettable(state)
		self.resettable = state ~= false
		if self._ui then self._ui.update() end
	end
	function option:SetMinGap(n, silent)
		self.minGap = tonumber(n) or 0
		if self.dual then sliderCommit(self, self.value, self.value2, silent, false) end
	end
	function option:SetFillFrom(v)
		self.fillFrom = tonumber(v)
		if self._ui then self._ui.update() end
	end
	function option:SetThousands(state)
		self.thousands = state and true or false
		sliderBuildMarks(self)
		if self._ui then self._ui.layout() end
	end
	function option:SetText(text)
		self.text = tostring(text)
		if self._ui then self._ui.text() end
	end
	function option:GetText() return self.text end
	function option:SetIcon(icon)
		self.icon = icon
		if self._ui then self._ui.icon() end
	end
	function option:SetTooltip(text) self.tooltip = text end
	function option:SetCallback(fn)
		if typeof(fn) == "function" then self.callback = fn end
	end
	function option:SetEditable(state)
		self.editable = state ~= false
		if self._ui then self._ui.editable() end
	end
	function option:SetDisabled(state)
		if self.destroyed then return end
		self.disabled = state and true or false
		if self._ui then self._ui.disabled(self.disabled) end
	end
	function option:IsDisabled() return self.disabled == true end
	function option:SetVisible(state)
		if self.destroyed then return end
		self.visible = state ~= false
		if self._ui then self._ui.visible() end
	end
	function option:Destroy()
		if self.destroyed then return end
		self.destroyed = true
		library.flags[self.flag] = nil
		if self._ui then self._ui.destroy() end
	end
	function option:OnChanged(fn) return addListener(self, fn) end
	function option:OnRelease(fn) return addEvent(self, "release", fn) end
	setmetatable(option, {__newindex = function(t, i, v)
		if i == "Text" then
			option:SetText(v)
		else
			rawset(t, i, v)
		end
	end})
end

--============================== SLIDER: GIAO DIỆN ==============================
--Thiết kế "Halo Rail" (v6): bỏ hẳn viên thuốc đảo màu chữ của bản cũ, thay bằng MỘT THẺ HAI TẦNG:
--  Tầng trên: icon + tên bên trái; giá trị bên phải là chữ mono, gạch chân sáng dần khi rê chuột / gõ / kéo; nút đặt lại tròn nhỏ.
--  Tầng dưới: rãnh khoét mảnh; phần đã lấp là dải màu nhấn có vệt kính + vầng sáng toả quanh rãnh;
--             vạch chia là các chấm nằm ngay trên rãnh; núm tròn trắng lõi màu nhấn, có bóng đổ + quầng sáng nở ra khi kéo.
--  Bóng giá trị: thẻ màu nhấn đặc, chữ đảo màu, có mũi nhọn chỉ xuống núm. Nút - / + là hai nút vuông bo góc ở hai đầu rãnh.
--  Khi dùng fillFrom, điểm xuất phát của dải lấp có một vạch trục nhỏ.
--Cảm ứng: chạm là nhảy tới chỗ chạm, vuốt NGANG mới kéo (vuốt dọc vẫn cuộn menu bình thường).
--Kéo slider dùng chung một bộ kết nối toàn cục (nhiều slider cũng chỉ tốn 2 kết nối)
local sliderDrag = {}
local function ensureSliderHooks()
	if sliderDrag.hooked then return end
	sliderDrag.hooked = true
	bind(inputService.InputChanged, function(input)
		local p = sliderDrag.pending
		if p and input == p.input then
			--ngón tay vừa chạm vào slider: vuốt ngang -> kéo, vuốt dọc -> nhường cho thao tác cuộn
			local d = input.Position - p.start
			if math.abs(d.X) > 6 and math.abs(d.X) >= math.abs(d.Y) then
				sliderDrag.pending = nil
				p.go(input)
			elseif math.abs(d.Y) > 8 then
				sliderDrag.pending = nil
			end
			return
		end
		local a = sliderDrag.active
		if not a then return end
		if input.UserInputType == moveInput or (input.UserInputType == touchInput and input == a.input) then
			a.move(input)
		end
	end)
	bind(inputService.InputEnded, function(input)
		if not isPress(input) then return end
		local p = sliderDrag.pending
		if p and input == p.input then
			sliderDrag.pending = nil
			p.tap(input) --chạm nhanh, không vuốt: đặt giá trị tại chỗ chạm
		end
		local a = sliderDrag.active
		if a and (input.UserInputType ~= touchInput or input == a.input) then
			sliderDrag.active = nil
			a.stop()
		end
		local hold = sliderDrag.hold
		if hold then
			sliderDrag.hold = nil
			hold()
		end
	end)
end

--Bóng hiện giá trị nổi phía trên núm khi đang kéo (dùng chung, nằm trên cùng nên không bị cắt).
--Dạng "thẻ màu nhấn": khối bo góc đặc màu nhấn, chữ đảo màu, có mũi nhọn nhỏ chỉ xuống núm.
local bubble = {}
local function ensureBubble()
	if bubble.frame or not library.root then return end
	local frame = library:Create("Frame", {
		Name = "SliderBubble",
		ZIndex = POPUP_Z + 6,
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.new(0, 56, 0, 26),
		BackgroundColor3 = theme.Accent,
		BackgroundTransparency = 1,
		Visible = false,
		Parent = library.root
	})
	library:Create("UICorner", {CornerRadius = UDim.new(0, 9), Parent = frame})
	local scale = library:Create("UIScale", {Scale = 0.7, Parent = frame})
	--mũi nhọn: hình vuông xoay 45 độ, nửa dưới lòi ra khỏi thẻ (dựng trước chữ để chữ nằm trên)
	local tip = library:Create("Frame", {
		Name = "Tip",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, -1),
		Size = UDim2.new(0, 8, 0, 8),
		Rotation = 45,
		BackgroundColor3 = theme.Accent,
		BackgroundTransparency = 1,
		Parent = frame
	})
	library:Create("UICorner", {CornerRadius = UDim.new(0, 2), Parent = tip})
	local label = library:Create("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		TextColor3 = theme.OnAccent,
		TextTransparency = 1,
		Parent = frame
	})
	bubble.frame, bubble.label, bubble.tip = frame, label, tip
	bubble.motor = motor(0, function(v)
		frame.Visible = v > 0.02
		local t = c01(1 - v)
		local bg = c01(0.02 + t * 0.98)
		frame.BackgroundColor3 = theme.Accent
		frame.BackgroundTransparency = bg
		tip.BackgroundColor3 = theme.Accent
		tip.BackgroundTransparency = bg
		label.TextColor3 = theme.OnAccent
		label.TextTransparency = t
		scale.Scale = math.clamp(0.7 + 0.3 * v, 0.7, 1.08) --bật lên có độ nảy nhẹ
	end, 28, 0.78)
end

--px, py: toạ độ pixel thật (màn hình) của điểm mà bóng chỉ vào (tâm núm, đã trừ khoảng nâng)
local function placeBubble(text, px, py)
	ensureBubble()
	if not bubble.frame then return end
	local w = math.max(46, textService:GetTextSize(text, 12, Enum.Font.GothamBold, Vector2.new(9e9, 9e9)).X + 22)
	local origin = library.origin and library.origin.AbsolutePosition or Vector2.new(0, 0)
	local scale = library.uiScale
	local rx, ry = (px - origin.X) / scale, (py - origin.Y) / scale
	local screen = screenSize()
	local cx = math.clamp(rx, w / 2 + 4, math.max(w / 2 + 4, screen.X - w / 2 - 4))
	bubble.label.Text = text
	bubble.frame.Size = UDim2.new(0, w, 0, 26)
	bubble.frame.Position = UDim2.fromOffset(cx, ry)
	--thẻ bị đẩy vào trong màn hình thì mũi nhọn vẫn chỉ đúng vào núm
	bubble.tip.Position = UDim2.new(0.5, math.clamp(rx - cx, -(w / 2 - 12), w / 2 - 12), 1, -1)
	bubble.motor:Goal(1)
end

local function hideBubble()
	if bubble.motor then bubble.motor:Goal(0) end
end

--Màu lõi của núm kéo: màu nhấn; riêng nền nhấn quá sáng (trắng) thì dùng xám đậm để lõi vẫn nhìn thấy
function library._knobCore()
	local c = theme.Accent
	local luma = 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
	if luma > 0.8 then return Color3.fromRGB(26, 26, 26) end
	return c
end

--Lớp ánh sáng chéo rất nhẹ phủ lên "thẻ": sáng ở góc trái, mờ dần sang phải
function library._cardSheen(parent)
	return library:Create("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(1, 0.4),
		}),
		Rotation = 18,
		Parent = parent
	})
end

local function createSlider(option, parent)
	local PADX = library._pick(14, 12, 10) --lề trái / phải của thẻ
	local TOP = library._pick(9, 7, 6) --lề trên
	local HEAD_H = library._pick(24, 20, 18) --tầng trên: tên + giá trị
	local LANE_H = library._pick(36, 26, 24) --tầng dưới: rãnh + núm
	local BOT = library._pick(7, 5, 4) --lề dưới
	local KNOB = library._pick(26, 18, 16) --đường kính núm
	local TRACK = library._pick(10, 8, 6) --độ dày rãnh
	local AURA = library._pick(10, 8, 7) --độ nở của quầng sáng quanh núm
	local STEP_S = library._pick(30, 22, 20) --nút - / +
	local RESET_S = library._pick(26, 20, 18) --nút đặt lại
	local DOT = TOUCH and 4 or 3 --chấm vạch chia
	local LABEL_H = 14 --chiều cao thêm khi có nhãn mốc
	local FACE_R = 8 --bo góc thẻ (cùng cỡ với Toggle / Button)
	local HEAD_Y = TOP + HEAD_H --mép dưới tầng trên
	local BASE_H = HEAD_Y + LANE_H + BOT
	local HALF = math.floor(KNOB / 2)
	local HEAD_CY = TOP + math.floor(HEAD_H / 2)
	local LANE_CY = HEAD_Y + math.floor(LANE_H / 2)
	local VALUE_FONT = Enum.Font.RobotoMono
	local NK, CK = NumberSequenceKeypoint.new, ColorSequenceKeypoint.new
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
	local fx = library._fx
	local dual = option.dual == true
	local disabled = option.disabled == true or option.Disabled == true
	option.disabled = disabled
	option.visible = option.visible ~= false and option.Visible ~= false

	local fracA, fracB = 0, 1
	local hoverV, slideV, disV, resetV, focusV, resetH = 0, 0, 0, 0, 0, 0
	local sliding, activeThumb = false, 1
	local precise, anchorX, anchorF = false, 0, 0
	local focused, resetShown, buttonsOn = false, false, false
	local holdToken = 0
	local railL, hitL = PADX + HALF, 0 --lề từ mép thẻ tới đầu rãnh (tâm núm khi ở min / max)
	local valueW = dual and 84 or 54
	local tickNodes, labelNodes = {}, {}
	local stepL, stepR
	local paint, endSlide, updateBubble, layoutAll, holdStep, resetM, beginSlide

	local function getRange()
		local r = option.max - option.min
		return r == 0 and 1 or r
	end
	local function frac(v)
		return (v - option.min) / getRange()
	end
	local function pill(obj)
		return library:Create("UICorner", {CornerRadius = UDim.new(0.5, 0), Parent = obj})
	end

	--============ khung + thẻ ============
	local main = library:Create("Frame", {
		Name = "Slider",
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, BASE_H),
		BackgroundTransparency = 1,
		Visible = option.visible,
		Parent = parent.content
	})
	option.Instance = main

	local face = library:Create("Frame", {
		Name = "Face",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = theme.FillAlpha,
		Parent = main
	})
	corner(face, FACE_R)
	local line = stroke(face, theme.Fill, 1, theme.LineAlpha)
	library:Create("UIGradient", {Rotation = 90, Transparency = NumberSequence.new(0, 0.55), Parent = line}) --viền sáng ở cạnh trên
	local spot = fx.spot(face, main, FACE_R) --đốm sáng chạy theo con trỏ (giống Toggle / Button)

	--============ tầng trên: icon + tên | nút đặt lại | giá trị ============
	local icon, shift = rowIcon(option, face, PADX, 0, HEAD_CY)
	local title = library:Create("TextLabel", {
		Name = "Title",
		Position = UDim2.new(0, PADX + shift, 0, TOP),
		Size = UDim2.new(1, -(PADX + shift + 70), 0, HEAD_H),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 13,
		Font = Enum.Font.GothamMedium,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = face
	})

	--giá trị: chữ mono căn phải, không khung; gạch chân mờ báo hiệu gõ được, gạch màu nhấn nở từ giữa ra khi gõ / kéo
	local valueBox = library:Create("Frame", {
		Name = "Value",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -PADX, 0, TOP),
		Size = UDim2.new(0, valueW, 0, HEAD_H),
		BackgroundTransparency = 1,
		Parent = face
	})
	local inputvalue = library:Create("TextBox", {
		Size = UDim2.new(1, 0, 1, -3),
		BackgroundTransparency = 1,
		Text = "",
		TextSize = 13,
		Font = VALUE_FONT,
		TextXAlignment = Enum.TextXAlignment.Right,
		ClearTextOnFocus = false,
		Parent = valueBox
	})
	local underline = library:Create("Frame", {
		Name = "Underline",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -1),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = theme.Fill,
		Parent = valueBox
	})
	local focusLine = library:Create("Frame", {
		Name = "FocusLine",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 0),
		Size = UDim2.new(0, 0, 0, 2),
		BackgroundColor3 = theme.Accent,
		Visible = false,
		Parent = valueBox
	})
	pill(focusLine)

	--nút đặt lại (chỉ hiện khi giá trị khác mặc định): nút tròn nhỏ bật ra bên trái giá trị
	local resetBtn = library:Create("TextButton", {
		Name = "Reset",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -(PADX + valueW + 6), 0, HEAD_CY),
		Size = UDim2.new(0, RESET_S, 0, RESET_S),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 1,
		Visible = false,
		Parent = face
	})
	pill(resetBtn)
	local resetScale = library:Create("UIScale", {Scale = 0.5, Parent = resetBtn})
	local resetGlyph = glyph(resetBtn, {"lucide:rotate-ccw", "lucide:undo-2", "lucide:refresh-ccw"}, "x", RESET_S - 8, theme.SubText)

	--============ tầng dưới: rãnh + dải lấp + núm ============
	--lane: đoạn mà TÂM núm chạy (0..1); rãnh nhìn thấy dài thêm nửa núm mỗi đầu để núm ở min / max vẫn nằm gọn trên rãnh
	local lane = library:Create("Frame", {
		Name = "Lane",
		Position = UDim2.new(0, railL, 0, HEAD_Y),
		Size = UDim2.new(1, -(railL * 2), 0, LANE_H),
		BackgroundTransparency = 1,
		Parent = face
	})
	local groove = library:Create("Frame", {
		Name = "Groove",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, -HALF, 0.5, 0),
		Size = UDim2.new(1, KNOB, 0, TRACK),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 0.9,
		Parent = lane
	})
	pill(groove)
	local grooveLine = stroke(groove, theme.Fill, 1, 0.93)
	if not library.lite then
		--bóng trong: đậm ở mép trên, tan dần xuống -> rãnh có cảm giác bị khoét
		local shade = library:Create("Frame", {
			Name = "Shade",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = BLACK,
			Parent = groove
		})
		pill(shade)
		library:Create("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({NK(0, 0.4), NK(0.6, 0.85), NK(1, 1)}),
			Parent = shade
		})
	end

	--vầng sáng toả quanh dải lấp (sáng nhất ở giữa, tan dần lên / xuống)
	local glow
	if not library.lite then
		glow = library:Create("Frame", {
			Name = "Glow",
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = theme.Accent,
			BackgroundTransparency = 0.7,
			Visible = false,
			Parent = lane
		})
		pill(glow)
		library:Create("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({NK(0, 1), NK(0.5, 0.45), NK(1, 1)}),
			Parent = glow
		})
	end

	--dải lấp: gradient màu nhấn + vệt kính ở nửa trên
	local fill = library:Create("Frame", {
		Name = "Fill",
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = WHITE,
		Parent = lane
	})
	pill(fill)
	accentGradient(fill, 0)
	if not library.lite then
		local gloss = library:Create("Frame", {
			Name = "Gloss",
			Position = UDim2.new(0, 3, 0, 1),
			Size = UDim2.new(1, -6, 0.45, 0),
			BackgroundColor3 = WHITE,
			Parent = fill
		})
		pill(gloss)
		library:Create("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({NK(0, 0.6), NK(1, 1)}),
			Parent = gloss
		})
	end

	--vạch trục: điểm xuất phát của dải lấp khi dùng fillFrom
	local pivot = library:Create("Frame", {
		Name = "Pivot",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.new(0, 2, 0, TRACK + 8),
		BackgroundColor3 = theme.Text,
		Visible = false,
		Parent = lane
	})
	pill(pivot)

	--vạch chia: các chấm nằm trên rãnh
	local ticks = library:Create("Frame", {
		Name = "Ticks",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Parent = lane
	})

	--núm: quầng sáng + bóng đổ + thân trắng (gradient nhẹ) + lõi màu nhấn
	local function makeKnob(z)
		local k = {}
		k.holder = library:Create("Frame", {
			Name = "Knob",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.new(0, KNOB, 0, KNOB),
			BackgroundTransparency = 1,
			ZIndex = z,
			Parent = lane
		})
		k.aura = fx.glow(k.holder, UDim2.new(0.5, 0, 0.5, 0), function(g)
			return UDim2.new(0, KNOB + g * 2, 0, KNOB + g * 2)
		end, KNOB / 2, AURA)
		if not library.lite then
			k.shadow = library:Create("Frame", {
				Name = "Shadow",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, 2),
				Size = UDim2.new(0, KNOB + 2, 0, KNOB + 2),
				BackgroundColor3 = BLACK,
				BackgroundTransparency = 0.72,
				Parent = k.holder
			})
			pill(k.shadow)
		end
		k.body = library:Create("Frame", {
			Name = "Body",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.new(0, KNOB, 0, KNOB),
			BackgroundColor3 = WHITE,
			Parent = k.holder
		})
		pill(k.body)
		library:Create("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new({CK(0, WHITE), CK(1, Color3.fromRGB(206, 206, 206))}),
			Parent = k.body
		})
		k.rim = stroke(k.body, BLACK, 1, 0.78)
		k.core = library:Create("Frame", {
			Name = "Core",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.new(0, 6, 0, 6),
			BackgroundColor3 = theme.Accent,
			Parent = k.body
		})
		pill(k.core)
		return k
	end
	local knobA = makeKnob(2)
	local knobB = dual and makeKnob(2) or nil

	--nhãn mốc (nằm dưới rãnh, thẳng hàng với lane)
	local labels = library:Create("Frame", {
		Name = "Labels",
		Position = UDim2.new(0, railL, 0, HEAD_Y + LANE_H - 2),
		Size = UDim2.new(1, -(railL * 2), 0, 12),
		BackgroundTransparency = 1,
		Parent = face
	})

	--màn che khi vô hiệu hoá
	local veil = library:Create("Frame", {
		Name = "Veil",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = theme.Background,
		BackgroundTransparency = 1,
		Visible = false,
		Parent = face
	})
	corner(veil, FACE_R)

	--vùng bấm / kéo: toàn bộ tầng dưới (tầng trên là tên + giá trị nên không kéo nhầm)
	local hit = library:Create("Frame", {
		Name = "Hit",
		Position = UDim2.new(0, 0, 0, HEAD_Y),
		Size = UDim2.new(1, 0, 1, -HEAD_Y),
		BackgroundTransparency = 1,
		Parent = face
	})

	--nút - / + (chỉ khi buttons = true, một núm): hai nút vuông bo góc ở hai đầu rãnh
	local function makeStep(kind)
		local b = library:Create("TextButton", {
			Name = kind,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.new(0, STEP_S, 0, STEP_S),
			BackgroundColor3 = theme.Fill,
			BackgroundTransparency = 0.95,
			Parent = face
		})
		corner(b, 7)
		local s = stroke(b, theme.Fill, 1, 0.93)
		local g = glyph(b, {kind == "minus" and "lucide:minus" or "lucide:plus"}, kind, 12, theme.Dim)
		return {button = b, stroke = s, glyph = g, hover = 0, dir = kind == "minus" and -1 or 1}
	end

	--============ giá trị hiển thị ============
	local function editText()
		if dual then return tostring(option.value) .. " - " .. tostring(option.value2) end
		return tostring(option.value)
	end
	local function shownText()
		if dual then return sliderText(option, option.value) .. " – " .. sliderText(option, option.value2) end
		return sliderText(option, option.value)
	end
	local function layoutHead()
		local left = PADX + shift
		local right = PADX + valueW + 8 + (resetShown and (RESET_S + 4) or 0)
		title.Position = UDim2.new(0, left, 0, TOP)
		title.Size = UDim2.new(1, -(left + right), 0, HEAD_H)
		valueBox.Size = UDim2.new(0, valueW, 0, HEAD_H)
		resetBtn.Position = UDim2.new(1, -(PADX + valueW + 6), 0, HEAD_CY)
	end
	local function refreshText()
		if focused then return end
		local text = shownText()
		inputvalue.Text = text
		local w = textService:GetTextSize(text, 13, VALUE_FONT, Vector2.new(9e9, 9e9)).X + 10
		valueW = math.clamp(math.floor(w + 0.5), dual and 76 or 44, math.max(76, math.floor((WIDTH - 16) * 0.55)))
		layoutHead()
	end
	local function refreshReset()
		local show = option.resettable ~= false and (option.value ~= option.default or (dual and option.value2 ~= option.default2))
		show = show and true or false
		if show ~= resetShown then
			resetShown = show
			resetM:Goal(show and 1 or 0)
			layoutHead()
		end
	end

	--vạch chia + nhãn mốc
	local function buildMarks()
		for _, n in ipairs(tickNodes) do n.node:Destroy() end
		for _, n in ipairs(labelNodes) do n.node:Destroy() end
		tickNodes, labelNodes = {}, {}
		local anyLabel = false
		for _, m in ipairs(option._marks or {}) do
			local f = frac(m.value)
			if not m.hidden and f > 0.03 and f < 0.97 then
				local dot = library:Create("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(f, 0, 0.5, 0),
					Size = UDim2.new(0, DOT, 0, DOT),
					BackgroundColor3 = theme.SubText,
					BackgroundTransparency = 0.5,
					Parent = ticks
				})
				pill(dot)
				tickNodes[#tickNodes + 1] = {node = dot, value = m.value, f = f}
			end
			if m.label then
				anyLabel = true
				local w = textService:GetTextSize(m.label, 10, Enum.Font.GothamMedium, Vector2.new(9e9, 9e9)).X + 2
				local lab = library:Create("TextLabel", {
					AnchorPoint = Vector2.new(f, 0),
					Position = UDim2.new(f, 0, 0, 0),
					Size = UDim2.new(0, w, 0, 12),
					BackgroundTransparency = 1,
					Text = m.label,
					TextSize = 10,
					TextColor3 = theme.Muted,
					Parent = labels
				})
				labelNodes[#labelNodes + 1] = {node = lab, f = f}
			end
		end
		return anyLabel
	end

	layoutAll = function()
		buttonsOn = option.buttons == true and not dual
		if buttonsOn and not stepL then
			stepL, stepR = makeStep("minus"), makeStep("plus")
			for _, st in ipairs({stepL, stepR}) do
				local b = st.button
				b.InputBegan:Connect(function(input)
					if input.UserInputType == moveInput then
						st.hover = 1
						paint()
					elseif isPress(input) and not disabled then
						holdStep(st.dir)
					end
				end)
				b.InputEnded:Connect(function(input)
					if input.UserInputType == moveInput then
						st.hover = 0
						paint()
					end
				end)
			end
		end
		local side = buttonsOn and (PADX + STEP_S + 8) or PADX
		railL = side + HALF
		hitL = buttonsOn and (PADX + STEP_S + 3) or 0
		if stepL then
			stepL.button.Visible, stepR.button.Visible = buttonsOn, buttonsOn
			stepL.button.Position = UDim2.new(0, PADX + math.floor(STEP_S / 2), 0, LANE_CY)
			stepR.button.Position = UDim2.new(1, -(PADX + math.floor(STEP_S / 2)), 0, LANE_CY)
		end
		local hasLabels = buildMarks()
		main.Size = UDim2.new(1, 0, 0, BASE_H + (hasLabels and LABEL_H or 0))
		lane.Position = UDim2.new(0, railL, 0, HEAD_Y)
		lane.Size = UDim2.new(1, -(railL * 2), 0, LANE_H)
		labels.Position = UDim2.new(0, railL, 0, HEAD_Y + LANE_H - 2)
		labels.Size = UDim2.new(1, -(railL * 2), 0, 12)
		hit.Position = UDim2.new(0, hitL, 0, HEAD_Y)
		hit.Size = UDim2.new(1, -(hitL * 2), 1, -HEAD_Y)
	end

	--============ vẽ ============
	local function paintKnob(k, f, on)
		local hv = c01(hoverV)
		local d = math.floor(KNOB * (1 + 0.1 * hv + 0.04 * on) + 0.5)
		k.holder.Position = UDim2.new(f, 0, 0.5, 0)
		k.body.Size = UDim2.new(0, d, 0, d)
		k.body.BackgroundTransparency = c01(0.5 * disV)
		k.rim.Transparency = c01(mix(0.78, 0.55, on) + 0.2 * disV)
		local cd = math.floor(KNOB * mix(0.3, 0.52, on) + 0.5) --lõi phình ra khi giữ núm
		k.core.Size = UDim2.new(0, cd, 0, cd)
		k.core.BackgroundColor3 = library._knobCore():Lerp(theme.Muted, disV)
		if k.shadow then
			k.shadow.Position = UDim2.new(0.5, 0, 0.5, 2 + math.floor(2 * on + 0.5))
			k.shadow.Size = UDim2.new(0, d + 2, 0, d + 2)
			k.shadow.BackgroundTransparency = c01(mix(0.72, 0.6, on) + 0.3 * disV)
		end
		k.aura.paint(theme.Accent, c01(0.04 + 0.22 * hv + 0.62 * on), disV)
	end

	paint = function()
		local dis = disV
		local hv, sv = c01(hoverV), c01(slideV)
		local act = math.max(hv, sv)
		local a, b, z
		if dual then
			a, b = fracA, fracB
		else
			z = (math.clamp(tonumber(option.fillFrom) or 0, option.min, option.max) - option.min) / getRange()
			a, b = math.min(z, fracA), math.max(z, fracA)
		end
		local span = math.max(0, b - a)
		local ext0 = a <= 0.0005 and HALF or 0 --dải lấp chạm đầu rãnh thì kéo dài thêm nửa núm cho khít
		local ext1 = b >= 0.9995 and HALF or 0

		--thẻ
		face.BackgroundColor3 = theme.Fill
		face.BackgroundTransparency = fade(c01(mix(theme.FillAlpha, theme.FillHover, hv)), dis)
		line.Color = theme.Fill:Lerp(theme.Accent, sv * 0.6)
		line.Transparency = fade(c01(mix(mix(theme.LineAlpha, theme.LineHover, hv), 0.5, sv)), dis)
		spot.paint(hv, dis, 0.8, 0.5)

		--rãnh + dải lấp + vầng sáng
		groove.BackgroundColor3 = theme.Fill
		groove.BackgroundTransparency = c01(mix(0.9, 0.84, act))
		grooveLine.Transparency = fade(c01(mix(0.93, 0.8, act)), dis)
		local on = span > 0.0005
		fill.Visible = on
		fill.Position = UDim2.new(a, -ext0, 0.5, 0)
		fill.Size = UDim2.new(span, ext0 + ext1, 0, TRACK)
		fill.BackgroundTransparency = c01(0.55 * dis)
		if glow then
			glow.Visible = on and dis < 0.95
			glow.Position = UDim2.new(a, -ext0 - 3, 0.5, 0)
			glow.Size = UDim2.new(span, ext0 + ext1 + 6, 0, TRACK + 14)
			glow.BackgroundColor3 = theme.Accent
			glow.BackgroundTransparency = fade(c01(mix(mix(0.7, 0.5, hv), 0.15, sv)), dis)
		end
		if not dual and z > 0.001 and z < 0.999 then
			pivot.Visible = true
			pivot.Position = UDim2.new(z, 0, 0.5, 0)
			pivot.BackgroundColor3 = theme.Text
			pivot.BackgroundTransparency = fade(c01(mix(0.55, 0.25, act)), dis)
		else
			pivot.Visible = false
		end

		--chấm vạch chia: nằm trong dải lấp thì đảo màu
		for _, t in ipairs(tickNodes) do
			local lit = t.f >= a - 1e-6 and t.f <= b + 1e-6
			t.node.BackgroundColor3 = lit and theme.OnAccent or theme.SubText
			t.node.BackgroundTransparency = fade(lit and 0.35 or 0.5, dis)
		end
		--nhãn sáng lên khi núm tới gần
		for _, l in ipairs(labelNodes) do
			local near = math.abs(l.f - fracA)
			if dual then near = math.min(near, math.abs(l.f - fracB)) end
			l.node.TextColor3 = theme.Muted:Lerp(theme.Text, c01(1 - near / 0.1))
			l.node.TextTransparency = 0.55 * dis
		end

		--tầng trên
		title.TextColor3 = theme.Dim:Lerp(theme.Text, act)
		paintIcon(icon, theme.SubText:Lerp(theme.Text, act):Lerp(theme.Accent, sv * 0.5))
		inputvalue.TextColor3 = theme.Text:Lerp(theme.Accent, 0.55 * sv)
		inputvalue.TextTransparency = 0.55 * dis
		underline.BackgroundColor3 = theme.Fill
		underline.BackgroundTransparency = fade(c01(mix(0.9, 0.7, hv)), dis)
		local focusAmt = c01(math.max(sv, focusV))
		focusLine.Visible = focusAmt > 0.01
		focusLine.BackgroundColor3 = theme.Accent
		focusLine.Size = UDim2.new(focusAmt, 0, 0, 2)
		focusLine.BackgroundTransparency = c01(1 - focusAmt)

		resetBtn.Visible = resetV > 0.02
		resetScale.Scale = 0.5 + 0.5 * c01(resetV)
		resetBtn.BackgroundColor3 = theme.Fill
		resetBtn.BackgroundTransparency = c01(1 - c01(resetV) * (0.06 + 0.14 * resetH))
		resetGlyph.paint(theme.SubText:Lerp(theme.Text, math.max(act, resetH)))
		resetGlyph.fade(c01(1 - resetV + 0.55 * dis))

		if stepL then
			for _, st in ipairs({stepL, stepR}) do
				local limit = (st.dir < 0 and option.value <= option.min) or (st.dir > 0 and option.value >= option.max)
				st.button.BackgroundTransparency = fade(c01(mix(0.95, 0.86, st.hover)), dis)
				st.stroke.Transparency = fade(c01(mix(0.93, 0.78, st.hover)), dis)
				st.glyph.paint(theme.Dim:Lerp(theme.Text, st.hover))
				st.glyph.fade(limit and 0.65 or 0.55 * dis)
			end
		end

		veil.Visible = dis > 0.01
		veil.BackgroundTransparency = c01(1 - 0.55 * dis)

		--núm (núm đang giữ nổi lên trên núm còn lại)
		knobA.holder.ZIndex = (dual and activeThumb == 2) and 2 or 3
		paintKnob(knobA, fracA, (not dual or activeThumb == 1) and sv or 0)
		if knobB then
			knobB.holder.ZIndex = activeThumb == 2 and 3 or 2
			paintKnob(knobB, fracB, activeThumb == 2 and sv or 0)
		end

		if sliding then updateBubble() end
	end

	local valueA = motor(frac(option.value), function(v) fracA = v; paint() end, 32, 1)
	local valueB = dual and motor(frac(option.value2), function(v) fracB = v; paint() end, 32, 1) or nil
	local hoverM = motor(0, function(v) hoverV = v; paint() end, 22, 1)
	local slideM = motor(0, function(v) slideV = v; paint() end, 26, 0.8)
	local disM = motor(disabled and 1 or 0, function(v) disV = v; paint() end, 20, 1)
	local focusM = motor(0, function(v) focusV = v; paint() end, 22, 1)
	resetM = motor(0, function(v) resetV = v; paint() end, 22, 1)

	--bóng giá trị bám theo tâm núm đang giữ
	updateBubble = function()
		if option.bubble == false then return end
		local useB = dual and activeThumb == 2
		local f = useB and fracB or fracA
		local text = sliderText(option, useB and option.value2 or option.value)
		local lift = (HALF + (TOUCH and 26 or 12)) * library.uiScale
		placeBubble(text, lane.AbsolutePosition.X + lane.AbsoluteSize.X * f, lane.AbsolutePosition.Y + lane.AbsoluteSize.Y / 2 - lift)
	end

	--============ kéo ============
	local function pointerFrac(input)
		return (input.Position.X - lane.AbsolutePosition.X) / math.max(lane.AbsoluteSize.X, 1)
	end

	local function dragTo(f)
		local v = option.min + c01(f) * getRange()
		if dual then
			if activeThumb == 1 then
				sliderCommit(option, v, nil, false, false, 1)
			else
				sliderCommit(option, nil, v, false, false, 2)
			end
		else
			sliderCommit(option, v, nil, false, false)
		end
	end

	local function onMove(input)
		local w = math.max(lane.AbsoluteSize.X, 1)
		local px = input.Position.X
		if inputService:IsKeyDown(Enum.KeyCode.LeftShift) or inputService:IsKeyDown(Enum.KeyCode.RightShift) then
			--giữ Shift: kéo chậm gấp 10 lần để chỉnh tinh
			if not precise then
				precise = true
				anchorX = px
				anchorF = frac((dual and activeThumb == 2) and option.value2 or option.value)
			end
			dragTo(anchorF + (px - anchorX) / w * 0.1)
		else
			precise = false
			dragTo((px - lane.AbsolutePosition.X) / w)
		end
	end

	endSlide = function()
		if not sliding then return end
		sliding = false
		option._dragging = false
		lockScroll(parent, false)
		slideM:Goal(0)
		hideBubble()
		if option._pending then
			option._pending = false
			sliderEmit(option)
		end
		if option.dual then
			fireEvent(option, "release", option.value, option.value2)
		else
			fireEvent(option, "release", option.value)
		end
	end

	beginSlide = function(input)
		if sliding or disabled then return end
		if sliderDrag.active then sliderDrag.active.stop() end
		sliding = true
		option._dragging = true
		precise = false
		if dual then
			local f = pointerFrac(input)
			local fa, fb = frac(option.value), frac(option.value2)
			if fa == fb then
				activeThumb = f < fa and 1 or 2
			else
				activeThumb = math.abs(f - fa) <= math.abs(f - fb) and 1 or 2
			end
		else
			activeThumb = 1
		end
		lockScroll(parent, true)
		slideM:Goal(1)
		sliderDrag.active = {input = input, move = onMove, stop = endSlide}
		ensureSliderHooks()
		onMove(input)
		updateBubble()
	end

	--chạm nhanh bằng ngón tay: nhảy tới chỗ chạm rồi thả luôn
	local function tapTo(input)
		beginSlide(input)
		if sliderDrag.active and sliderDrag.active.input == input then
			sliderDrag.active = nil
		end
		endSlide()
	end

	hit.InputBegan:Connect(function(input)
		if disabled then return end
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			if option.resettable ~= false then option:Reset() end
		elseif isPress(input) then
			if input.UserInputType == touchInput then
				--chưa kéo ngay: chờ xem ngón tay vuốt ngang (kéo) hay vuốt dọc (cuộn menu)
				if sliderDrag.active then sliderDrag.active.stop() end
				sliderDrag.pending = {
					owner = option,
					input = input,
					start = input.Position,
					go = function(i) beginSlide(i) end,
					tap = function(i) tapTo(i) end,
				}
				ensureSliderHooks()
			else
				beginSlide(input)
			end
		end
	end)

	interact(main, function(h)
		if disabled then h = false end
		hoverM:Goal(h and 1 or 0)
		spot.setHover(h)
	end)

	--nút - / + : giữ để lặp lại, giữ Shift để nhảy 10 bước
	local function stepBy(dir)
		if disabled or option.destroyed then return end
		local mult = (inputService:IsKeyDown(Enum.KeyCode.LeftShift) or inputService:IsKeyDown(Enum.KeyCode.RightShift)) and 10 or 1
		sliderCommit(option, option.value + dir * option.step * mult, nil, false, false)
	end
	holdStep = function(dir)
		holdToken = holdToken + 1
		local token = holdToken
		sliderDrag.hold = function() holdToken = holdToken + 1 end
		ensureSliderHooks()
		stepBy(dir)
		task.delay(0.4, function()
			while token == holdToken and not option.destroyed and not disabled do
				stepBy(dir)
				task.wait(0.05)
			end
		end)
	end

	--nút đặt lại
	resetBtn.InputBegan:Connect(function(input)
		if input.UserInputType == moveInput then
			resetH = 1
			paint()
		end
	end)
	resetBtn.InputEnded:Connect(function(input)
		if input.UserInputType == moveInput then
			resetH = 0
			paint()
		end
	end)
	resetBtn.Activated:Connect(function()
		if disabled then return end
		resetGlyph.holder.Rotation = 0
		tween(resetGlyph.holder, 0.45, {Rotation = -360})
		option:Reset()
	end)

	--ô nhập số
	local editable = option.editable ~= false
	local function applyEditable()
		editable = option.editable ~= false
		inputvalue.TextEditable = editable and not disabled
		pcall(function() inputvalue.Interactable = editable and not disabled end)
	end
	applyEditable()

	inputvalue.Focused:Connect(function()
		focused = true
		focusM:Goal(1)
		inputvalue.Text = editText()
		pcall(function()
			inputvalue.SelectionStart = 1
			inputvalue.CursorPosition = #inputvalue.Text + 1
		end)
	end)
	inputvalue.FocusLost:Connect(function()
		local typed = inputvalue.Text
		focused = false
		focusM:Goal(0)
		if typed ~= editText() and not option.destroyed then
			local nums = parseNumbers(typed, option.thousands)
			if #nums >= 1 then
				if dual then
					option:SetValue(nums[1], nums[2] or option.value2)
				else
					option:SetValue(nums[1])
				end
			end
		end
		refreshText()
	end)
	attachTooltip(main, option)

	option._ui = {
		update = function()
			valueA:Goal(frac(option.value))
			if valueB then valueB:Goal(frac(option.value2)) end
			refreshText()
			refreshReset()
			paint()
		end,
		layout = function()
			layoutAll()
			valueA:Snap(frac(option.value))
			if valueB then valueB:Snap(frac(option.value2)) end
			refreshText()
			refreshReset()
			paint()
		end,
		text = function()
			title.Text = option.text
		end,
		icon = function()
			if icon then icon.holder:Destroy() end
			icon, shift = rowIcon(option, face, PADX, 0, HEAD_CY)
			layoutHead()
			paint()
		end,
		editable = applyEditable,
		disabled = function(state)
			disabled = state
			disM:Goal(state and 1 or 0)
			if state then
				hoverM:Goal(0)
				endSlide()
			end
			applyEditable()
		end,
		visible = function()
			main.Visible = option.visible
			if not option.visible then
				hideTip()
				endSlide()
			end
		end,
		destroy = function()
			endSlide()
			holdToken = holdToken + 1
			if sliderDrag.pending and sliderDrag.pending.owner == option then sliderDrag.pending = nil end
			hideTip()
			valueA:Destroy()
			if valueB then valueB:Destroy() end
			hoverM:Destroy()
			slideM:Destroy()
			disM:Destroy()
			focusM:Destroy()
			resetM:Destroy()
			main:Destroy()
		end,
	}

	layoutAll()
	valueA:Snap(frac(option.value))
	if valueB then valueB:Snap(frac(option.value2)) end
	refreshText()
	refreshReset()
	paint()
end

--============================== LIST: DỮ LIỆU + API ==============================
--AddList({
--  text, icon, values = {"A", "B", {name = "C", value = 3, icon = "lucide:zap", description = "mô tả", disabled = false, color = Color3}},
--  value (mục chọn sẵn; mặc định mục đầu tiên), flag, callback(value, key) | multi: callback(danhSách, mụcVừaĐổi, đangChọn), tooltip,
--  multi = true (chọn nhiều; value = {"A", "B"}), search = true | false (mặc định tự hiện khi > 7 mục), sort = true,
--  nullable = true (bấm lại mục đang chọn để bỏ chọn), closeOnSelect, maxVisible (số dòng tối đa, mặc định 5),
--  placeholder, searchPlaceholder, emptyText, selectAllText, clearText, actions = false (ẩn nút Chọn tất cả / Bỏ chọn),
--  disabled, visible
--})
--Mục dạng bảng: callback nhận value gốc nếu có field value, không thì nhận tên mục.
local function listMakeEntry(v)
	if type(v) == "table" then
		local raw = v.value
		if raw == nil then raw = v.Value end
		local name = v.text or v.Text or v.name or v.Name or v.label or v.Label or v.title or v.Title
		if name == nil then name = raw end
		if name == nil then return nil end
		local e = {name = tostring(name), raw = raw}
		e.key = tostring(v.key or v.Key or e.name) --tên mục là khoá; trùng tên thì đặt thêm field key
		e.icon = v.icon or v.Icon
		local desc = v.description or v.Description or v.desc or v.Desc or v.subtitle
		if desc ~= nil and tostring(desc) ~= "" then e.desc = tostring(desc) end
		e.disabled = v.disabled == true or v.Disabled == true
		local c = v.color or v.Color
		e.color = typeof(c) == "Color3" and c or nil
		return e
	end
	if v == nil then return nil end
	local s = tostring(v)
	return {key = s, name = s}
end

local function listAddEntry(option, v)
	local e = listMakeEntry(v)
	if not e or option.byKey[e.key] then return nil end
	option.entries[#option.entries + 1] = e
	option.byKey[e.key] = e
	return e
end

local function listReorder(option)
	local order = {}
	for i, e in ipairs(option.entries) do order[i] = e end
	if option.sort then
		table.sort(order, function(a, b)
			local la, lb = string.lower(a.name), string.lower(b.name)
			if la == lb then return a.key < b.key end
			return la < lb
		end)
	end
	for i, e in ipairs(order) do e.order = i end
end

local function listFind(option, v)
	if v == nil then return nil end
	local e = option.byKey[tostring(v)]
	if e then return e end
	local s = tostring(v)
	for _, x in ipairs(option.entries) do
		if x.name == s or (x.raw ~= nil and x.raw == v) then return x end
	end
	return nil
end

local function listPublic(e)
	if e.raw ~= nil then return e.raw end
	return e.key
end

local function listSelectedKeys(option)
	local out = {}
	for _, e in ipairs(option.entries) do
		if option.selected[e.key] then out[#out + 1] = e.key end
	end
	return out
end

--cập nhật option.value + flag theo option.selected
local function listSync(option)
	local keys = listSelectedKeys(option)
	if option.multi then
		option.value = keys
		local copy = {}
		for i, k in ipairs(keys) do copy[i] = k end
		library.flags[option.flag] = copy
	else
		option.value = keys[1] or ""
		library.flags[option.flag] = option.value
	end
end

local function listEmit(option, key, state)
	if option.multi then
		local vals = {}
		for _, e in ipairs(option.entries) do
			if option.selected[e.key] then vals[#vals + 1] = listPublic(e) end
		end
		local ce = key and option.byKey[key]
		local changed = ce and listPublic(ce) or key
		safeCall("callback", option.callback, vals, changed, state)
		fireListeners(option, vals, changed, state)
	else
		local e = option.byKey[option.value]
		local v = e and listPublic(e) or option.value
		safeCall("callback", option.callback, v, option.value)
		fireListeners(option, v, option.value)
	end
end

--force: luôn gọi callback kể cả khi không đổi (chọn lại cùng mục ở chế độ một lựa chọn)
local function listCommit(option, sel, silent, key, state, force)
	local before = option.selected
	local changed = false
	for k in pairs(sel) do
		if not before[k] then changed = true break end
	end
	if not changed then
		for k in pairs(before) do
			if not sel[k] then changed = true break end
		end
	end
	option.selected = sel
	listSync(option)
	local ui = option._ui
	if ui then ui.selection() end
	if not silent and (changed or force) then
		listEmit(option, key, state)
	end
	return changed
end

local function listInit(option)
	option.multi = option.multi == true or option.multiple == true or option.Multi == true
	option.entries, option.byKey, option.selected = {}, {}, {}
	option.items = {}
	local raw = typeof(option.values) == "table" and option.values or {}
	option.values = raw
	if #raw > 0 then
		for _, v in ipairs(raw) do listAddEntry(option, v) end
	else
		for _, v in next, raw do listAddEntry(option, v) end
	end
	listReorder(option)

	local initial = option.value
	if option.multi then
		local arr = type(initial) == "table" and initial or ((initial ~= nil and initial ~= "") and {initial} or {})
		if #arr == 0 and next(arr) ~= nil then
			local picked = {}
			for k, val in pairs(arr) do
				if val == true then picked[#picked + 1] = k end
			end
			arr = picked
		end
		for _, x in ipairs(arr) do
			local e = listFind(option, x)
			if not e then
				e = listAddEntry(option, x)
				listReorder(option)
			end
			if e then option.selected[e.key] = true end
		end
	else
		if initial == nil then
			initial = option.entries[1] and option.entries[1].key or "" --mặc định: mục đầu tiên
		end
		initial = tostring(initial)
		if initial ~= "" then
			local e = listFind(option, initial)
			if not e then
				e = listAddEntry(option, initial)
				listReorder(option)
			end
			if e then option.selected[e.key] = true end
		end
	end
	listSync(option)
end

local function listApi(option)
	function option:AddValue(v)
		if self.destroyed then return end
		local e = listAddEntry(self, v)
		if not e then return end
		listReorder(self)
		if self._ui then self._ui.add(e) end
	end
	function option:AddValues(list)
		if self.destroyed or type(list) ~= "table" then return end
		local added = {}
		if #list > 0 then
			for _, v in ipairs(list) do
				local e = listAddEntry(self, v)
				if e then added[#added + 1] = e end
			end
		else
			for _, v in next, list do
				local e = listAddEntry(self, v)
				if e then added[#added + 1] = e end
			end
		end
		if #added == 0 then return end
		listReorder(self)
		if self._ui then
			if #added == 1 then self._ui.add(added[1]) else self._ui.rebuild() end
		end
	end
	function option:RemoveValue(v, silent)
		if self.destroyed then return end
		local e = listFind(self, v)
		if not e then return end
		for i, x in ipairs(self.entries) do
			if x == e then
				table.remove(self.entries, i)
				break
			end
		end
		self.byKey[e.key] = nil
		listReorder(self)
		if self._ui then self._ui.remove(e) end
		if self.selected[e.key] then
			local sel = {}
			for k in pairs(self.selected) do
				if k ~= e.key then sel[k] = true end
			end
			listCommit(self, sel, silent, e.key, false, true)
		end
	end
	--thay toàn bộ danh sách; mục đang chọn còn trong danh sách mới thì giữ, không thì bỏ chọn (không gọi callback)
	function option:SetValues(list)
		if self.destroyed then return end
		self.entries, self.byKey = {}, {}
		if type(list) == "table" then
			if #list > 0 then
				for _, v in ipairs(list) do listAddEntry(self, v) end
			else
				for _, v in next, list do listAddEntry(self, v) end
			end
		end
		local sel = {}
		for k in pairs(self.selected) do
			if self.byKey[k] then sel[k] = true end
		end
		self.selected = sel
		listReorder(self)
		listSync(self)
		if self._ui then
			self._ui.rebuild()
			self._ui.selection()
		end
	end
	option.Refresh = option.SetValues
	function option:Clear(silent)
		if self.destroyed then return end
		local had = next(self.selected) ~= nil
		self.entries, self.byKey, self.selected = {}, {}, {}
		listSync(self)
		if self._ui then
			self._ui.rebuild()
			self._ui.selection()
		end
		if had and not silent then listEmit(self, nil, false) end
	end
	function option:SetValue(v, silent)
		if self.destroyed then return end
		local sel = {}
		local key
		if self.multi then
			local arr = type(v) == "table" and v or ((v ~= nil and v ~= "") and {v} or {})
			if #arr == 0 and next(arr) ~= nil then
				local picked = {}
				for k, val in pairs(arr) do
					if val == true then picked[#picked + 1] = k end
				end
				arr = picked
			end
			for _, x in ipairs(arr) do
				local e = listFind(self, x)
				if not e then
					self:AddValue(x)
					e = listFind(self, x)
				end
				if e then sel[e.key] = true end
			end
			listCommit(self, sel, silent, nil, nil, false)
		else
			if v ~= nil and v ~= "" then
				local e = listFind(self, v)
				if not e then
					self:AddValue(v)
					e = listFind(self, v)
				end
				if e then
					sel[e.key] = true
					key = e.key
				end
			end
			listCommit(self, sel, silent, key, key ~= nil, true)
		end
	end
	function option:GetValue()
		if self.multi then
			local out = {}
			for _, e in ipairs(self.entries) do
				if self.selected[e.key] then out[#out + 1] = listPublic(e) end
			end
			return out
		end
		local e = self.byKey[self.value]
		return e and listPublic(e) or self.value
	end
	function option:GetSelected() return listSelectedKeys(self) end
	function option:GetItems()
		local out = {}
		for _, e in ipairs(self.entries) do out[#out + 1] = e.key end
		return out
	end
	function option:HasValue(v) return listFind(self, v) ~= nil end
	function option:IsSelected(v)
		local e = listFind(self, v)
		return e ~= nil and self.selected[e.key] == true
	end
	function option:Select(v, silent)
		if self.destroyed then return end
		if not self.multi then return self:SetValue(v, silent) end
		local e = listFind(self, v)
		if not e then
			self:AddValue(v)
			e = listFind(self, v)
		end
		if not e or self.selected[e.key] then return end
		local sel = {}
		for k in pairs(self.selected) do sel[k] = true end
		sel[e.key] = true
		listCommit(self, sel, silent, e.key, true, false)
	end
	function option:Deselect(v, silent)
		if self.destroyed then return end
		local e = listFind(self, v)
		if not e or not self.selected[e.key] then return end
		local sel = {}
		for k in pairs(self.selected) do
			if k ~= e.key then sel[k] = true end
		end
		listCommit(self, sel, silent, e.key, false, true)
	end
	function option:Toggle(v, silent)
		if self:IsSelected(v) then self:Deselect(v, silent) else self:Select(v, silent) end
	end
	function option:SelectAll(silent)
		if self.destroyed or not self.multi then return end
		local sel = {}
		for _, e in ipairs(self.entries) do
			if not e.disabled or self.selected[e.key] then sel[e.key] = true end
		end
		listCommit(self, sel, silent, nil, true, false)
	end
	function option:ClearSelection(silent)
		if self.destroyed then return end
		listCommit(self, {}, silent, nil, false, not self.multi)
	end
	function option:SetItemDisabled(v, state)
		local e = listFind(self, v)
		if not e then return end
		e.disabled = state and true or false
		if self._ui then self._ui.itemState(e) end
	end
	--cập nhật một mục: props = {name, value, icon, description, disabled, color} (icon / description / color = false để xoá)
	function option:UpdateValue(v, props)
		if self.destroyed or type(props) ~= "table" then return end
		local e = listFind(self, v)
		if not e then return end
		local name = props.name or props.Name or props.text or props.Text or props.label or props.Label
		if name ~= nil then e.name = tostring(name) end
		if props.value ~= nil then e.raw = props.value end
		if props.icon ~= nil then e.icon = props.icon ~= false and props.icon or nil end
		local desc = props.description
		if desc == nil then desc = props.desc end
		if desc ~= nil then e.desc = (desc ~= false and tostring(desc) ~= "") and tostring(desc) or nil end
		if props.disabled ~= nil then e.disabled = props.disabled == true end
		if props.color ~= nil then e.color = typeof(props.color) == "Color3" and props.color or nil end
		listReorder(self)
		if self._ui then self._ui.update(e) end
	end
	function option:SetItemText(v, text) self:UpdateValue(v, {name = text}) end
	function option:SetItemIcon(v, icon)
		if icon == nil then icon = false end
		self:UpdateValue(v, {icon = icon})
	end
	function option:SetItemDescription(v, desc)
		if desc == nil then desc = false end
		self:UpdateValue(v, {description = desc})
	end
	function option:GetEntries()
		local out = {}
		for i, e in ipairs(self.entries) do
			out[i] = {key = e.key, name = e.name, value = e.raw, icon = e.icon, description = e.desc, disabled = e.disabled, color = e.color,
				selected = self.selected[e.key] == true}
		end
		return out
	end
	function option:GetCount() return #self.entries end
	function option:IsOpen() return self.open == true end
	function option:IsVisible() return self.visible ~= false end
	--gọi lại callback + listener với lựa chọn hiện tại
	function option:Fire()
		if self.destroyed then return end
		listEmit(self, nil, nil)
	end
	function option:OnOpen(fn) return addEvent(self, "open", fn) end
	function option:OnClose(fn) return addEvent(self, "close", fn) end
	function option:SetNullable(state)
		self.nullable = state and true or false
		if self._ui then self._ui.field() end
	end
	function option:SetSort(state)
		self.sort = state and true or false
		listReorder(self)
		if self._ui then self._ui.order() end
	end
	function option:SetMaxVisible(n)
		self.maxVisible = tonumber(n)
		if self._ui then self._ui.resize() end
	end
	function option:SetCloseOnSelect(state) self.closeOnSelect = state end
	function option:SetActions(state)
		self.actions = state
		if self._ui then self._ui.resize() end
	end
	function option:SetEmptyText(text)
		self.emptyText = text
		if self._ui then self._ui.resize() end
	end
	function option:SetSearchPlaceholder(text)
		self.searchPlaceholder = text
		if self._ui then self._ui.search() end
	end
	function option:SetPlaceholder(text)
		self.placeholder = text
		if self._ui then self._ui.field() end
	end
	function option:SetSearch(state)
		self.search = state
		if self._ui then self._ui.resize() end
	end
	function option:SetText(text)
		self.text = tostring(text)
		if self._ui then self._ui.text() end
	end
	function option:GetText() return self.text end
	function option:SetIcon(icon)
		self.icon = icon
		if self._ui then self._ui.icon() end
	end
	function option:SetTooltip(text) self.tooltip = text end
	function option:SetCallback(fn)
		if typeof(fn) == "function" then self.callback = fn end
	end
	function option:SetDisabled(state)
		if self.destroyed then return end
		self.disabled = state and true or false
		if self._ui then self._ui.disabled(self.disabled) end
	end
	function option:IsDisabled() return self.disabled == true end
	function option:SetVisible(state)
		if self.destroyed then return end
		self.visible = state ~= false
		if self._ui then self._ui.visible() end
	end
	function option:Open() end
	function option:Close() end
	function option:Destroy()
		if self.destroyed then return end
		self.destroyed = true
		library.flags[self.flag] = nil
		if self._ui then self._ui.destroy() end
	end
	function option:OnChanged(fn) return addListener(self, fn) end
	setmetatable(option, {__newindex = function(t, i, v)
		if i == "Text" then
			option:SetText(v)
		else
			rawset(t, i, v)
		end
	end})
end

--============================== LIST: GIAO DIỆN ==============================
--Thiết kế "Split Pill": ô chọn là MỘT viên thuốc kính lõm chia làm hai nửa - bên trái là icon + tên danh sách,
--bên phải là viên thuốc nhỏ chứa giá trị đang chọn (đóng: kính nhạt, mở: ĐẢO MÀU thành khối màu nhấn đặc kèm mũi tên lật lên).
--Chọn nhiều: giá trị tự gộp "A, B  +2" cho vừa chỗ (không còn chip).
--Popup kiểu Spotlight: tiêu đề mảnh + số lượng, ô tìm kiếm không khung chỉ có một đường kẻ sáng lên khi gõ,
--mỗi dòng là một "viên" bo tròn: chọn một -> dòng đặc màu nhấn chữ đảo màu; chọn nhiều -> dòng nhuộm màu nhấn + vòng tròn tích.
--Mép trên / dưới danh sách mờ dần khi còn nội dung cuộn, chân popup là hai nút chữ (Chọn tất cả | Bỏ chọn).
--Phím điều hướng cho popup đang mở (Lên / Xuống / Enter / Esc) - một kết nối dùng chung
local listKeys = {}
local function ensureListKeys()
	if listKeys.hooked then return end
	listKeys.hooked = true
	bind(inputService.InputBegan, function(input)
		local a = listKeys.active
		if a and input.UserInputType == Enum.UserInputType.Keyboard then
			a.key(input.KeyCode)
		end
	end)
end

local function createList(option, parent, holder)
	local SEARCH_MIN = 7
	local BUILD_NOW, BUILD_CHUNK = 60, 40 --danh sách lớn: dựng dần để không giật
	local buildToken, cursorKey = 0, nil
	local NK = NumberSequenceKeypoint.new
	local multi = option.multi == true
	local disabled = option.disabled == true or option.Disabled == true
	option.disabled = disabled
	option.visible = option.visible ~= false and option.Visible ~= false
	local FIELD = library._pick(46, 42, 40) --chiều cao ô chọn
	local CAP_H = FIELD - 10 --chiều cao viên thuốc giá trị
	local ROW = ITEM_H + 4 --chiều cao một dòng trong popup
	local HEAD_H = option.header == false and 0 or 30
	local SEARCH_H = 40
	local FOOT_H = 42
	local BODY_BG = theme.Header:Lerp(Color3.new(1, 1, 1), 0.02)
	local hoverV, openV, disV = 0, 0, 0
	local built, hasValue = false, false
	local clearShown = false
	local valW = 76
	local paint, resizePopup, ensureBuilt, updateFades

	local function pill(obj)
		return library:Create("UICorner", {CornerRadius = UDim.new(0.5, 0), Parent = obj})
	end
	local function textW(s, size, font)
		return math.ceil(textService:GetTextSize(s, size, font, Vector2.new(9e9, 9e9)).X)
	end

	--============ ô chọn: viên thuốc kính lõm ============
	local main = library:Create("TextButton", {
		Name = "List",
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, FIELD),
		BackgroundTransparency = 1,
		Visible = option.visible,
		Parent = parent.content
	})
	option.Instance = main
	local shell = library:Create("Frame", {
		Name = "Shell",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 0.94,
		Parent = main
	})
	pill(shell)
	local line = stroke(shell, theme.Fill, 1, 0.9)
	if not library.lite then
		local shade = library:Create("Frame", {
			Name = "Shade",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = Color3.new(0, 0, 0),
			Parent = shell
		})
		pill(shade)
		library:Create("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({NK(0, 0.5), NK(0.55, 0.9), NK(1, 1)}),
			Parent = shade
		})
	end

	--icon (mặc định có icon danh sách; icon = false để tắt)
	local icon, shift = nil, 0
	local function buildIcon()
		if icon then
			icon.holder:Destroy()
			icon = nil
		end
		local name = option.icon
		if name == nil then
			name = {multi and "lucide:list-checks" or "lucide:list"}
		end
		if name ~= false then
			icon = createIcon(shell, name, 16, theme.SubText)
		end
		if icon then
			icon.holder.AnchorPoint = Vector2.new(0, 0.5)
			icon.holder.Position = UDim2.new(0, 14, 0.5, 0)
		end
		shift = icon and 26 or 0
	end
	buildIcon()

	local caption = library:Create("TextLabel", {
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 13,
		TextColor3 = theme.Dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = shell
	})

	--nửa phải: viên thuốc giá trị
	local cap = library:Create("Frame", {
		Name = "Value",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -5, 0.5, 0),
		Size = UDim2.new(0, valW, 0, CAP_H),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 0.9,
		Parent = shell
	})
	pill(cap)
	local capLine = stroke(cap, theme.Fill, 1, 0.92)
	local listvalue = library:Create("TextLabel", {
		Position = UDim2.new(0, 12, 0, 0),
		Size = UDim2.new(1, -44, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		TextSize = 12,
		Font = Enum.Font.GothamSemibold,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = cap
	})
	local chevron = createChevron(cap, 12, theme.SubText)
	chevron.holder.Position = UDim2.new(1, -17, 0.5, 0)

	--nút xoá lựa chọn (chọn nhiều, hoặc nullable): nút tròn nhỏ bên trái viên thuốc giá trị
	local clearBtn = library:Create("TextButton", {
		Name = "Clear",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -(5 + valW + 6), 0.5, 0),
		Size = UDim2.new(0, 20, 0, 20),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 1,
		Visible = false,
		Parent = shell
	})
	pill(clearBtn)
	local clearGlyph = glyph(clearBtn, {"lucide:x"}, "x", 10, theme.SubText)
	local clearHover = false

	local function layoutField()
		local left = 14 + shift
		local right = 5 + valW + 10 + (clearShown and 26 or 0)
		caption.Position = UDim2.new(0, left, 0, 0)
		caption.Size = UDim2.new(1, -(left + right), 1, 0)
		cap.Size = UDim2.new(0, valW, 0, CAP_H)
		clearBtn.Position = UDim2.new(1, -(5 + valW + 6), 0.5, 0)
	end

	--============ popup ============
	local wrapper, body, scale = createPopup(WIDTH - 16, 100)
	do
		--bo tròn hơn, viền mảnh sáng ở trên và tối dần xuống dưới
		local bodyCorner = body:FindFirstChildOfClass("UICorner")
		if bodyCorner then bodyCorner.CornerRadius = UDim.new(0, 16) end
		local bodyStroke = body:FindFirstChildOfClass("UIStroke")
		if bodyStroke then
			bodyStroke.Transparency = 0
			library:Create("UIGradient", {
				Rotation = 90,
				Transparency = NumberSequence.new({NK(0, 0.7), NK(1, 0.92)}),
				Parent = bodyStroke
			})
		end
		body.BackgroundColor3 = BODY_BG
		--vệt sáng rất nhẹ ở mép trên popup
		local sheen = library:Create("Frame", {
			Name = "Sheen",
			Size = UDim2.new(1, 0, 0, 64),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Parent = body
		})
		library:Create("UICorner", {CornerRadius = UDim.new(0, 16), Parent = sheen})
		library:Create("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({NK(0, 0.95), NK(1, 1)}),
			Parent = sheen
		})
	end

	--tiêu đề popup: chấm màu nhấn + tên danh sách ... số lượng
	local headerBox = library:Create("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, HEAD_H),
		BackgroundTransparency = 1,
		Visible = HEAD_H > 0,
		Parent = body
	})
	local headDot = library:Create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 16, 0.5, 1),
		Size = UDim2.new(0, 5, 0, 5),
		BackgroundColor3 = theme.Accent,
		Parent = headerBox
	})
	pill(headDot)
	local headTitle = library:Create("TextLabel", {
		Position = UDim2.new(0, 28, 0, 1),
		Size = UDim2.new(1, -80, 1, 0),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 11,
		Font = Enum.Font.GothamBold,
		TextColor3 = theme.Dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = headerBox
	})
	local countText = library:Create("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 1),
		Size = UDim2.new(0, 40, 1, 0),
		BackgroundTransparency = 1,
		TextSize = 11,
		Font = Enum.Font.Code,
		TextColor3 = theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = headerBox
	})
	library:Create("Frame", {
		Position = UDim2.new(0, 12, 1, -1),
		Size = UDim2.new(1, -24, 0, 1),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 0.93,
		Parent = headerBox
	})

	local function selectedNames()
		local names = {}
		for _, e in ipairs(option.entries) do
			if option.selected[e.key] then names[#names + 1] = e.name end
		end
		return names
	end

	--chọn nhiều: gộp tên cho vừa chỗ, thiếu chỗ thì "A, B  +2"
	local function fitNames(names, avail)
		local font = Enum.Font.GothamSemibold
		if textW(table.concat(names, ", "), 12, font) <= avail then
			return table.concat(names, ", ")
		end
		local out = ""
		for i, name in ipairs(names) do
			local cand = out == "" and name or (out .. ", " .. name)
			local left = #names - i
			local tail = left > 0 and ("  +" .. left) or ""
			if textW(cand .. tail, 12, font) > avail then
				if out == "" then
					local more = #names - 1
					return more > 0 and (name .. "  +" .. more) or name
				end
				return out .. "  +" .. (#names - i + 1)
			end
			out = cand
		end
		return out
	end

	local function rowWidth()
		local w = main.AbsoluteSize.X / math.max(library.uiScale, 0.01)
		if w <= 0 then w = WIDTH - 16 end
		return w
	end

	local function refreshField()
		local names = selectedNames()
		local count = #names
		hasValue = count > 0
		clearShown = (multi or option.nullable == true) and count > 0 and not disabled
		clearBtn.Visible = clearShown
		local maxCap = math.max(84, math.floor(rowWidth() * 0.58))
		local text
		if not hasValue then
			text = tostring(option.placeholder or "Chọn...")
		elseif multi then
			text = fitNames(names, maxCap - 44)
		else
			text = names[1]
		end
		listvalue.Text = text
		valW = math.clamp(textW(text, 12, Enum.Font.GothamSemibold) + 46, 76, maxCap)
		layoutField()
		--số lượng ở tiêu đề popup
		local label = multi and (count .. "/" .. #option.entries) or tostring(#option.entries)
		countText.Text = label
		local cw = textW(label, 11, Enum.Font.Code) + 4
		countText.Size = UDim2.new(0, cw, 1, 0)
		headTitle.Size = UDim2.new(1, -(28 + cw + 24), 1, 0)
		paint()
	end

	paint = function()
		local dis = disV
		local act = c01(math.max(hoverV, openV))
		local o = c01(openV)
		shell.BackgroundTransparency = fade(c01(mix(mix(0.94, 0.9, hoverV), 0.92, o)), dis)
		line.Color = theme.Fill:Lerp(theme.Accent, o * 0.8)
		line.Transparency = fade(c01(mix(mix(0.9, 0.76, hoverV), 0.4, o)), dis)
		paintIcon(icon, theme.SubText:Lerp(theme.Text, act))
		setIconTransparency(icon, 0.55 * dis)
		caption.TextColor3 = theme.Dim:Lerp(theme.Text, act)
		caption.TextTransparency = 0.55 * dis
		--viên thuốc giá trị: mở -> đặc màu nhấn, chữ + mũi tên đảo màu
		cap.BackgroundColor3 = theme.Fill:Lerp(theme.Accent, o)
		cap.BackgroundTransparency = fade(c01(mix(mix(0.9, 0.84, hoverV), 0.02, o)), dis)
		capLine.Transparency = fade(c01(mix(0.92, 1, o)), dis)
		listvalue.TextColor3 = (hasValue and theme.Text or theme.Muted):Lerp(theme.OnAccent, o)
		listvalue.TextTransparency = 0.55 * dis
		chevron.holder.Rotation = 180 * openV
		paintChevron(chevron, theme.SubText:Lerp(theme.Text, hoverV):Lerp(theme.OnAccent, o))
		clearBtn.BackgroundTransparency = clearHover and 0.88 or 1
		clearGlyph.paint(clearHover and theme.Text or theme.SubText)
		headDot.BackgroundColor3 = theme.Accent
	end
	local hoverM = motor(0, function(v) hoverV = v; paint() end, 22, 1)
	local openM = motor(0, function(v) openV = v; paint() end, 20, 0.9)
	local disM = motor(disabled and 1 or 0, function(v) disV = v; paint() end, 20, 1)

	--viên thuốc giá trị phải tính lại khi ô đổi độ rộng
	local lastW = 0
	main:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local w = main.AbsoluteSize.X
		if math.abs(w - lastW) > 1 then
			lastW = w
			refreshField()
		end
	end)

	--ô tìm kiếm: không khung, chỉ có đường kẻ chân; đường sáng màu nhấn loe ra từ giữa khi gõ
	local searchHolder = library:Create("Frame", {
		Position = UDim2.new(0, 0, 0, HEAD_H),
		Size = UDim2.new(1, 0, 0, SEARCH_H),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = body
	})
	local searchIcon = createIcon(searchHolder, {"lucide:search"}, 15, theme.SubText)
	local searchX = 16
	if searchIcon then
		searchIcon.holder.AnchorPoint = Vector2.new(0, 0.5)
		searchIcon.holder.Position = UDim2.new(0, 16, 0.5, 0)
		searchX = 40
	end
	local searchBox = library:Create("TextBox", {
		Position = UDim2.new(0, searchX, 0, 0),
		Size = UDim2.new(1, -(searchX + 40), 1, 0),
		BackgroundTransparency = 1,
		PlaceholderText = tostring(option.searchPlaceholder or "Tìm kiếm..."),
		PlaceholderColor3 = theme.Muted,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		Parent = searchHolder
	})
	local searchClear = library:Create("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.new(0, 22, 0, 22),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = searchHolder
	})
	local searchClearGlyph = glyph(searchClear, {"lucide:x"}, "x", 11, theme.SubText)
	searchClear.Activated:Connect(function()
		searchBox.Text = ""
	end)
	onTheme(function() searchClearGlyph.paint(theme.SubText) end)
	library:Create("Frame", {
		Position = UDim2.new(0, 12, 1, -1),
		Size = UDim2.new(1, -24, 0, 1),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 0.93,
		Parent = searchHolder
	})
	local underline = library:Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 0),
		Size = UDim2.new(0, 0, 0, 2),
		BackgroundColor3 = theme.Accent,
		Parent = searchHolder
	})
	library:Create("UIGradient", {
		Transparency = NumberSequence.new({NK(0, 1), NK(0.5, 0), NK(1, 1)}),
		Parent = underline
	})
	searchBox.Focused:Connect(function()
		underline.BackgroundColor3 = theme.Accent
		tween(underline, 0.3, {Size = UDim2.new(1, 0, 0, 2)})
	end)
	searchBox.FocusLost:Connect(function()
		tween(underline, 0.25, {Size = UDim2.new(0, 0, 0, 2)})
	end)

	local content = library:Create("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		ScrollBarThickness = library._pick(4, 3, 3),
		ScrollBarImageColor3 = theme.Accent,
		ScrollBarImageTransparency = 0.6,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		Parent = body
	})
	padding(content, 6, 6, 6, 6)
	onTheme(function() content.ScrollBarImageColor3 = theme.Accent end)
	local layout = library:Create("UIListLayout", {
		Padding = UDim.new(0, 2),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = content
	})

	--mép trên / dưới danh sách mờ dần khi còn nội dung cuộn
	local FADE_H = 18
	local fadeTop = library:Create("Frame", {
		ZIndex = 5,
		Size = UDim2.new(1, 0, 0, FADE_H),
		BackgroundColor3 = BODY_BG,
		Visible = false,
		Parent = body
	})
	library:Create("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({NK(0, 0), NK(1, 1)}),
		Parent = fadeTop
	})
	local fadeBot = library:Create("Frame", {
		ZIndex = 5,
		Size = UDim2.new(1, 0, 0, FADE_H),
		BackgroundColor3 = BODY_BG,
		Visible = false,
		Parent = body
	})
	library:Create("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({NK(0, 1), NK(1, 0)}),
		Parent = fadeBot
	})
	updateFades = function()
		local viewH = content.Size.Y.Offset
		local canvasH = content.CanvasSize.Y.Offset
		local y = content.CanvasPosition.Y
		local overflow = content.Visible and canvasH > viewH + 2
		local top = content.Position.Y.Offset
		fadeTop.Visible = overflow and y > 2
		fadeBot.Visible = overflow and (y + viewH < canvasH - 2)
		fadeTop.Position = UDim2.new(0, 0, 0, top)
		fadeBot.Position = UDim2.new(0, 0, 0, top + viewH - FADE_H)
	end
	content:GetPropertyChangedSignal("CanvasPosition"):Connect(updateFades)

	local emptyLabel = library:Create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 48),
		BackgroundTransparency = 1,
		Text = tostring(option.emptyText or "Không có kết quả"),
		TextSize = 12,
		TextColor3 = theme.Muted,
		Visible = false,
		Parent = body
	})
	onTheme(function()
		emptyLabel.TextColor3 = theme.Muted
		searchBox.PlaceholderColor3 = theme.Muted
	end)

	--chân popup: Chọn tất cả | Bỏ chọn (chọn nhiều) - hai nút chữ, không khung
	local footer = library:Create("Frame", {
		Size = UDim2.new(1, 0, 0, FOOT_H),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = body
	})
	library:Create("Frame", {
		Position = UDim2.new(0, 12, 0, 0),
		Size = UDim2.new(1, -24, 0, 1),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 0.93,
		Parent = footer
	})
	local function footerButton(label, scaleX, offsetX, primary, onClick)
		local b = library:Create("TextButton", {
			Position = UDim2.new(scaleX, offsetX, 0, 6),
			Size = UDim2.new(0.5, -12, 1, -12),
			BackgroundColor3 = theme.Fill,
			BackgroundTransparency = 1,
			Text = label,
			TextSize = 12,
			Font = Enum.Font.GothamSemibold,
			TextColor3 = primary and theme.Text or theme.SubText,
			Parent = footer
		})
		corner(b, 10)
		b.InputBegan:Connect(function(input)
			if input.UserInputType == moveInput then
				tween(b, 0.12, {BackgroundTransparency = 0.92, TextColor3 = theme.Text})
			end
		end)
		b.InputEnded:Connect(function(input)
			if input.UserInputType == moveInput then
				tween(b, 0.12, {BackgroundTransparency = 1, TextColor3 = primary and theme.Text or theme.SubText})
			end
		end)
		b.Activated:Connect(onClick)
		return b
	end
	footerButton(tostring(option.selectAllText or "Chọn tất cả"), 0, 8, true, function()
		if not disabled then option:SelectAll() end
	end)
	footerButton(tostring(option.clearText or "Bỏ chọn"), 0.5, 4, false, function()
		if not disabled then option:ClearSelection() end
	end)

	--kích thước popup
	local function searchVisible()
		if option.search == true then return true end
		if option.search == false then return false end
		return #option.entries > SEARCH_MIN
	end

	resizePopup = function()
		local hh = HEAD_H
		local sh = searchVisible() and SEARCH_H or 0
		local fh = (multi and option.actions ~= false and #option.entries > 1) and FOOT_H or 0
		local maxRows = math.max(3, math.min(math.max(3, tonumber(option.maxVisible) or 5), math.floor((screenSize().Y * 0.5) / (ROW + 2))))
		local px = maxRows * (ROW + 2)
		local total, n = 0, 0
		for _, item in next, option.items do
			if item.button.Visible then
				n = n + 1
				total = total + item.h + 2
			end
		end
		local lh = n == 0 and 48 or (math.min(total, px) + 10)
		searchHolder.Visible = sh > 0
		searchHolder.Position = UDim2.new(0, 0, 0, hh)
		footer.Visible = fh > 0
		content.Visible = n > 0
		content.Position = UDim2.new(0, 0, 0, hh + sh)
		content.Size = UDim2.new(1, 0, 0, lh)
		emptyLabel.Visible = n == 0
		emptyLabel.Text = tostring(#option.entries == 0 and (option.emptyListText or "Danh sách trống") or (option.emptyText or "Không có kết quả"))
		emptyLabel.Position = UDim2.new(0, 0, 0, hh + sh)
		footer.Position = UDim2.new(0, 0, 0, hh + sh + lh)
		wrapper.Size = UDim2.new(0, wrapper.Size.X.Offset, 0, hh + sh + lh + fh)
		content.CanvasSize = UDim2.new(0, 0, 0, total + 10) --= các dòng + khoảng cách + UIPadding, đơn vị gốc nên không lệch khi UIScale ~= 1
		updateFades()
		if option.open then
			local x, y = popupPosition(main, wrapper.Size.X.Offset, hh + sh + lh + fh, 0)
			wrapper.Position = UDim2.fromOffset(x, y)
		end
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		if built then resizePopup() end
	end)

	--============ các dòng ============
	local function paintItem(item, instant)
		local e = item.entry
		local selected = option.selected[e.key] == true
		local dim = e.disabled and 0.55 or 0
		local lit = (item.hover or item.cursor) and not e.disabled
		local solid = selected and not multi --chọn một: dòng đặc màu nhấn, chữ đảo màu
		local function set(obj, props)
			if instant then
				for k, v in pairs(props) do obj[k] = v end
			else
				tween(obj, 0.16, props)
			end
		end
		item.selGrad.Color = accentSeq()
		set(item.hl, {BackgroundTransparency = (lit and not solid) and 0.9 or 1})
		local st = 1
		if selected then
			if multi then
				st = lit and 0.8 or 0.87
			else
				st = lit and 0.06 or 0
			end
		end
		set(item.sel, {BackgroundTransparency = st})

		item.text.Font = selected and Enum.Font.GothamSemibold or Enum.Font.GothamMedium
		local tcol = solid and theme.OnAccent or (selected and theme.Text or theme.Dim:Lerp(theme.Text, lit and 0.75 or 0))
		set(item.text, {TextColor3 = tcol, TextTransparency = dim})
		if item.desc then
			set(item.desc, {
				TextColor3 = solid and theme.OnAccent or theme.SubText,
				TextTransparency = math.max(dim, solid and 0.35 or 0),
			})
		end
		if item.lead then
			paintIcon(item.lead, solid and theme.OnAccent or (selected and theme.Text or theme.SubText))
			for _, layer in ipairs(item.lead.layers) do set(layer, {ImageTransparency = dim}) end
		end
		if multi then
			item.boxStroke.Color = selected and theme.Accent or theme.Fill
			set(item.boxStroke, {Transparency = selected and 0 or 0.7})
			item.box.BackgroundColor3 = theme.Accent
			set(item.box, {BackgroundTransparency = selected and 0 or 1})
			item.tick.paint(theme.OnAccent)
			item.tick.fade(selected and 0 or 1)
		elseif item.markGlyph then
			item.markGlyph.paint(theme.OnAccent)
			item.markGlyph.fade(selected and 0 or 1)
		end
	end

	local function onPick(e)
		if disabled or e.disabled then return end
		if multi then
			option:Toggle(e.key)
		else
			if option.nullable == true and option.selected[e.key] then
				option:SetValue("")
			else
				option:SetValue(e.key)
			end
			if option.closeOnSelect ~= false then option:Close() end
		end
		if multi and option.closeOnSelect == true then option:Close() end
	end

	local function matches(e, q)
		if q == "" then return true end
		return string.find(string.lower(e.name), q, 1, true) ~= nil
			or (e.desc ~= nil and string.find(string.lower(e.desc), q, 1, true) ~= nil)
	end

	local function buildRow(e)
		if option.items[e.key] then return end
		local hasDesc = e.desc ~= nil
		local h = ROW + (hasDesc and 14 or 0)
		local btn = library:Create("TextButton", {
			Name = "Item",
			LayoutOrder = e.order or 0,
			Size = UDim2.new(1, 0, 0, h),
			BackgroundTransparency = 1,
			Parent = content
		})
		corner(btn, 10)
		local item = {entry = e, button = btn, h = h, hover = false, cursor = false, nudge = {}}
		local function nudge(obj)
			item.nudge[#item.nudge + 1] = {obj = obj, base = obj.Position}
		end
		btn.Visible = matches(e, string.lower(searchBox.Text))

		--lớp rê chuột + lớp "đã chọn" (màu nhấn chuyển sắc)
		item.hl = library:Create("Frame", {
			Name = "Hover",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = theme.Fill,
			BackgroundTransparency = 1,
			Parent = btn
		})
		corner(item.hl, 10)
		item.sel = library:Create("Frame", {
			Name = "Selected",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
			Parent = btn
		})
		corner(item.sel, 10)
		item.selGrad = library:Create("UIGradient", {Color = accentSeq(), Parent = item.sel})

		local x = 14
		if e.color then
			local dot = library:Create("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, x, 0.5, 0),
				Size = UDim2.new(0, 12, 0, 12),
				BackgroundColor3 = e.color,
				Parent = btn
			})
			corner(dot, 6)
			stroke(dot, theme.Fill, 1, 0.7)
			nudge(dot)
			x = x + 22
		elseif e.icon then
			item.lead = createIcon(btn, e.icon, 16, theme.SubText)
			if item.lead then
				item.lead.holder.AnchorPoint = Vector2.new(0, 0.5)
				item.lead.holder.Position = UDim2.new(0, x, 0.5, 0)
				nudge(item.lead.holder)
				x = x + 26
			end
		end
		local trail = 40
		item.text = library:Create("TextLabel", {
			Position = UDim2.new(0, x, 0, hasDesc and 7 or 0),
			Size = UDim2.new(1, -(x + trail), 0, hasDesc and 18 or h),
			BackgroundTransparency = 1,
			Text = e.name,
			TextSize = 13,
			TextColor3 = theme.Dim,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = btn
		})
		nudge(item.text)
		if hasDesc then
			item.desc = library:Create("TextLabel", {
				Position = UDim2.new(0, x, 0, 25),
				Size = UDim2.new(1, -(x + trail), 0, 14),
				BackgroundTransparency = 1,
				Text = e.desc,
				TextSize = 11,
				TextColor3 = theme.SubText,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Parent = btn
			})
			nudge(item.desc)
		end

		if multi then
			--vòng tròn tích: rỗng khi chưa chọn, đặc màu nhấn + dấu ✓ khi chọn
			item.box = library:Create("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.new(0, 18, 0, 18),
				BackgroundColor3 = theme.Accent,
				BackgroundTransparency = 1,
				Parent = btn
			})
			pill(item.box)
			item.boxStroke = stroke(item.box, theme.Fill, 1, 0.7)
			item.tick = glyph(item.box, {"lucide:check"}, "check", 12, theme.OnAccent)
			item.tick.fade(1)
		else
			--chọn một: chỉ có dấu ✓ đảo màu ở cuối dòng đặc
			item.mark = library:Create("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.new(0, 16, 0, 16),
				BackgroundTransparency = 1,
				Parent = btn
			})
			item.markGlyph = glyph(item.mark, {"lucide:check"}, "check", 14, theme.OnAccent)
			item.markGlyph.fade(1)
		end

		btn.InputBegan:Connect(function(input)
			if input.UserInputType == moveInput or input.UserInputType == touchInput then
				item.hover = true
				paintItem(item)
			end
		end)
		btn.InputEnded:Connect(function(input)
			if input.UserInputType == moveInput or input.UserInputType == touchInput then
				item.hover = false
				paintItem(item)
			end
		end)
		btn.Activated:Connect(function()
			onPick(e)
		end)

		option.items[e.key] = item
		paintItem(item, true)
	end

	local function applyOrder()
		for _, item in next, option.items do
			item.button.LayoutOrder = item.entry.order or 0
		end
	end

	local function sortedEntries()
		local list = {}
		for i, e in ipairs(option.entries) do list[i] = e end
		table.sort(list, function(x, y) return (x.order or 0) < (y.order or 0) end)
		return list
	end

	ensureBuilt = function()
		if built then return end
		built = true
		local list = sortedEntries()
		local limit = BUILD_NOW
		for i, e in ipairs(list) do
			if option.selected[e.key] then
				limit = math.max(limit, i + 12) --luôn dựng sẵn tới mục đang chọn
				break
			end
		end
		local pending = {}
		for i, e in ipairs(list) do
			if i <= limit then buildRow(e) else pending[#pending + 1] = e end
		end
		applyOrder()
		if #pending > 0 then
			buildToken = buildToken + 1
			local token = buildToken
			task.spawn(function()
				local n = 0
				for _, e in ipairs(pending) do
					if token ~= buildToken or option.destroyed then return end
					if option.byKey[e.key] == e then
						buildRow(e)
						n = n + 1
						if n % BUILD_CHUNK == 0 then
							applyOrder()
							resizePopup()
							task.wait()
						end
					end
				end
				if token == buildToken and not option.destroyed then
					applyOrder()
					resizePopup()
				end
			end)
		end
	end

	local function clearRows()
		buildToken = buildToken + 1
		for _, item in next, option.items do
			item.button:Destroy()
		end
		option.items = {}
		cursorKey = nil
	end

	local function setCursor(key)
		local old = cursorKey and option.items[cursorKey]
		cursorKey = key
		if old then
			old.cursor = false
			paintItem(old)
		end
		local new = key and option.items[key]
		if new then
			new.cursor = true
			paintItem(new)
		end
	end

	local function applyFilter()
		local q = string.lower(searchBox.Text)
		searchClear.Visible = q ~= ""
		for _, item in next, option.items do
			item.button.Visible = matches(item.entry, q)
		end
		setCursor(nil)
		resizePopup()
	end
	searchBox:GetPropertyChangedSignal("Text"):Connect(applyFilter)
	local function visibleSorted()
		local list = {}
		for _, item in next, option.items do
			if item.button.Visible then list[#list + 1] = item end
		end
		table.sort(list, function(x, y) return (x.entry.order or 0) < (y.entry.order or 0) end)
		return list
	end

	searchBox.FocusLost:Connect(function(enter)
		if not enter or disabled then return end
		local cur = cursorKey and option.items[cursorKey]
		if cur and cur.button.Visible and not cur.entry.disabled then
			onPick(cur.entry)
			return
		end
		if searchBox.Text == "" then return end
		for _, item in ipairs(visibleSorted()) do
			if not item.entry.disabled then
				onPick(item.entry)
				break
			end
		end
	end)

	local function moveCursor(dir)
		local list = visibleSorted()
		local usable = {}
		for _, it in ipairs(list) do
			if not it.entry.disabled then usable[#usable + 1] = it end
		end
		local n = #usable
		if n == 0 then return end
		local idx
		for i, it in ipairs(usable) do
			if it.entry.key == cursorKey then
				idx = i
				break
			end
		end
		if idx then idx = (idx - 1 + dir) % n + 1 else idx = dir > 0 and 1 or n end
		local target = usable[idx]
		setCursor(target.entry.key)
		local y = 6
		for _, it in ipairs(list) do
			if it == target then break end
			y = y + it.h + 2
		end
		local top, viewH = content.CanvasPosition.Y, content.Size.Y.Offset
		if y - 6 < top then
			content.CanvasPosition = Vector2.new(0, math.max(0, y - 6))
		elseif y + target.h + 6 > top + viewH then
			content.CanvasPosition = Vector2.new(0, y + target.h + 6 - viewH)
		end
	end

	local function onKey(code)
		if code == Enum.KeyCode.Down then
			moveCursor(1)
		elseif code == Enum.KeyCode.Up then
			moveCursor(-1)
		elseif code == Enum.KeyCode.Escape then
			option:Close()
		elseif (code == Enum.KeyCode.Return or code == Enum.KeyCode.KeypadEnter) and not searchBox:IsFocused() then
			local cur = cursorKey and option.items[cursorKey]
			if cur and not cur.entry.disabled then onPick(cur.entry) end
		end
	end

	--các dòng đầu nổi lên + hiện dần theo thứ tự khi mở popup
	local function playEntrance()
		local list = visibleSorted()
		for i = 1, math.min(#list, 10) do
			local item = list[i]
			local dim = item.entry.disabled and 0.55 or 0
			item.text.TextTransparency = 1
			if item.desc then item.desc.TextTransparency = 1 end
			for _, n in ipairs(item.nudge) do
				n.obj.Position = n.base + UDim2.new(0, 0, 0, 8)
			end
			task.delay((i - 1) * 0.024, function()
				if option.destroyed or not item.button.Parent then return end
				local solid = option.selected[item.entry.key] == true and not multi
				tween(item.text, 0.32, {TextTransparency = dim})
				if item.desc then tween(item.desc, 0.32, {TextTransparency = math.max(dim, solid and 0.35 or 0)}) end
				for _, n in ipairs(item.nudge) do
					tween(n.obj, 0.36, {Position = n.base})
				end
			end)
		end
	end

	setupPopup(option, main, wrapper, scale, function()
		ensureBuilt()
		if searchBox.Text ~= "" then searchBox.Text = "" end
		for _, item in next, option.items do item.button.Visible = true end
		searchClear.Visible = false
		resizePopup()
		local w = main.AbsoluteSize.X / library.uiScale
		wrapper.Size = UDim2.new(0, w, 0, wrapper.Size.Y.Offset)
		--cuộn tới mục đang chọn (tính theo thứ tự đã sắp xếp)
		local y, target = 0, nil
		for _, e in ipairs(sortedEntries()) do
			if option.selected[e.key] and not target then target = y end
			y = y + ROW + (e.desc and 14 or 0) + 2
		end
		content.CanvasPosition = Vector2.new(0, target and math.max(0, target - (ROW + 2)) or 0)
		updateFades()
		playEntrance()
		return w, wrapper.Size.Y.Offset, 0
	end, function(open)
		openM:Goal(open and 1 or 0)
		if open then
			setCursor(nil)
			ensureListKeys()
			listKeys.active = {option = option, key = onKey}
			if searchVisible() and not TOUCH then
				task.defer(function()
					if option.open and searchBox.Parent then searchBox:CaptureFocus() end
				end)
			end
		else
			if listKeys.active and listKeys.active.option == option then listKeys.active = nil end
			if searchBox:IsFocused() then searchBox:ReleaseFocus() end
		end
		fireEvent(option, open and "open" or "close")
	end)

	interact(main, function(h)
		if disabled then h = false end
		hoverM:Goal(h and 1 or 0)
	end)
	main.Activated:Connect(function()
		if disabled then return end
		if option.open then
			option:Close()
		else
			option:Open()
		end
	end)
	clearBtn.InputBegan:Connect(function(input)
		if input.UserInputType == moveInput then
			clearHover = true
			paint()
		end
	end)
	clearBtn.InputEnded:Connect(function(input)
		if input.UserInputType == moveInput then
			clearHover = false
			paint()
		end
	end)
	clearBtn.Activated:Connect(function()
		if disabled then return end
		option:ClearSelection()
	end)
	attachTooltip(main, option)
	onTheme(function()
		for _, item in next, option.items do paintItem(item, true) end
	end)

	option._ui = {
		add = function(e)
			if built then
				buildRow(e)
				applyOrder()
				resizePopup()
			end
			refreshField()
		end,
		remove = function(e)
			local item = option.items[e.key]
			if item then
				item.button:Destroy()
				option.items[e.key] = nil
			end
			if built then
				applyOrder()
				resizePopup()
			end
			refreshField()
		end,
		rebuild = function()
			clearRows()
			built = false
			if option.open then
				ensureBuilt()
				resizePopup()
			end
			refreshField()
		end,
		update = function(e)
			local item = option.items[e.key]
			if item then
				item.button:Destroy()
				option.items[e.key] = nil
				if built then buildRow(e) end
			end
			if built then
				applyOrder()
				resizePopup()
			end
			refreshField()
		end,
		order = function()
			if built then
				applyOrder()
				resizePopup()
			end
		end,
		search = function()
			searchBox.PlaceholderText = tostring(option.searchPlaceholder or "Tìm kiếm...")
		end,
		selection = function()
			refreshField()
			for _, item in next, option.items do paintItem(item) end
		end,
		itemState = function(e)
			local item = option.items[e.key]
			if item then paintItem(item) end
		end,
		field = refreshField,
		resize = function()
			if built then resizePopup() end
		end,
		text = function()
			caption.Text = option.text
			headTitle.Text = option.text
		end,
		icon = function()
			buildIcon()
			refreshField()
		end,
		disabled = function(state)
			disabled = state
			disM:Goal(state and 1 or 0)
			if state then
				hoverM:Goal(0)
				if option.open then option:Close() end
			end
			refreshField()
		end,
		visible = function()
			main.Visible = option.visible
			if not option.visible then
				hideTip()
				if option.open then option:Close() end
			end
		end,
		destroy = function()
			if option.open then option:Close() end
			hideTip()
			wrapper:Destroy()
			main:Destroy()
		end,
	}

	refreshField()
	paint()
	return option
end

--[[ ============================================================================
	BOX & COLOR v5  (AddBox / AddColor viết lại)
	Cùng cách làm với Slider / List: dữ liệu + API nằm ở option (dùng được cả TRƯỚC lẫn SAU library:Init()),
	giao diện chỉ đăng ký option._ui để nhận cập nhật. Callback / listener lỗi chỉ in cảnh báo, không làm hỏng UI.
============================================================================ ]]

local DANGER = Color3.fromRGB(255, 96, 96)
local SUCCESS = Color3.fromRGB(78, 222, 140)

--Chuỗi (có hỗ trợ UTF-8 khi môi trường có thư viện utf8)
local function ulen(s)
	if utf8 and utf8.len then return utf8.len(s) or #s end
	return #s
end

local function usub(s, n) --giữ n ký tự đầu
	if ulen(s) <= n then return s end
	if utf8 and utf8.offset then
		local pos = utf8.offset(s, n + 1)
		if pos then return string.sub(s, 1, pos - 1) end
	end
	return string.sub(s, 1, n)
end

local function trimStr(s)
	return (string.gsub(s, "^%s*(.-)%s*$", "%1"))
end

local function xmlEscape(s)
	s = string.gsub(s, "&", "&amp;")
	s = string.gsub(s, "<", "&lt;")
	s = string.gsub(s, ">", "&gt;")
	return s
end

local function measureText(text, size, font)
	return textService:GetTextSize(text, size, font or Enum.Font.GothamMedium, Vector2.new(9e9, 9e9)).X
end

--Clipboard của executor (setclipboard / getclipboard ...). Không có thì trả về false / nil.
local function clipboardSet(text)
	local fn = setclipboard or toclipboard or set_clipboard or (Clipboard and Clipboard.set)
	if typeof(fn) ~= "function" then return false end
	return (pcall(fn, tostring(text)))
end

local function canPaste()
	return typeof(getclipboard or get_clipboard or (Clipboard and Clipboard.get)) == "function"
end

local function clipboardGet()
	local fn = getclipboard or get_clipboard or (Clipboard and Clipboard.get)
	if typeof(fn) ~= "function" then return nil end
	local ok, res = pcall(fn)
	if ok and type(res) == "string" then return res end
	return nil
end

local function labelOf(option, key, default)
	local l = option.labels
	if type(l) == "table" and l[key] ~= nil then return tostring(l[key]) end
	return default
end

--Màu
local function rgb8(c)
	return math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)
end

local function sameColor(a, b)
	local r1, g1, b1 = rgb8(a)
	local r2, g2, b2 = rgb8(b)
	return r1 == r2 and g1 == g2 and b1 == b2
end

--"RRGGBB" (+ "AA" khi a < 1)
local function hexOf(c, a)
	local r, g, b = rgb8(c)
	local s = string.format("%02X%02X%02X", r, g, b)
	if a and a < 0.999 then
		s = s .. string.format("%02X", math.floor(c01(a) * 255 + 0.5))
	end
	return s
end

--"#RGB", "#RGBA", "#RRGGBB", "#RRGGBBAA", "0xRRGGBB" -> Color3, alpha (hoặc nil)
local function parseHex(text)
	text = tostring(text or "")
	text = string.gsub(text, "[%s#]", "")
	text = string.gsub(text, "^0[xX]", "")
	if text == "" or string.find(text, "[^%x]") then return nil end
	local n = #text
	if n == 3 or n == 4 then
		local t = {}
		for i = 1, n do
			local ch = string.sub(text, i, i)
			t[i] = ch .. ch
		end
		text = table.concat(t)
		n = #text
	end
	if n ~= 6 and n ~= 8 then return nil end
	local r = tonumber(string.sub(text, 1, 2), 16)
	local g = tonumber(string.sub(text, 3, 4), 16)
	local b = tonumber(string.sub(text, 5, 6), 16)
	local a = n == 8 and (tonumber(string.sub(text, 7, 8), 16) / 255) or nil
	return Color3.fromRGB(r, g, b), a
end

--Color3 | {r, g, b} (0-1 hoặc 0-255) | {R=, G=, B=} | "#hex" | BrickColor -> Color3 (+ alpha nếu là hex 8 số)
local function toColor3(v, fallback)
	local t = typeof(v)
	if t == "Color3" then return v end
	if t == "BrickColor" then return v.Color end
	if t == "string" then
		local c, a = parseHex(v)
		if c then return c, a end
	elseif t == "table" then
		local r = tonumber(v[1] or v.R or v.r)
		local g = tonumber(v[2] or v.G or v.g)
		local b = tonumber(v[3] or v.B or v.b)
		if r and g and b then
			if r > 1 or g > 1 or b > 1 then
				return Color3.fromRGB(math.clamp(r, 0, 255), math.clamp(g, 0, 255), math.clamp(b, 0, 255))
			end
			return Color3.new(math.clamp(r, 0, 1), math.clamp(g, 0, 1), math.clamp(b, 0, 1))
		end
	end
	return fallback
end

--Nền caro (cho kênh alpha). Chỉ vẽ các ô tối trên nền sáng.
--skip = "ends" (thanh bo tròn hai đầu: bỏ cột ngoài cùng) | "corners" (bỏ ô ở 4 góc) | nil
local function checker(parent, w, h, cell, radius, skip)
	local base = library:Create("Frame", {
		Name = "Checker",
		Size = UDim2.new(0, w, 0, h),
		BackgroundColor3 = Color3.fromRGB(212, 212, 212),
		Parent = parent
	})
	corner(base, radius)
	local cols, rows = math.ceil(w / cell), math.ceil(h / cell)
	for r = 0, rows - 1 do
		for c = 0, cols - 1 do
			if (r + c) % 2 == 0 then
				local x, y = c * cell, r * cell
				local cw, ch = math.min(cell, w - x), math.min(cell, h - y)
				local atX = x == 0 or x + cw >= w
				local atY = y == 0 or y + ch >= h
				local skipIt = (skip == "ends" and atX) or (skip == "corners" and atX and atY)
				if not skipIt then
					library:Create("Frame", {
						Position = UDim2.new(0, x, 0, y),
						Size = UDim2.new(0, cw, 0, ch),
						BackgroundColor3 = Color3.fromRGB(150, 150, 150),
						Parent = base
					})
				end
			end
		end
	end
	return base
end

--============================== BOX: DỮ LIỆU + API ==============================
--AddBox({
--  text (nhãn nhỏ phía trên, để trống = không nhãn), icon, value, default, placeholder, flag, callback(value, enter), tooltip,
--  description (dòng mô tả mờ phía dưới),
--  multiline = true (nhiều dòng, tự cao ra: lines / minLines / maxLines),
--  password = true (che chữ, có nút hiện / ẩn; maskChar),
--  numeric = true | "int" (chỉ nhận số; min, max, step, decimals, snap; mũi tên Lên / Xuống / lăn chuột / nút - +; buttons = false để ẩn nút),
--  maxLength, counter = false, filter = "%d" | "[%w_]" | function(text) -> text, transform = function(text) -> text,
--  case = "lower" | "upper", trim = true,
--  prefix, suffix (chữ cố định bên trái / phải ô nhập),
--  required, requiredText, minLength, pattern ("^%d+$"), validate = function(value) -> true | false, "lỗi" | "lỗi", errorText,
--  live = true (gọi callback khi đang gõ; liveDelay), clearOnSubmit, selectOnFocus, clearOnFocus,
--  clearable (nút xoá, mặc định true), copyable (nút sao chép), pasteable (nút dán, cần getclipboard),
--  suggestions = {"a", "b"} | function(text) -> list (gợi ý khi gõ; suggestMax, suggestOnEmpty),
--  readonly, disabled, visible, labels = {...}
--})
--callback(value, enter): value là chuỗi (numeric: số); enter = true khi bấm Enter.
local function numberText(option, n)
	if n == nil then return "" end
	local d = option._dec
	if d and option._decFixed then
		return string.format("%." .. d .. "f", n)
	end
	local s = string.format("%." .. (d or 6) .. "f", n)
	if string.find(s, ".", 1, true) then
		s = string.gsub(s, "0+$", "")
		s = string.gsub(s, "%.$", "")
	end
	if s == "-0" then s = "0" end
	return s
end

local function boxMeta(option)
	option._decFixed = false
	if option.numeric == "int" then
		option._dec, option._decFixed = 0, true
	elseif tonumber(option.decimals) then
		option._dec, option._decFixed = math.max(0, math.floor(tonumber(option.decimals))), true
	elseif tonumber(option.step) and tonumber(option.step) > 0 then
		local d = decimalsOf(tonumber(option.step))
		option._dec = d > 0 and d or nil --bước nguyên: cho phép số lẻ tự do
	else
		option._dec = nil
	end
end

local function boxParseNumber(option, v)
	local n
	if type(v) == "number" then
		n = v
	else
		local t = tostring(v == nil and "" or v)
		t = string.gsub(t, "%s", "")
		t = string.gsub(t, ",", ".")
		n = tonumber(t)
	end
	if not n or n ~= n or n == math.huge or n == -math.huge then return nil end
	if option.numeric == "int" then n = math.floor(n + 0.5) end
	local step = tonumber(option.step)
	if option.snap and step and step > 0 then n = roundTo(n, step) end
	if tonumber(option.min) then n = math.max(tonumber(option.min), n) end
	if tonumber(option.max) then n = math.min(tonumber(option.max), n) end
	if option._dec then n = tonumber(string.format("%." .. option._dec .. "f", n)) or n end
	if n == 0 then n = 0 end --tránh -0
	return n
end

--Làm sạch chuỗi: dòng mới, hoa / thường, transform, filter, maxLength (không trim - trim chỉ khi chốt giá trị)
local function boxCleanText(option, s)
	s = tostring(s == nil and "" or s)
	if option.multiline ~= true then
		s = string.gsub(s, "[\r\n\t]+", " ")
	end
	if option.case == "lower" or option.lowercase == true then
		s = string.lower(s)
	elseif option.case == "upper" or option.uppercase == true then
		s = string.upper(s)
	end
	if typeof(option.transform) == "function" then
		local ok, r = pcall(option.transform, s)
		if ok and type(r) == "string" then s = r end
	end
	local f = option.filter
	if type(f) == "string" and f ~= "" then
		local out = {}
		for ch in string.gmatch(s, (utf8 and utf8.charpattern) or ".") do
			if string.find(ch, f) then out[#out + 1] = ch end
		end
		s = table.concat(out)
	elseif typeof(f) == "function" then
		local ok, r = pcall(f, s)
		if ok and type(r) == "string" then s = r end
	end
	local ml = tonumber(option.maxLength)
	if ml and ml > 0 then s = usub(s, math.floor(ml)) end
	return s
end

--Khi đang gõ ở chế độ số: chỉ giữ chữ số, một dấu thập phân, dấu âm ở đầu
local function boxTypingNumeric(option, s)
	s = tostring(s == nil and "" or s)
	s = string.gsub(s, "[^%d%.,%-%+]", "")
	local sign = string.match(s, "^[%-%+]") or ""
	s = string.gsub(s, "[%-%+]", "")
	if option.numeric == "int" then
		s = string.gsub(s, "[%.,].*$", "")
	else
		local int, sep, frac = string.match(s, "^(%d*)([%.,]?)(.*)$")
		frac = string.gsub(frac or "", "[%.,]", "")
		s = (int or "") .. (sep or "") .. frac
	end
	if tonumber(option.min) and tonumber(option.min) >= 0 then sign = "" end
	return sign .. s
end

--Kiểm tra hợp lệ: trả về true | false, thông báo
local function boxValidate(option, value, text)
	local empty = text == nil or text == ""
	if empty then
		if option.required then
			return false, tostring(option.requiredText or "Bắt buộc nhập")
		end
		return true
	end
	local len = ulen(text)
	local minLen = tonumber(option.minLength)
	if minLen and len < minLen then
		return false, tostring(option.minLengthText or ("Tối thiểu " .. math.floor(minLen) .. " ký tự"))
	end
	local p = option.pattern
	if type(p) == "string" and p ~= "" then
		if string.sub(p, 1, 1) ~= "^" then p = "^" .. p end
		if string.sub(p, -1) ~= "$" then p = p .. "$" end
		local ok, found = pcall(string.find, text, p)
		if not (ok and found) then
			return false, tostring(option.errorText or "Không hợp lệ")
		end
	end
	if typeof(option.validate) == "function" then
		local ok, r1, r2 = pcall(option.validate, value)
		if ok then
			if r1 == false then
				return false, tostring(r2 or option.errorText or "Không hợp lệ")
			elseif type(r1) == "string" then
				return false, r1
			end
		else
			warn("[Tora UI] validate lỗi: " .. tostring(r1))
		end
	end
	return true
end

local function boxInit(option)
	local nm = option.numeric
	if nm == true or nm == "number" or nm == "float" then
		option.numeric = "float"
	elseif nm == "int" or nm == "integer" then
		option.numeric = "int"
	else
		option.numeric = false
	end
	option.multiline = option.multiline == true or option.multiLine == true
	option.password = option.password == true
	boxMeta(option)
	local initial = option.value
	if initial == nil then initial = option.default end
	if option.numeric then
		local n = boxParseNumber(option, initial)
		if n == nil then n = boxParseNumber(option, tonumber(option.min) or 0) end
		option.value = n or 0
	else
		local s = boxCleanText(option, initial)
		if option.trim then s = trimStr(s) end
		option.value = s
	end
	option._initial = option.value
end

--chốt giá trị: user = người dùng chốt (blur / Enter / nút) -> luôn gọi callback; typing = đang gõ (không ghi đè ô nhập)
local function boxCommit(option, raw, enter, silent, user, typing)
	if option.destroyed then return false end
	local ui = option._ui
	local value, text
	if option.numeric then
		local t = trimStr(tostring(raw == nil and "" or raw))
		if t == "" then
			if option.required then
				option._invalid, option._msg = true, tostring(option.requiredText or "Bắt buộc nhập")
				if ui then ui.error() end
				return false
			end
			option._invalid, option._msg = false, nil --bỏ trống: trả về giá trị cũ
			if ui then ui.error(); ui.value(not typing) end
			return false
		end
		value = boxParseNumber(option, t)
		if value == nil then
			if ui then ui.value(not typing) end
			return false
		end
		text = numberText(option, value)
	else
		value = boxCleanText(option, raw)
		if option.trim then value = trimStr(value) end
		text = value
	end
	local ok, msg = boxValidate(option, value, text)
	option._invalid = not ok
	option._msg = (not ok) and msg or nil
	if not ok then
		if ui then ui.error() end
		return false
	end
	local changed = value ~= option.value
	option.value = value
	library.flags[option.flag] = value
	if ui then
		ui.error()
		ui.value(not typing)
	end
	if not silent then
		if user or changed then
			safeCall("callback", option.callback, value, enter and true or false)
		end
		if changed then fireListeners(option, value) end
		if enter then fireEvent(option, "submit", value) end
	end
	return true
end

local function boxApi(option)
	function option:SetValue(v, silent)
		if self.destroyed then return end
		boxCommit(self, v, false, silent, false, false)
	end
	function option:GetValue() return self.value end
	function option:GetInput()
		if self._ui then return self._ui.input() end
		return self.numeric and numberText(self, self.value) or tostring(self.value)
	end
	function option:SetDefault(v) self.default = v end
	function option:GetDefault()
		if self.default ~= nil then return self.default end
		return self._initial
	end
	function option:SetEditable(state) self:SetReadOnly(not state) end
	function option:Reset(silent)
		local d = self.default
		if d == nil then d = self._initial end
		self:SetValue(d, silent)
	end
	function option:Clear(silent)
		if self.numeric then self:Reset(silent) else self:SetValue("", silent) end
	end
	function option:Fire()
		if self.destroyed then return end
		safeCall("callback", self.callback, self.value, false)
		fireListeners(self, self.value)
	end

	local function refresh(self)
		if self._ui then self._ui.refresh() end
	end
	function option:SetText(text)
		self.text = tostring(text == nil and "" or text)
		refresh(self)
	end
	function option:GetText() return self.text end
	function option:SetPlaceholder(text)
		self.placeholder = text
		refresh(self)
	end
	function option:SetDescription(text)
		self.description = text
		if self._ui then self._ui.error() end
	end
	function option:SetIcon(icon)
		self.icon = icon
		if self._ui then self._ui.icon() end
	end
	function option:SetTooltip(text) self.tooltip = text end
	function option:SetCallback(fn)
		if typeof(fn) == "function" then self.callback = fn end
	end
	function option:SetPrefix(s) self.prefix = s; refresh(self) end
	function option:SetSuffix(s) self.suffix = s; refresh(self) end
	function option:SetMaxLength(n)
		self.maxLength = tonumber(n)
		if self.maxLength and not self.numeric then
			self:SetValue(self.value, true)
		end
		refresh(self)
	end
	function option:SetRange(min, max)
		self.min, self.max = tonumber(min), tonumber(max)
		if self.numeric then self:SetValue(self.value) end
		refresh(self)
	end
	function option:SetStep(step)
		self.step = tonumber(step)
		boxMeta(self)
		refresh(self)
	end
	function option:SetDecimals(n)
		self.decimals = tonumber(n)
		boxMeta(self)
		if self.numeric then self:SetValue(self.value, true) end
		refresh(self)
	end
	function option:SetPassword(state)
		self.password = state and true or false
		if self._ui then self._ui.password() end
	end
	function option:SetLive(state) self.live = state and true or false end
	function option:SetFilter(f) self.filter = f end
	function option:SetValidator(fn, errorText)
		self.validate = fn
		if errorText ~= nil then self.errorText = errorText end
	end
	function option:SetPattern(p, errorText)
		self.pattern = p
		if errorText ~= nil then self.errorText = errorText end
	end
	function option:SetSuggestions(list)
		self.suggestions = list
		if self._ui then self._ui.suggest() end
	end
	function option:SetError(msg)
		self._manualError = (msg ~= nil and msg ~= false and msg ~= "") and tostring(msg) or nil
		if self._ui then self._ui.error() end
	end
	function option:ClearError()
		self._manualError, self._msg, self._invalid = nil, nil, false
		if self._ui then self._ui.error() end
	end
	function option:IsValid() return not self._invalid and self._manualError == nil end
	function option:Validate()
		local text = self.numeric and numberText(self, self.value) or tostring(self.value)
		local ok, msg = boxValidate(self, self.value, text)
		self._invalid, self._msg = not ok, (not ok) and msg or nil
		if self._ui then self._ui.error() end
		return ok
	end
	function option:SetReadOnly(state)
		if self.destroyed then return end
		self.readonly = state and true or false
		if self._ui then self._ui.readonly() end
	end
	function option:IsReadOnly() return self.readonly == true end
	function option:SetDisabled(state)
		if self.destroyed then return end
		self.disabled = state and true or false
		if self._ui then self._ui.disabled(self.disabled) end
	end
	function option:IsDisabled() return self.disabled == true end
	function option:SetVisible(state)
		if self.destroyed then return end
		self.visible = state ~= false
		if self._ui then self._ui.visible() end
	end
	function option:IsVisible() return self.visible ~= false end
	function option:Focus()
		if self._ui then self._ui.focus() end
	end
	function option:Blur()
		if self._ui then self._ui.blur() end
	end
	function option:IsFocused() return self._ui ~= nil and self._ui.focused() end
	function option:Copy()
		return clipboardSet(self:GetInput())
	end
	function option:Paste()
		local t = clipboardGet()
		if not t then return false end
		self:SetValue(t)
		return true
	end
	function option:GetTextBox() return self.TextBox end
	function option:Destroy()
		if self.destroyed then return end
		self.destroyed = true
		library.flags[self.flag] = nil
		if self._ui then self._ui.destroy() end
	end
	function option:OnChanged(fn) return addListener(self, fn) end
	function option:OnSubmit(fn) return addEvent(self, "submit", fn) end
	function option:OnFocus(fn) return addEvent(self, "focus", fn) end
	function option:OnBlur(fn) return addEvent(self, "blur", fn) end
	function option:OnInput(fn) return addEvent(self, "input", fn) end
	setmetatable(option, {__newindex = function(t, i, v)
		if i == "Text" then
			option:SetText(v)
		else
			rawset(t, i, v)
		end
	end})
end

--============================== BOX: GIAO DIỆN ==============================
--Phím cho ô đang focus (Lên / Xuống / Tab / Esc): một kết nối dùng chung
local boxKeys = {}
local function ensureBoxKeys()
	if boxKeys.hooked then return end
	boxKeys.hooked = true
	bind(inputService.InputBegan, function(input)
		local a = boxKeys.active
		if a and input.UserInputType == Enum.UserInputType.Keyboard then
			a(input.KeyCode)
		end
	end)
end

--[[ GIAO DIỆN MỚI "KÍNH LÕM" (Recessed Glass)
	- Nhãn nằm NGOÀI ô: chấm nhấn + chữ, bộ đếm bên phải.
	- Ô nhập là một "giếng kính" lõm: nền sáng dần xuống đáy, bóng đổ phía trên, viền sáng ở mép dưới.
	- Focus: viền chuyển sang màu nhấn có một vệt sáng chạy quanh, ánh sáng dâng lên từ đáy ô.
	- Lỗi: viền + ánh sáng đáy chuyển đỏ. Có maxLength: thanh đo ký tự mảnh nằm sát đáy ô (xanh -> vàng -> đỏ).
	- Tiền tố / hậu tố là thẻ nhỏ bo tròn; nút phụ là chip tròn; + / - gộp thành viên thuốc (stepper).
	Toàn bộ logic (callback, validate, numeric, gợi ý, API) giữ nguyên, chỉ thay lớp hiển thị. ]]
local function createBox(option, parent)
	local disabled = option.disabled == true or option.Disabled == true
	option.disabled = disabled
	option.visible = option.visible ~= false and option.Visible ~= false
	option.readonly = option.readonly == true or option.readOnly == true
	local multiline = option.multiline == true
	local LINE_H = 16
	local minLines = math.max(1, math.floor(tonumber(option.minLines) or tonumber(option.lines) or 3))
	local maxLines = math.max(minLines, math.floor(tonumber(option.maxLines) or 8))
	local areaLines = minLines
	local hoverV, focusV, disV, errV, msgV = 0, 0, 0, 0, 0
	local focused, busy, touched = false, false, false
	local masked = option.password == true
	local WELL = library._pick(40, 34, 32) --chiều cao ô nhập một dòng
	local CHIP = library._pick(26, 24, 22) --đường kính nút tròn bên phải
	local ICON_CHIP = library._pick(26, 24, 22)
	local LBL_H = 13
	local TOP = 5 --khoảng thở phía trên nhãn (tách khỏi ô nằm trên)
	local RAD = 11
	local AMBER = Color3.fromRGB(255, 196, 86)
	local msgH, H, capH = 0, WELL, 0
	local liveToken = 0
	local lastHasText = tostring(option.value) ~= ""
	local acts = {}
	local spinConn
	local paint, layout, applyHeight, refreshMessage, refreshCounter, refreshMask
	local paintActs, buildAct, getAct, stepBy, updateSuggest, closeSuggest, onKey

	local function seq(a, b)
		return NumberSequence.new(a, b)
	end
	local function seq3(a, m, b)
		return NumberSequence.new({
			NumberSequenceKeypoint.new(0, a),
			NumberSequenceKeypoint.new(0.5, m),
			NumberSequenceKeypoint.new(1, b),
		})
	end
	local function round(obj)
		return library:Create("UICorner", {CornerRadius = UDim.new(0.5, 0), Parent = obj})
	end

	local root = library:Create("Frame", {
		Name = "Box",
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, WELL),
		BackgroundTransparency = 1,
		Visible = option.visible,
		Parent = parent.content
	})
	option.Instance = root

	--============ hàng nhãn (nằm ngoài ô nhập) ============
	local labelRow = library:Create("Frame", {
		Name = "Label",
		Position = UDim2.new(0, 0, 0, TOP),
		Size = UDim2.new(1, 0, 0, LBL_H),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = root
	})
	local dot = library:Create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 3, 0.5, 0),
		Size = UDim2.new(0, 5, 0, 5),
		BackgroundColor3 = theme.Muted,
		Parent = labelRow
	})
	round(dot)
	local caption = library:Create("TextLabel", {
		Name = "Caption",
		Position = UDim2.new(0, 15, 0, 0),
		Size = UDim2.new(1, -15, 1, 0),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 11,
		Font = Enum.Font.GothamSemibold,
		TextColor3 = theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = labelRow
	})
	local counter = library:Create("TextLabel", {
		Name = "Counter",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -2, 0, 0),
		Size = UDim2.new(0, 40, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		TextSize = 10,
		Font = Enum.Font.Code,
		TextColor3 = theme.Muted,
		TextXAlignment = Enum.TextXAlignment.Right,
		Visible = false,
		Parent = labelRow
	})

	--============ giếng kính ============
	local main = library:Create("TextButton", {
		Name = "Field",
		Size = UDim2.new(1, 0, 0, WELL),
		BackgroundTransparency = 1,
		Parent = root
	})
	corner(main, RAD)
	local ring = stroke(main, Color3.new(1, 1, 1), 1, 0)
	local ringG = library:Create("UIGradient", {Rotation = 90, Parent = ring})

	local fill = library:Create("Frame", {
		Name = "Fill",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.9,
		Parent = main
	})
	corner(fill, RAD)
	local fillG = library:Create("UIGradient", {Rotation = 90, Transparency = seq(0.5, 0), Parent = fill})

	--ánh sáng dâng lên từ đáy ô (focus / lỗi)
	local glow = library:Create("Frame", {
		Name = "Glow",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0.9, 0),
		BackgroundColor3 = theme.Accent,
		Parent = main
	})
	corner(glow, RAD)
	local glowG = library:Create("UIGradient", {Rotation = 90, Transparency = seq(1, 1), Parent = glow})

	--bóng đổ phía trên: tạo cảm giác ô bị lõm xuống
	local shade = library:Create("Frame", {
		Name = "Shade",
		Size = UDim2.new(1, 0, 0, 14),
		BackgroundColor3 = Color3.new(0, 0, 0),
		Parent = main
	})
	corner(shade, RAD)
	library:Create("UIGradient", {Rotation = 90, Transparency = seq(0.45, 1), Parent = shade})

	--thanh đo ký tự (maxLength)
	local meterTrack = library:Create("Frame", {
		Name = "Meter",
		Position = UDim2.new(0, 14, 1, -5),
		Size = UDim2.new(1, -28, 0, 2),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.93,
		Visible = false,
		Parent = main
	})
	corner(meterTrack, 1)
	local meterFill = library:Create("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = theme.Accent,
		Parent = meterTrack
	})
	corner(meterFill, 1)

	--chip icon bên trái
	local iconChip = library:Create("Frame", {
		Name = "IconChip",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 6, 0.5, 0),
		Size = UDim2.new(0, ICON_CHIP, 0, ICON_CHIP),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.92,
		Visible = false,
		Parent = main
	})
	round(iconChip)
	local icon
	local function buildIcon()
		if icon then icon.holder:Destroy(); icon = nil end
		icon = createIcon(iconChip, option.icon, 14, theme.SubText)
		iconChip.Visible = icon ~= nil
	end
	buildIcon()

	--thẻ tiền tố / hậu tố
	local function makeTag(anchorX)
		local tag = library:Create("Frame", {
			AnchorPoint = Vector2.new(anchorX, 0.5),
			Size = UDim2.new(0, 20, 0, 18),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.92,
			Visible = false,
			Parent = main
		})
		corner(tag, 6)
		local lbl = library:Create("TextLabel", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			Text = "",
			TextSize = 11,
			Font = Enum.Font.GothamSemibold,
			TextColor3 = theme.SubText,
			Parent = tag
		})
		return tag, lbl
	end
	local prefixTag, prefixLbl = makeTag(0)
	local suffixTag, suffixLbl = makeTag(1)

	local inputvalue = library:Create("TextBox", {
		Name = "Input",
		Position = UDim2.new(0, 12, 0, 8),
		Size = UDim2.new(1, -24, 0, 18),
		BackgroundTransparency = 1,
		Text = option.numeric and numberText(option, option.value) or tostring(option.value),
		PlaceholderText = tostring(option.placeholder or ""),
		PlaceholderColor3 = theme.Muted,
		TextSize = 13,
		Font = Enum.Font.GothamMedium,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = multiline and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
		TextWrapped = multiline,
		MultiLine = multiline,
		ClearTextOnFocus = false,
		ClipsDescendants = true,
		Parent = main
	})
	option.TextBox = inputvalue

	--lớp chữ che (mật khẩu): ô thật để trong suốt, dùng font đơn cách để con trỏ khớp với chấm
	local overlay = library:Create("TextLabel", {
		Name = "Mask",
		BackgroundTransparency = 1,
		Text = "",
		TextSize = 13,
		Font = Enum.Font.Code,
		TextColor3 = theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClipsDescendants = true,
		Visible = false,
		Parent = main
	})

	--viên thuốc + / - cho ô số
	local capsule = library:Create("Frame", {
		Name = "Stepper",
		AnchorPoint = Vector2.new(1, 0.5),
		Size = UDim2.new(0, CHIP * 2 + 1, 0, CHIP),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.92,
		Visible = false,
		Parent = main
	})
	round(capsule)
	stroke(capsule, Color3.new(1, 1, 1), 1, 0.9)
	library:Create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, CHIP, 0.5, 0),
		Size = UDim2.new(0, 1, 0.5, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.85,
		Parent = capsule
	})

	--dòng mô tả / lỗi bên dưới (có chấm trạng thái)
	local msgDot = library:Create("Frame", {
		Name = "MessageDot",
		Size = UDim2.new(0, 4, 0, 4),
		BackgroundColor3 = theme.Muted,
		BackgroundTransparency = 1,
		Parent = root
	})
	round(msgDot)
	local msg = library:Create("TextLabel", {
		Name = "Message",
		BackgroundTransparency = 1,
		Text = "",
		TextSize = 11,
		TextColor3 = theme.SubText,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextTransparency = 1,
		Parent = root
	})

	--============ nút hành động bên phải ô nhập ============
	paintActs = function()
		for _, c in next, acts do
			local col = c.tint or (c.hover and theme.Text or theme.SubText)
			if c.dim then col = theme.Muted end
			c.btn.BackgroundColor3 = c.tint or Color3.new(1, 1, 1)
			c.btn.BackgroundTransparency = c.tint and 0.8 or ((c.hover and not c.dim) and 0.84 or 1)
			if c.g then c.g.paint(col) end
			if c.t then c.t.TextColor3 = col end
		end
	end

	buildAct = function(c)
		if c.g then c.g.destroy(); c.g = nil end
		if c.t then c.t:Destroy(); c.t = nil end
		local kind = c.kind
		if kind == "plus" or kind == "minus" or kind == "clear" then
			local gl = kind == "clear" and "x" or kind
			c.g = glyph(c.btn, {"lucide:" .. gl}, gl, 12, theme.SubText)
			c.width = CHIP
		else
			local names, fb
			if kind == "eye" then
				names = masked and {"lucide:eye"} or {"lucide:eye-off"}
				fb = masked and "SHOW" or "HIDE"
			elseif kind == "copy" then
				names, fb = {"lucide:copy"}, "COPY"
			else
				names, fb = {"lucide:clipboard-paste", "lucide:clipboard"}, "PASTE"
			end
			local ic = createIcon(c.btn, names, 14, theme.SubText)
			if ic then
				c.g = {
					paint = function(col) paintIcon(ic, col) end,
					destroy = function() ic.holder:Destroy() end,
				}
				c.width = CHIP
			else
				c.t = library:Create("TextLabel", {
					Size = UDim2.new(1, 0, 1, 0),
					BackgroundTransparency = 1,
					Text = fb,
					TextSize = 9,
					Font = Enum.Font.GothamBold,
					TextColor3 = theme.SubText,
					Parent = c.btn
				})
				c.width = math.max(CHIP, measureText(fb, 9, Enum.Font.GothamBold) + 14)
			end
		end
		c.btn.Size = UDim2.new(0, c.width, 0, CHIP)
		paintActs()
	end

	local function flash(c)
		if not c then return end
		c.tint = SUCCESS
		paintActs()
		task.delay(1.1, function()
			c.tint = nil
			if not option.destroyed then paintActs() end
		end)
	end

	local function actClick(kind)
		if disabled then return end
		if kind == "plus" then
			stepBy(1)
		elseif kind == "minus" then
			stepBy(-1)
		elseif kind == "clear" then
			inputvalue.Text = ""
			boxCommit(option, "", false, false, true, false)
			pcall(function() inputvalue:CaptureFocus() end)
		elseif kind == "eye" then
			masked = not masked
			refreshMask()
			if acts.eye then buildAct(acts.eye) end
			layout()
		elseif kind == "copy" then
			if clipboardSet(inputvalue.Text) then flash(acts.copy) end
		elseif kind == "paste" then
			local t = clipboardGet()
			if t and not option.readonly then
				inputvalue.Text = t
				boxCommit(option, inputvalue.Text, false, false, true, false)
				flash(acts.paste)
			end
		end
	end

	getAct = function(kind)
		local c = acts[kind]
		if c then return c end
		local inCapsule = kind == "plus" or kind == "minus"
		c = {kind = kind, width = CHIP, hover = false}
		c.btn = library:Create("TextButton", {
			Name = "Act_" .. kind,
			AnchorPoint = inCapsule and Vector2.new(0, 0.5) or Vector2.new(1, 0.5),
			Size = UDim2.new(0, CHIP, 0, CHIP),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
			Visible = false,
			Parent = inCapsule and capsule or main
		})
		round(c.btn)
		acts[kind] = c
		buildAct(c)
		interact(c.btn, function(h)
			c.hover = h
			paintActs()
		end)
		c.btn.Activated:Connect(function() actClick(kind) end)
		return c
	end

	local function refreshSteppers()
		if not option.numeric then return end
		if acts.plus then acts.plus.dim = tonumber(option.max) ~= nil and option.value >= tonumber(option.max) end
		if acts.minus then acts.minus.dim = tonumber(option.min) ~= nil and option.value <= tonumber(option.min) end
		paintActs()
	end

	--============ bố cục ============
	applyHeight = function()
		main.Position = UDim2.new(0, 0, 0, capH)
		main.Size = UDim2.new(1, 0, 0, H)
		root.Size = UDim2.new(1, 0, 0, capH + H + math.floor(msgV * (msgH + 7) + 0.5))
		local my = capH + H + 6
		msgDot.Position = UDim2.new(0, 4, 0, my + 4)
		msgDot.BackgroundTransparency = c01(1 - msgV)
		msg.Position = UDim2.new(0, 14, 0, my)
		msg.Size = UDim2.new(1, -18, 0, msgH)
		msg.TextTransparency = c01(1 - msgV)
	end

	layout = function()
		local hasCap = option.text ~= ""
		capH = hasCap and (TOP + LBL_H + 5) or 0
		local valueH, valueY, areaH = 18, 0, 18
		if multiline then
			areaH = areaLines * LINE_H + 2
			H = areaH + 18
			valueY = 9
		else
			H = WELL
			valueY = math.floor((H - valueH) / 2)
		end
		local centerY = valueY + 9

		--bên phải (từ phải sang trái): viên thuốc + / -, rồi xoá, hiện / ẩn, sao chép, dán
		local kinds = {}
		if option.clearable ~= false and inputvalue.Text ~= "" and not option.numeric and not option.readonly and not disabled then
			kinds[#kinds + 1] = "clear"
		end
		if option.password then kinds[#kinds + 1] = "eye" end
		if option.copyable then kinds[#kinds + 1] = "copy" end
		if option.pasteable and canPaste() and not option.readonly and not disabled then kinds[#kinds + 1] = "paste" end
		local stepper = option.numeric and option.buttons ~= false and not option.readonly
		local used, x = {}, 6
		if stepper then
			local mc, pc = getAct("minus"), getAct("plus")
			used.minus, used.plus = true, true
			capsule.Visible = true
			capsule.Position = UDim2.new(1, -x, 0, centerY)
			mc.btn.Visible, pc.btn.Visible = true, true
			mc.btn.Position = UDim2.new(0, 0, 0.5, 0)
			pc.btn.Position = UDim2.new(0, CHIP + 1, 0.5, 0)
			x = x + CHIP * 2 + 1 + 6
		else
			capsule.Visible = false
		end
		for _, k in ipairs(kinds) do
			local c = getAct(k)
			used[k] = true
			c.btn.Visible = true
			c.btn.Position = UDim2.new(1, -x, 0, centerY)
			x = x + c.width + 3
		end
		for k, c in next, acts do
			if not used[k] then c.btn.Visible = false end
		end
		local rightW = (stepper or #kinds > 0) and (x + 1) or 12

		--icon + tiền tố / hậu tố
		local lead = icon and (6 + ICON_CHIP + 8) or 12
		iconChip.Visible = icon ~= nil
		iconChip.Position = UDim2.new(0, 6, 0, centerY)
		local prefix, suffix = tostring(option.prefix or ""), tostring(option.suffix or "")
		local pw = prefix ~= "" and (measureText(prefix, 11, Enum.Font.GothamSemibold) + 12) or 0
		local sw = suffix ~= "" and (measureText(suffix, 11, Enum.Font.GothamSemibold) + 12) or 0
		prefixLbl.Text, suffixLbl.Text = prefix, suffix
		prefixTag.Visible, suffixTag.Visible = prefix ~= "", suffix ~= ""
		prefixTag.Size = UDim2.new(0, pw, 0, 18)
		suffixTag.Size = UDim2.new(0, sw, 0, 18)
		prefixTag.Position = UDim2.new(0, lead, 0, centerY)
		suffixTag.Position = UDim2.new(1, -rightW, 0, centerY)
		local ix = lead + (pw > 0 and (pw + 7) or 0)
		local sufW = sw > 0 and (sw + 7) or 0
		inputvalue.Position = UDim2.new(0, ix, 0, valueY)
		inputvalue.Size = UDim2.new(1, -(ix + sufW + rightW), 0, areaH)
		overlay.Position, overlay.Size = inputvalue.Position, inputvalue.Size

		--nhãn + bộ đếm
		labelRow.Visible = hasCap
		caption.Text = option.text
		local ml = tonumber(option.maxLength)
		local showCounter = hasCap and ml ~= nil and ml > 0 and option.counter ~= false
		local counterW = 0
		if showCounter then
			local digits = tostring(math.floor(ml))
			counterW = measureText(digits .. "/" .. digits, 10, Enum.Font.Code) + 6
		end
		counter.Size = UDim2.new(0, counterW, 1, 0)
		caption.Size = UDim2.new(1, -(15 + counterW), 1, 0)

		refreshCounter()
		applyHeight()
	end

	refreshCounter = function()
		local ml = tonumber(option.maxLength)
		local on = ml ~= nil and ml > 0 and option.counter ~= false
		local show = option.text ~= "" and on
		counter.Visible = show
		meterTrack.Visible = on
		if on then
			local n = ulen(inputvalue.Text)
			local ratio = c01(n / ml)
			meterFill.Size = UDim2.new(ratio, 0, 1, 0)
			meterFill.BackgroundColor3 = (n >= ml) and DANGER or (ratio > 0.85 and AMBER or theme.Accent)
			if show then
				counter.Text = n .. "/" .. math.floor(ml)
				counter.TextColor3 = n >= ml and DANGER or (focused and theme.SubText or theme.Muted)
			end
		end
	end

	refreshMask = function()
		local on = masked and option.password
		inputvalue.Font = on and Enum.Font.Code or Enum.Font.GothamMedium
		local n = ulen(inputvalue.Text)
		overlay.Visible = on and n > 0
		overlay.Text = on and string.rep(tostring(option.maskChar or "•"), n) or ""
		overlay.TextXAlignment = (on and inputvalue.TextBounds.X > inputvalue.AbsoluteSize.X)
			and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
		if paint then paint() end
	end

	local function currentMessage()
		local m = option._manualError or option._msg
		if m and m ~= "" then return tostring(m), true end
		local d = option.description
		if d and d ~= "" then return tostring(d), false end
		return nil, false
	end

	local errM, msgM
	refreshMessage = function(instant)
		local m, isErr = currentMessage()
		if m then
			msg.Text = m
			msg.TextColor3 = isErr and DANGER or theme.SubText
			msgDot.BackgroundColor3 = isErr and DANGER or theme.Muted
			local w = main.AbsoluteSize.X / library.uiScale - 18
			if w < 60 then w = WIDTH - 34 end
			msgH = math.ceil(textService:GetTextSize(m, 11, Enum.Font.GothamMedium, Vector2.new(w, 1000)).Y)
		end
		if errM then errM:Goal(isErr and 1 or 0) end
		if msgM then msgM:Goal(m and 1 or 0) end
		if instant and errM and msgM then
			errM:Snap(isErr and 1 or 0)
			msgM:Snap(m and 1 or 0)
		end
	end

	--============ vẽ ============
	paint = function()
		local dis = disV
		local f = c01(focusV)
		local hv = c01(hoverV)
		local e = c01(errV)
		local lit = c01(math.max(f, e))
		local active = c01(math.max(hv, f))
		local acc = theme.Accent
		local keep = 1 - 0.6 * dis

		--nền giếng: sáng dần về đáy, pha nhẹ màu nhấn khi focus / đỏ khi lỗi
		fill.BackgroundColor3 = Color3.new(1, 1, 1):Lerp(acc, f * 0.3):Lerp(DANGER, e * 0.3)
		fill.BackgroundTransparency = fade(c01(mix(mix(0.91, 0.88, hv), 0.9, f)), dis)
		fillG.Transparency = seq(c01(mix(0.55, 0.45, f)), 0)

		--viền: mép dưới sáng hơn mép trên; focus: màu nhấn + vệt sáng chạy quanh
		ring.Color = Color3.new(1, 1, 1):Lerp(acc, f):Lerp(DANGER, e)
		ring.Transparency = fade(0, dis)
		local tTop, tBot = mix(0.9, 0.8, hv), mix(0.62, 0.42, hv)
		local beam = mix(0.62, 0.15, e)
		ringG.Transparency = seq3(
			mix(tTop, 0.03, lit),
			mix((tTop + tBot) / 2, beam, lit),
			mix(tBot, 0.03, lit)
		)

		--ánh sáng đáy
		glow.BackgroundColor3 = acc:Lerp(DANGER, e)
		glowG.Transparency = seq(1, c01(1 - (1 - mix(1, 0.86, lit)) * keep))

		--nhãn / chấm / chip
		caption.TextColor3 = theme.SubText:Lerp(theme.Text, f):Lerp(DANGER, e * 0.85)
		caption.TextTransparency = 0.55 * dis
		dot.BackgroundColor3 = theme.Muted:Lerp(acc, f):Lerp(DANGER, e)
		dot.BackgroundTransparency = 0.55 * dis
		iconChip.BackgroundColor3 = Color3.new(1, 1, 1):Lerp(acc, f * 0.35)
		iconChip.BackgroundTransparency = fade(c01(mix(0.92, 0.86, active)), dis)
		paintIcon(icon, theme.SubText:Lerp(theme.Text, hv):Lerp(acc, f))
		setIconTransparency(icon, 0.55 * dis)

		local hasPlain = not (masked and option.password and inputvalue.Text ~= "")
		inputvalue.TextColor3 = theme.Text
		inputvalue.TextTransparency = hasPlain and 0.55 * dis or 1
		inputvalue.PlaceholderColor3 = theme.Muted
		overlay.TextColor3 = theme.Text
		overlay.TextTransparency = 0.55 * dis
		prefixTag.BackgroundTransparency = fade(0.92, dis)
		suffixTag.BackgroundTransparency = fade(0.92, dis)
		prefixLbl.TextColor3, suffixLbl.TextColor3 = theme.SubText, theme.SubText
		prefixLbl.TextTransparency, suffixLbl.TextTransparency = 0.55 * dis, 0.55 * dis
		capsule.BackgroundTransparency = fade(0.92, dis)
		meterTrack.BackgroundTransparency = fade(0.93, dis)
	end

	local function startSpin()
		if spinConn then return end
		spinConn = runService.Heartbeat:Connect(function()
			ringG.Rotation = (os.clock() * 130) % 360
		end)
	end
	local function stopSpin()
		if spinConn then
			spinConn:Disconnect()
			spinConn = nil
		end
		ringG.Rotation = 90
	end

	local hoverM = motor(0, function(v) hoverV = v; paint() end, 22, 1)
	local focusM = motor(0, function(v)
		focusV = v
		paint()
		if v < 0.005 and not focused then stopSpin() end
	end, 22, 1)
	local disM = motor(disabled and 1 or 0, function(v) disV = v; paint() end, 20, 1)
	errM = motor(0, function(v) errV = v; paint() end, 20, 1)
	msgM = motor(0, function(v) msgV = v; applyHeight() end, 20, 1)

	local function applyEditable()
		local editable = not (option.readonly or disabled)
		inputvalue.TextEditable = editable
		pcall(function() inputvalue.Interactable = not disabled end)
	end

	--============ gợi ý (autocomplete) ============
	local sg = {opt = {}, rows = {}, shown = {}, cursor = nil, picked = false, h = 40}

	local function paintRows()
		for i, r in ipairs(sg.rows) do
			local on = sg.cursor == i
			r.btn.BackgroundTransparency = on and 0.9 or 1
			r.label.TextColor3 = on and theme.Text or theme.Dim
			r.bar.BackgroundColor3 = theme.Accent
			r.bar.Visible = on
			r.tab.Visible = on and not TOUCH
		end
	end

	closeSuggest = function()
		sg.cursor = nil
		if sg.opt.open then sg.opt:Close() end
	end

	local function acceptSuggest(name, submit)
		sg.picked = true
		closeSuggest()
		inputvalue.Text = name
		pcall(function() inputvalue.CursorPosition = #inputvalue.Text + 1 end)
		if submit then
			boxCommit(option, inputvalue.Text, true, false, true, false)
			if option.clearOnSubmit then option:SetValue("", true) end
			pcall(function() inputvalue:ReleaseFocus() end)
		end
		task.delay(0.25, function() sg.picked = false end)
	end

	local function ensureSuggestPopup()
		if sg.wrapper then return end
		local wrapper, body, scale = createPopup(WIDTH - 16, 60)
		sg.wrapper, sg.body = wrapper, body
		library:Create("UIListLayout", {
			Padding = UDim.new(0, 2),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = body
		})
		padding(body, 4, 4, 4, 4)
		setupPopup(sg.opt, main, wrapper, scale, function()
			sg.picked = false
			local w = math.max(80, main.AbsoluteSize.X / library.uiScale)
			wrapper.Size = UDim2.new(0, w, 0, sg.h)
			return w, sg.h, 0
		end, nil)
	end

	local function suggestList(text)
		local src = option.suggestions
		local max = math.max(1, math.floor(tonumber(option.suggestMax) or 5))
		local out = {}
		local q = string.lower(text)
		if typeof(src) == "function" then
			local ok, r = pcall(src, text)
			if ok and type(r) == "table" then
				for _, s in ipairs(r) do
					out[#out + 1] = tostring(s)
					if #out >= max then break end
				end
			end
			return out
		end
		if type(src) ~= "table" then return out end
		if q == "" and not option.suggestOnEmpty then return out end
		local pre, con = {}, {}
		for _, s in ipairs(src) do
			local name = tostring(s)
			local low = string.lower(name)
			if low ~= q then
				if q == "" or string.sub(low, 1, #q) == q then
					pre[#pre + 1] = name
				elseif string.find(low, q, 1, true) then
					con[#con + 1] = name
				end
			end
		end
		for _, name in ipairs(con) do pre[#pre + 1] = name end
		for i = 1, math.min(#pre, max) do out[i] = pre[i] end
		return out
	end

	updateSuggest = function()
		if not option.suggestions or not focused or disabled or option.readonly or not library.root then
			closeSuggest()
			return
		end
		local text = inputvalue.Text
		local items = suggestList(text)
		if #items == 0 then
			closeSuggest()
			return
		end
		ensureSuggestPopup()
		for _, r in ipairs(sg.rows) do r.btn:Destroy() end
		sg.rows, sg.shown, sg.cursor = {}, items, nil
		local q = string.lower(text)
		local accHex = hexOf(theme.Accent)
		for i, name in ipairs(items) do
			local btn = library:Create("TextButton", {
				LayoutOrder = i,
				Size = UDim2.new(1, 0, 0, 28),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 1,
				Parent = sg.body
			})
			corner(btn, 8)
			local rich = xmlEscape(name)
			if q ~= "" then
				local s, e = string.find(string.lower(name), q, 1, true)
				if s then
					rich = xmlEscape(string.sub(name, 1, s - 1))
						.. "<b><font color=\"#" .. accHex .. "\">" .. xmlEscape(string.sub(name, s, e)) .. "</font></b>"
						.. xmlEscape(string.sub(name, e + 1))
				end
			end
			local bar = library:Create("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 3, 0.5, 0),
				Size = UDim2.new(0, 3, 0, 12),
				BackgroundColor3 = theme.Accent,
				Visible = false,
				Parent = btn
			})
			corner(bar, 2)
			local label = library:Create("TextLabel", {
				Position = UDim2.new(0, 12, 0, 0),
				Size = UDim2.new(1, -52, 1, 0),
				BackgroundTransparency = 1,
				RichText = true,
				Text = rich,
				TextSize = 12,
				TextColor3 = theme.Dim,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Parent = btn
			})
			local tab = library:Create("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -6, 0.5, 0),
				Size = UDim2.new(0, 30, 0, 16),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.9,
				Visible = false,
				Parent = btn
			})
			corner(tab, 5)
			library:Create("TextLabel", {
				Size = UDim2.new(1, 0, 1, 0),
				BackgroundTransparency = 1,
				Text = "Tab",
				TextSize = 9,
				Font = Enum.Font.GothamBold,
				TextColor3 = theme.SubText,
				Parent = tab
			})
			sg.rows[i] = {btn = btn, label = label, bar = bar, tab = tab}
			btn.InputBegan:Connect(function(input)
				if input.UserInputType == moveInput then
					sg.cursor = i
					paintRows()
				elseif isPress(input) then
					sg.picked = true
				end
			end)
			btn.Activated:Connect(function()
				acceptSuggest(name, option.suggestSubmit ~= false)
			end)
		end
		sg.h = #items * 30 + 6
		local w = math.max(80, main.AbsoluteSize.X / library.uiScale)
		if sg.opt.open then
			local x, y = popupPosition(main, w, sg.h, 0)
			sg.wrapper.Size = UDim2.new(0, w, 0, sg.h)
			sg.wrapper.Position = UDim2.fromOffset(x, y)
		else
			sg.opt:Open()
		end
		paintRows()
	end

	local function moveCursor(dir)
		local n = #sg.shown
		if n == 0 then return end
		local i = sg.cursor
		if not i then
			i = dir > 0 and 1 or n
		else
			i = (i - 1 + dir) % n + 1
		end
		sg.cursor = i
		paintRows()
	end

	--============ số: bước tăng / giảm ============
	stepBy = function(dir)
		if disabled or option.readonly or not option.numeric or option.destroyed then return end
		local mult = (inputService:IsKeyDown(Enum.KeyCode.LeftShift) or inputService:IsKeyDown(Enum.KeyCode.RightShift)) and 10 or 1
		local step = tonumber(option.step) or 1
		local base = boxParseNumber(option, inputvalue.Text) or option.value
		boxCommit(option, base + dir * step * mult, false, false, true, false)
	end

	onKey = function(code)
		if code == Enum.KeyCode.Up or code == Enum.KeyCode.Down then
			local dir = code == Enum.KeyCode.Down and 1 or -1
			if sg.opt.open and #sg.shown > 0 then
				moveCursor(dir)
			elseif option.numeric then
				stepBy(-dir)
			end
		elseif code == Enum.KeyCode.Tab and sg.opt.open then
			local name = sg.shown[sg.cursor or 1]
			if name then acceptSuggest(name, false) end
		elseif code == Enum.KeyCode.Escape and sg.opt.open then
			closeSuggest()
		end
	end

	--============ ô nhập ============
	local function setInputText(t)
		if inputvalue.Text == t then return end
		busy = true
		inputvalue.Text = t
		busy = false
		refreshCounter()
		refreshMask()
		local hasText = t ~= ""
		if hasText ~= lastHasText then
			lastHasText = hasText
			layout()
		end
	end

	local function previewValidate(t)
		if option.numeric then return end
		local v = boxCleanText(option, t)
		if option.trim then v = trimStr(v) end
		local ok, m = boxValidate(option, v, v)
		option._invalid, option._msg = not ok, (not ok) and m or nil
		refreshMessage()
	end

	local function scheduleLive(t)
		liveToken = liveToken + 1
		local token = liveToken
		task.delay(tonumber(option.liveDelay) or 0.15, function()
			if token ~= liveToken or option.destroyed then return end
			boxCommit(option, t, false, false, false, true)
		end)
	end

	inputvalue:GetPropertyChangedSignal("Text"):Connect(function()
		if busy then return end
		local t = inputvalue.Text
		local cleaned
		if option.numeric then
			cleaned = boxTypingNumeric(option, t)
			local ml = tonumber(option.maxLength)
			if ml and ml > 0 then cleaned = usub(cleaned, math.floor(ml)) end
		else
			cleaned = boxCleanText(option, t)
		end
		if cleaned ~= t then
			busy = true
			local cp = inputvalue.CursorPosition
			inputvalue.Text = cleaned
			if cp and cp > 0 then
				pcall(function()
					inputvalue.CursorPosition = math.max(1, math.min(#cleaned + 1, cp - (#t - #cleaned)))
				end)
			end
			busy = false
			t = cleaned
		end
		refreshCounter()
		refreshMask()
		local hasText = t ~= ""
		if hasText ~= lastHasText then
			lastHasText = hasText
			layout()
		end
		fireEvent(option, "input", t)
		if touched or option._invalid then previewValidate(t) end
		if option.live then scheduleLive(t) end
		updateSuggest()
	end)

	if multiline then
		inputvalue:GetPropertyChangedSignal("TextBounds"):Connect(function()
			local lines = math.ceil(inputvalue.TextBounds.Y / LINE_H)
			lines = math.max(minLines, math.min(maxLines, lines))
			if lines ~= areaLines then
				areaLines = lines
				layout()
			end
		end)
	end

	inputvalue.Focused:Connect(function()
		if disabled then
			pcall(function() inputvalue:ReleaseFocus() end)
			return
		end
		focused = true
		sg.picked = false
		focusM:Goal(1)
		startSpin()
		if option.clearOnFocus and not option.readonly then inputvalue.Text = "" end
		if option.selectOnFocus then
			pcall(function()
				inputvalue.SelectionStart = 1
				inputvalue.CursorPosition = #inputvalue.Text + 1
			end)
		end
		ensureBoxKeys()
		boxKeys.active = onKey
		if option.numeric and not TOUCH then lockScroll(parent, true) end --lăn chuột để tăng / giảm, không cuộn window
		refreshCounter()
		fireEvent(option, "focus")
		updateSuggest()
	end)

	inputvalue.FocusLost:Connect(function(enter)
		focused = false
		focusM:Goal(0)
		if boxKeys.active == onKey then boxKeys.active = nil end
		if option.numeric then lockScroll(parent, false) end
		refreshCounter()
		fireEvent(option, "blur", inputvalue.Text)
		if option.destroyed then return end
		touched = true
		if multiline then enter = false end
		local function finish()
			if option.destroyed then return end
			closeSuggest()
			local ok = boxCommit(option, inputvalue.Text, enter, false, true, false)
			if ok and enter and option.clearOnSubmit then
				option:SetValue("", true)
			end
		end
		if enter and sg.cursor and sg.shown[sg.cursor] then
			inputvalue.Text = sg.shown[sg.cursor]
			finish()
		elseif sg.opt.open then
			task.delay(0.1, function()
				if not sg.picked then finish() end
			end)
		else
			finish()
		end
	end)

	interact(main, function(h)
		if disabled then h = false end
		hoverM:Goal(h and 1 or 0)
	end)
	main.Activated:Connect(function()
		if disabled or focused then return end
		pcall(function() inputvalue:CaptureFocus() end)
	end)
	if option.numeric then
		main.MouseWheelForward:Connect(function() if focused then stepBy(1) end end)
		main.MouseWheelBackward:Connect(function() if focused then stepBy(-1) end end)
	end
	attachTooltip(main, option)
	onTheme(function()
		refreshMessage(true)
		refreshCounter()
		paintRows()
	end)

	option._ui = {
		refresh = function()
			inputvalue.PlaceholderText = tostring(option.placeholder or "")
			layout()
			refreshMask()
			refreshMessage()
			paint()
		end,
		value = function(force)
			if focused and not force then return end
			setInputText(option.numeric and numberText(option, option.value) or tostring(option.value))
			refreshSteppers()
		end,
		input = function() return inputvalue.Text end,
		error = function() refreshMessage() end,
		icon = function()
			buildIcon()
			layout()
			paint()
		end,
		password = function()
			masked = option.password == true
			if acts.eye then buildAct(acts.eye) end
			layout()
			refreshMask()
		end,
		suggest = function()
			if option.suggestions then updateSuggest() else closeSuggest() end
		end,
		readonly = function()
			applyEditable()
			layout()
		end,
		disabled = function(state)
			disabled = state
			disM:Goal(state and 1 or 0)
			applyEditable()
			if state then
				hoverM:Goal(0)
				closeSuggest()
				pcall(function() inputvalue:ReleaseFocus() end)
			end
			layout()
		end,
		visible = function()
			root.Visible = option.visible
			if not option.visible then
				hideTip()
				closeSuggest()
			end
		end,
		focus = function()
			if not disabled then pcall(function() inputvalue:CaptureFocus() end) end
		end,
		blur = function()
			pcall(function() inputvalue:ReleaseFocus() end)
		end,
		focused = function() return focused end,
		destroy = function()
			liveToken = liveToken + 1
			stopSpin()
			if option.numeric then lockScroll(parent, false) end
			if boxKeys.active == onKey then boxKeys.active = nil end
			closeSuggest()
			if sg.wrapper then sg.wrapper:Destroy() end
			hideTip()
			root:Destroy()
		end,
	}

	applyEditable()
	layout()
	refreshMask()
	refreshMessage(true)
	refreshSteppers()
	paint()
end

--============================== COLOR: DỮ LIỆU + API ==============================
--AddColor({
--  text, icon, color (Color3 | {r, g, b} | "#RRGGBB" | "#RRGGBBAA"), default (màu cho nút Reset), flag, callback(color [, alpha]), tooltip,
--  alpha = true | số 0..1 (bật kênh trong suốt; callback nhận thêm alpha; flag "<flag>_alpha"), transparency (kiểu 0 = đặc),
--  live = false (chỉ áp dụng khi bấm Apply; mặc định áp dụng ngay khi kéo),
--  palette = {Color3, "#hex", ...} | false (bảng màu có sẵn), mode = "HEX" | "RGB" | "HSV" (tab nhập mặc định),
--  rainbow = true (bật cầu vồng ngay), rainbowSpeed (giây / vòng, mặc định 5), rainbowRate (lần cập nhật / giây, mặc định 30),
--  showHex = true (hiện mã hex cạnh ô màu), disabled, visible, labels = {...}
--})
--Màu gần đây dùng chung cho mọi bảng chọn màu; Undo nhớ 30 bước.
local COLOR_PRESETS = {
	"#FF4D4D", "#FF8A3D", "#FFC83D", "#C6E04A", "#4ADE80", "#2DD4BF", "#38BDF8", "#6366F1", "#A855F7", "#F472B6",
	"#FFFFFF", "#D4D4D8", "#A1A1AA", "#71717A", "#3F3F46", "#18181B", "#000000", "#991B1B", "#166534", "#1D4ED8",
}

local recentColors = {}
local colorPopups = {} --các bảng chọn màu đang tồn tại (để làm mới hàng "gần đây")
local rainbowActive, rainbowHub = {}, {}

local function pushRecent(c)
	for i = #recentColors, 1, -1 do
		if sameColor(recentColors[i], c) then table.remove(recentColors, i) end
	end
	table.insert(recentColors, 1, c)
	while #recentColors > 10 do table.remove(recentColors) end
	for p in next, colorPopups do
		pcall(p.refreshRecent)
	end
end

local function colorSnapshot(option)
	return {c = option.color, a = option.alpha, h = option._h, s = option._s, v = option._v}
end

local function colorPush(option, snap)
	local hist = option._history
	local last = hist[#hist]
	if last and last.c == snap.c and last.a == snap.a then return end
	hist[#hist + 1] = snap
	if #hist > 30 then table.remove(hist, 1) end
end

--hsv = {h, s, v} (gợi ý, giữ nguyên hue khi màu xám); source: "popup" | "api" | "rainbow" | "undo"
local function colorCommit(option, color, alpha, hsv, silent, source)
	if option.destroyed then return false end
	if not option.alphaEnabled then alpha = 1 end
	alpha = c01(alpha == nil and option.alpha or alpha)
	local h, s, v
	if hsv then
		h, s, v = hsv[1], hsv[2], hsv[3]
	else
		h, s, v = Color3.toHSV(color)
		if v <= 0.0001 then
			h, s = option._h, option._s
		elseif s <= 0.0001 then
			h = option._h
		end
	end
	local oldColor, oldAlpha = option.color, option.alpha
	option.color, option.alpha = color, alpha
	option._h, option._s, option._v = h, s, v
	local changed = color ~= oldColor or alpha ~= oldAlpha
	library.flags[option.flag] = color
	if option.alphaEnabled then
		library.flags[option.flag .. "_alpha"] = alpha
	end
	if option._ui then option._ui.update(source) end
	if not silent and changed then
		if option.alphaEnabled then
			safeCall("callback", option.callback, color, alpha)
		else
			safeCall("callback", option.callback, color)
		end
		fireListeners(option, color, alpha)
	end
	return changed
end

local function ensureRainbowHub()
	if rainbowHub.hooked then return end
	rainbowHub.hooked = true
	bind(runService.Heartbeat, function()
		if not next(rainbowActive) then return end
		local now = os.clock()
		for opt in next, rainbowActive do
			if opt.destroyed then
				rainbowActive[opt] = nil
			else
				local interval = 1 / math.clamp(tonumber(opt.rainbowRate) or 30, 1, 120)
				if now - (opt._rbLast or 0) >= interval then
					opt._rbLast = now
					local speed = math.max(0.2, tonumber(opt.rainbowSpeed) or 5)
					local h = (now / speed + (opt._rbPhase or 0)) % 1
					colorCommit(opt, Color3.fromHSV(h, opt._s, opt._v), opt.alpha, {h, opt._s, opt._v}, false, "rainbow")
				end
			end
		end
	end)
end

local function colorInit(option)
	local c, ca = toColor3(option.color or option.Color, nil)
	if not c then c = Color3.new(1, 1, 1) end
	local a, tr = option.alpha, option.transparency
	option.alphaEnabled = (a ~= nil and a ~= false) or tr ~= nil
	local av = ca or 1
	if type(a) == "number" then
		av = a
	elseif type(tr) == "number" then
		av = 1 - tr
	end
	option.color = c
	option.alpha = option.alphaEnabled and c01(av) or 1
	option._h, option._s, option._v = Color3.toHSV(c)
	option._initialColor, option._initialAlpha = c, option.alpha
	if option.default ~= nil then
		local dc, da = toColor3(option.default, nil)
		if dc then option._defaultColor, option._defaultAlpha = dc, da end
	end
	option._history = {}
	option.live = option.live ~= false
	option.rainbowSpeed = tonumber(option.rainbowSpeed) or 5
	local mode = string.upper(tostring(option.mode or "HEX"))
	option.mode = (mode == "RGB" or mode == "HSV") and mode or "HEX"
	option.open = false
end

local function colorApi(option)
	function option:SetColor(c, silent)
		if self.destroyed then return end
		local col, a = toColor3(c, nil)
		if not col then return end
		if self.rainbow then self:SetRainbow(false, nil, true) end
		colorCommit(self, col, a or self.alpha, nil, silent, "api")
	end
	function option:GetColor() return self.color end
	function option:SetValue(c, silent) self:SetColor(c, silent) end --cùng tên với các control khác
	function option:GetValue() return self.color, self.alpha end
	function option:GetDefault() return self._defaultColor or self._initialColor, self._defaultAlpha or self._initialAlpha end
	--chuỗi "#RRGGBB[AA]" để lưu config bằng JSON; nạp lại bằng SetColor / SetHex
	function option:Serialize()
		return "#" .. hexOf(self.color, self.alphaEnabled and self.alpha or nil)
	end
	function option:SetAlpha(a, silent)
		if self.destroyed or not self.alphaEnabled then return end
		a = tonumber(a)
		if not a then return end
		colorCommit(self, self.color, a, {self._h, self._s, self._v}, silent, "api")
	end
	function option:GetAlpha() return self.alpha end
	function option:GetTransparency() return 1 - self.alpha end
	function option:SetHSV(h, s, v, silent)
		if self.destroyed then return end
		h, s, v = tonumber(h), tonumber(s), tonumber(v)
		if not (h and s and v) then return end
		if h > 1 then h = h / 360 end --cho phép nhập độ (0..360)
		h = math.min(c01(h), 0.9999)
		s, v = c01(s), c01(v)
		if self.rainbow then self:SetRainbow(false, nil, true) end
		colorCommit(self, Color3.fromHSV(h, s, v), self.alpha, {h, s, v}, silent, "api")
	end
	function option:GetHSV() return self._h, self._s, self._v end
	function option:SetRGB(r, g, b, silent)
		r, g, b = tonumber(r), tonumber(g), tonumber(b)
		if not (r and g and b) then return end
		self:SetColor(Color3.fromRGB(math.clamp(r, 0, 255), math.clamp(g, 0, 255), math.clamp(b, 0, 255)), silent)
	end
	function option:GetRGB() return rgb8(self.color) end
	function option:SetHex(text, silent)
		local c, a = parseHex(text)
		if not c or self.destroyed then return false end
		if self.rainbow then self:SetRainbow(false, nil, true) end
		colorCommit(self, c, (a and self.alphaEnabled) and a or self.alpha, nil, silent, "api") --màu + alpha trong một lần
		return true
	end
	function option:GetHex(withHash, withAlpha)
		return (withHash and "#" or "") .. hexOf(self.color, withAlpha and self.alphaEnabled and self.alpha or nil)
	end
	function option:Copy()
		return clipboardSet("#" .. hexOf(self.color, self.alphaEnabled and self.alpha or nil))
	end
	function option:SetDefault(c, a)
		local col = toColor3(c, nil)
		if col then self._defaultColor, self._defaultAlpha = col, a end
	end
	function option:Reset(silent)
		if self.destroyed then return end
		local c = self._defaultColor or self._initialColor
		local a = self._defaultAlpha or self._initialAlpha
		if self.rainbow then self:SetRainbow(false, nil, true) end
		local snap = colorSnapshot(self)
		if colorCommit(self, c, a, nil, silent, "api") then colorPush(self, snap) end
	end
	function option:Undo()
		if self.destroyed then return false end
		local hist = self._history
		local snap = table.remove(hist)
		while snap and snap.c == self.color and snap.a == self.alpha do
			snap = table.remove(hist)
		end
		if not snap then return false end
		if self.rainbow then self:SetRainbow(false, nil, true) end
		colorCommit(self, snap.c, snap.a, {snap.h, snap.s, snap.v}, false, "undo")
		return true
	end
	function option:CanUndo() return #self._history > 0 end
	function option:ClearHistory()
		self._history = {}
		if self._ui then self._ui.update("api") end
	end

	--cầu vồng: hue chạy theo thời gian, S / V giữ nguyên (kéo S / V / alpha vẫn chỉnh được).
	--Tắt cầu vồng thì trả về màu trước đó (restore = false hoặc option.rainbowRestore = false để giữ màu hiện tại).
	function option:SetRainbow(state, speed, noRestore)
		if self.destroyed then return end
		if tonumber(speed) then self.rainbowSpeed = math.max(0.2, tonumber(speed)) end
		state = state and true or false
		if state == (self.rainbow == true) then return end
		self.rainbow = state
		if state then
			self._rbBefore = colorSnapshot(self)
			if self._s < 0.05 or self._v < 0.05 then self._s, self._v = 1, 1 end
			self._rbPhase = self._h - os.clock() / math.max(0.2, tonumber(self.rainbowSpeed) or 5)
			self._rbLast = 0
			rainbowActive[self] = true
			ensureRainbowHub()
		else
			rainbowActive[self] = nil
			local before = self._rbBefore
			self._rbBefore = nil
			if before and not noRestore and self.rainbowRestore ~= false then
				colorCommit(self, before.c, before.a, {before.h, before.s, before.v}, false, "api")
			end
		end
		if self._ui then self._ui.rainbow() end
	end
	function option:IsRainbow() return self.rainbow == true end
	function option:SetRainbowSpeed(seconds)
		if tonumber(seconds) then
			local old = math.max(0.2, tonumber(self.rainbowSpeed) or 5)
			local new = math.max(0.2, tonumber(seconds))
			if self.rainbow then --giữ nguyên hue hiện tại khi đổi tốc độ
				self._rbPhase = self._h - os.clock() / new
			end
			self.rainbowSpeed = new
		end
	end

	function option:SetAlphaEnabled(state)
		if self.destroyed then return end
		state = state and true or false
		if state == self.alphaEnabled then return end
		self.alphaEnabled = state
		if not state then
			self.alpha = 1
			library.flags[self.flag .. "_alpha"] = nil
		end
		colorCommit(self, self.color, self.alpha, {self._h, self._s, self._v}, true, "api")
		if self._ui then self._ui.alphaMode() end
	end
	function option:IsAlphaEnabled() return self.alphaEnabled == true end
	function option:SetPalette(list)
		self.palette = list
		if self._ui then self._ui.palette() end
	end
	function option:SetLive(state)
		self.live = state ~= false
		if self._ui then self._ui.update("api") end
	end
	function option:SetShowHex(state)
		self.showHex = state and true or false
		if self._ui then self._ui.hex() end
	end

	function option:SetText(text)
		self.text = tostring(text)
		if self._ui then self._ui.text() end
	end
	function option:GetText() return self.text end
	function option:SetIcon(icon)
		self.icon = icon
		if self._ui then self._ui.icon() end
	end
	function option:SetTooltip(text) self.tooltip = text end
	function option:SetCallback(fn)
		if typeof(fn) == "function" then self.callback = fn end
	end
	function option:Fire()
		if self.destroyed then return end
		if self.alphaEnabled then
			safeCall("callback", self.callback, self.color, self.alpha)
		else
			safeCall("callback", self.callback, self.color)
		end
		fireListeners(self, self.color, self.alpha)
	end
	function option:SetDisabled(state)
		if self.destroyed then return end
		self.disabled = state and true or false
		if self._ui then self._ui.disabled(self.disabled) end
	end
	function option:IsDisabled() return self.disabled == true end
	function option:SetVisible(state)
		if self.destroyed then return end
		self.visible = state ~= false
		if self._ui then self._ui.visible() end
	end
	function option:IsVisible() return self.visible ~= false end
	function option:Open() end
	function option:Close() end
	function option:Toggle()
		if self.open then self:Close() else self:Open() end
	end
	function option:IsOpen() return self.open == true end
	function option:Destroy()
		if self.destroyed then return end
		if self.open then self:Close() end
		self.destroyed = true
		rainbowActive[self] = nil
		library.flags[self.flag] = nil
		library.flags[self.flag .. "_alpha"] = nil
		if self._ui then self._ui.destroy() end
	end
	function option:OnChanged(fn) return addListener(self, fn) end
	function option:OnRelease(fn) return addEvent(self, "release", fn) end
	function option:OnOpen(fn) return addEvent(self, "open", fn) end
	function option:OnClose(fn) return addEvent(self, "close", fn) end
	setmetatable(option, {__newindex = function(t, i, v)
		if i == "Text" then
			option:SetText(v)
		else
			rawset(t, i, v)
		end
	end})
end

--============================== COLOR: BẢNG CHỌN MÀU ==============================
--[[ GIAO DIỆN MỚI "COLOR STUDIO"
	- Đầu bảng: dải xem trước lớn (bấm để sao chép mã), có nút tròn "Was" để quay về màu lúc mở bảng.
	- Cả tấm bảng được nhuộm nhẹ bởi màu đang chọn (bloom), vùng SV có con trỏ dạng kính ngắm.
	- Thanh Hue / Alpha nằm DỌC bên phải vùng SV, núm kéo hình viên thuốc.
	- Chế độ HEX / RGB / HSV là tab chữ có gạch chân trượt; ô nhập là viên thuốc có thẻ kênh màu (R G B...).
	- Bảng màu có sẵn + màu gần đây là các chấm tròn; hàng nút dưới cùng là nút "ma" (không viền).
	Logic (undo, live / apply, rainbow, recent, palette, API) giữ nguyên. ]]
local function createColorPopup(option, rowUi)
	local W = WIDTH
	local PADX = 12
	local IW = W - PADX * 2
	local wrapper, body, scale = createPopup(W, 300)
	local cur = {h = option._h, s = option._s, v = option._v, a = option.alpha}
	local mode = option.mode
	local popup = {}
	local origin = {c = option.color, a = option.alpha}
	local fieldH = library._pick(32, 28, 28)
	local btnH = library._pick(32, 28, 28)
	local tabH = library._pick(28, 22, 22)
	local barW = library._pick(18, 14, 14) --bề rộng thanh Hue / Alpha dọc
	local barGap = 10
	local K = library._pick(20, 16, 16) --đường kính con trỏ SV
	local HERO_H = library._pick(50, 46, 44)
	local hasAlpha = option.alphaEnabled
	local totalH = 300
	local fieldsY = 0
	local copied = false
	local userSet, dragSet, applyColor, commitFromCur, finishUser

	local function isLive()
		return option.live ~= false or option.rainbow == true
	end
	local function round(obj)
		return library:Create("UICorner", {CornerRadius = UDim.new(0.5, 0), Parent = obj})
	end
	local function seq(a, b)
		return NumberSequence.new(a, b)
	end
	local WHITE = Color3.new(1, 1, 1)

	--============ nền nhuộm màu (bloom) ============
	local bloom = library:Create("Frame", {
		Name = "Bloom",
		Size = UDim2.new(1, 0, 0, 190),
		BackgroundColor3 = Color3.fromHSV(cur.h, cur.s, cur.v),
		Parent = body
	})
	corner(bloom, 10)
	library:Create("UIGradient", {Rotation = 90, Transparency = seq(0.8, 1), Parent = bloom})

	--============ dải xem trước (hero) ============
	local hero = library:Create("TextButton", {
		Name = "Hero",
		Position = UDim2.new(0, PADX, 0, PADX),
		Size = UDim2.new(0, IW, 0, HERO_H),
		BackgroundTransparency = 1,
		Parent = body
	})
	local heroBase, heroFill
	if hasAlpha then
		heroBase = library:Create("Frame", {
			Name = "Checker",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = Color3.fromRGB(212, 212, 212),
			Parent = hero
		})
		corner(heroBase, 12)
		--nền caro: bỏ các ô nằm trong 4 góc bo (Roblox không cắt ô con theo UICorner)
		local cell = 8
		for r = 0, math.ceil(HERO_H / cell) - 1 do
			for c = 0, math.ceil(IW / cell) - 1 do
				if (r + c) % 2 == 0 then
					local x, y = c * cell, r * cell
					local cw, chh = math.min(cell, IW - x), math.min(cell, HERO_H - y)
					local inX = x < 12 or x + cw > IW - 12
					local inY = y < 12 or y + chh > HERO_H - 12
					if not (inX and inY) then
						library:Create("Frame", {
							Position = UDim2.new(0, x, 0, y),
							Size = UDim2.new(0, cw, 0, chh),
							BackgroundColor3 = Color3.fromRGB(150, 150, 150),
							Parent = heroBase
						})
					end
				end
			end
		end
		heroFill = library:Create("Frame", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = Color3.fromHSV(cur.h, cur.s, cur.v),
			Parent = heroBase
		})
		corner(heroFill, 12)
	else
		heroBase = library:Create("Frame", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = Color3.fromHSV(cur.h, cur.s, cur.v),
			Parent = hero
		})
		corner(heroBase, 12)
		heroFill = heroBase
	end
	local heroLine = stroke(heroBase, WHITE, 1, 0.86)
	local gloss = library:Create("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = WHITE,
		Parent = hero
	})
	corner(gloss, 12)
	library:Create("UIGradient", {Rotation = 120, Transparency = seq(0.82, 1), Parent = gloss})
	local vignette = library:Create("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(0, 0, 0),
		Parent = hero
	})
	corner(vignette, 12)
	library:Create("UIGradient", {Rotation = 90, Transparency = seq(1, 0.78), Parent = vignette})

	local WAS = HERO_H - 24
	local heroHex = library:Create("TextLabel", {
		Position = UDim2.new(0, 14, 0.5, -15),
		Size = UDim2.new(1, -(14 + 12 + WAS + 8), 0, 17),
		BackgroundTransparency = 1,
		Text = "",
		TextSize = 15,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = hero
	})
	local heroSub = library:Create("TextLabel", {
		Position = UDim2.new(0, 14, 0.5, 4),
		Size = UDim2.new(1, -(14 + 12 + WAS + 8), 0, 12),
		BackgroundTransparency = 1,
		Text = "",
		TextSize = 10,
		Font = Enum.Font.GothamMedium,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = hero
	})

	--nút tròn "Was": màu lúc mở bảng, bấm để quay về
	local wasBtn = library:Create("TextButton", {
		Name = "Was",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 6),
		Size = UDim2.new(0, WAS, 0, WAS),
		BackgroundColor3 = origin.c,
		Parent = hero
	})
	round(wasBtn)
	stroke(wasBtn, WHITE, 2, 0.15)
	local wasLbl = library:Create("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(1, -12 - WAS / 2, 0, 6 + WAS + 2),
		Size = UDim2.new(0, 44, 0, 10),
		BackgroundTransparency = 1,
		Text = labelOf(option, "was", "Was"),
		TextSize = 9,
		Font = Enum.Font.GothamBold,
		Parent = hero
	})

	--============ vùng chọn saturation / value ============
	local svH = library._pick(120, 104, 100)
	local SVW = IW - (barW + barGap) * (hasAlpha and 2 or 1)
	local sv = library:Create("Frame", {
		Name = "SV",
		Position = UDim2.new(0, PADX, 0, 0),
		Size = UDim2.new(0, SVW, 0, svH),
		BackgroundColor3 = Color3.fromHSV(cur.h, 1, 1),
		Parent = body
	})
	corner(sv, 10)
	local white = library:Create("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = WHITE,
		Parent = sv
	})
	corner(white, 10)
	library:Create("UIGradient", {Transparency = seq(0, 1), Rotation = 0, Parent = white})
	local black = library:Create("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(0, 0, 0),
		Parent = sv
	})
	corner(black, 10)
	library:Create("UIGradient", {Transparency = seq(1, 0), Rotation = 90, Parent = black})
	stroke(sv, WHITE, 1, 0.88)

	--con trỏ dạng kính ngắm: vòng ngoài tối + vòng trắng + chấm giữa; kéo thì phóng to và đổ màu
	local svDark = library:Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(cur.s, 0, 1 - cur.v, 0),
		Size = UDim2.new(0, K + 5, 0, K + 5),
		BackgroundTransparency = 1,
		Parent = sv
	})
	round(svDark)
	stroke(svDark, Color3.new(0, 0, 0), 1, 0.45)
	local svKnob = library:Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(cur.s, 0, 1 - cur.v, 0),
		Size = UDim2.new(0, K, 0, K),
		BackgroundColor3 = Color3.fromHSV(cur.h, cur.s, cur.v),
		BackgroundTransparency = 1,
		Parent = sv
	})
	round(svKnob)
	stroke(svKnob, WHITE, 2, 0)
	local svDot = library:Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 4, 0, 4),
		BackgroundColor3 = WHITE,
		Parent = svKnob
	})
	round(svDot)
	local knobM = motor(0, function(v)
		local t = c01(v)
		local k = math.floor(K + 6 * t + 0.5)
		svKnob.Size = UDim2.new(0, k, 0, k)
		svDark.Size = UDim2.new(0, k + 5, 0, k + 5)
		svKnob.BackgroundTransparency = 1 - 0.9 * t
		svDot.BackgroundTransparency = t
	end, 26, 0.8)

	--============ thanh hue (dọc) ============
	local function pillKnob(track)
		local k = library:Create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.new(0, barW + 8, 0, library._pick(12, 10, 10)),
			BackgroundColor3 = WHITE,
			Parent = track
		})
		round(k)
		stroke(k, WHITE, 2, 0)
		stroke(k, Color3.new(0, 0, 0), 1, 1) --giữ chỗ để đồng bộ độ dày khi thay đổi theme
		return k
	end
	local hue = library:Create("Frame", {
		Name = "Hue",
		Size = UDim2.new(0, barW, 0, svH),
		BackgroundColor3 = WHITE,
		Parent = body
	})
	round(hue)
	local keypoints = {}
	for i = 0, 6 do
		keypoints[#keypoints + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i == 6 and 0 or i / 6, 1, 1))
	end
	library:Create("UIGradient", {Color = ColorSequence.new(keypoints), Rotation = 90, Parent = hue})
	local hueKnob = pillKnob(hue)
	hueKnob.Position = UDim2.new(0.5, 0, cur.h, 0)
	hueKnob.BackgroundColor3 = Color3.fromHSV(cur.h, 1, 1)

	--============ thanh alpha (dọc, nền caro) ============
	local alphaBase, alphaFill, alphaKnob
	if hasAlpha then
		alphaBase = library:Create("Frame", {
			Name = "Alpha",
			Size = UDim2.new(0, barW, 0, svH),
			BackgroundColor3 = Color3.fromRGB(212, 212, 212),
			ClipsDescendants = true,
			Parent = body
		})
		round(alphaBase)
		local cell = math.max(5, math.floor(barW / 2))
		local cols, rows = math.ceil(barW / cell), math.ceil(svH / cell)
		for r = 0, rows - 1 do
			for c = 0, cols - 1 do
				if (r + c) % 2 == 0 then
					local x, y = c * cell, r * cell
					local cw, chh = math.min(cell, barW - x), math.min(cell, svH - y)
					if y >= barW / 2 and y + chh <= svH - barW / 2 then --bỏ ô nằm ở hai đầu bo tròn
						library:Create("Frame", {
							Position = UDim2.new(0, x, 0, y),
							Size = UDim2.new(0, cw, 0, chh),
							BackgroundColor3 = Color3.fromRGB(150, 150, 150),
							Parent = alphaBase
						})
					end
				end
			end
		end
		alphaFill = library:Create("Frame", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = Color3.fromHSV(cur.h, cur.s, cur.v),
			Parent = alphaBase
		})
		round(alphaFill)
		library:Create("UIGradient", {Transparency = seq(0, 1), Rotation = 90, Parent = alphaFill})
		alphaKnob = pillKnob(alphaBase)
		alphaKnob.Position = UDim2.new(0.5, 0, 1 - cur.a, 0)
		alphaKnob.BackgroundColor3 = Color3.fromHSV(cur.h, cur.s, cur.v)
	end

	--============ tab HEX / RGB / HSV (chữ + gạch chân trượt) ============
	local tabs = library:Create("Frame", {
		Size = UDim2.new(0, IW, 0, tabH),
		BackgroundTransparency = 1,
		Parent = body
	})
	library:Create("Frame", {
		Position = UDim2.new(0, 0, 1, -1),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.93,
		Parent = tabs
	})
	local tw = IW / 3
	local tabInd = library:Create("Frame", {
		Size = UDim2.new(0, 22, 0, 2),
		BackgroundColor3 = WHITE,
		Parent = tabs
	})
	corner(tabInd, 1)
	accentGradient(tabInd, 0)
	local modes = {"HEX", "RGB", "HSV"}
	local modeIndex = 1
	for i, m in ipairs(modes) do
		if m == mode then modeIndex = i end
	end
	local tabM = motor(modeIndex - 1, function(v)
		tabInd.Position = UDim2.new(0, v * tw + (tw - 22) / 2, 1, -2)
	end, 22, 1)
	local tabBtns = {}
	local setMode
	for i, m in ipairs(modes) do
		local b = library:Create("TextButton", {
			Position = UDim2.new(0, (i - 1) * tw, 0, 0),
			Size = UDim2.new(0, tw, 1, -2),
			BackgroundTransparency = 1,
			Text = labelOf(option, string.lower(m), m),
			TextSize = 11,
			Font = Enum.Font.GothamBold,
			TextColor3 = theme.SubText,
			Parent = tabs
		})
		b.Activated:Connect(function() setMode(m) end)
		tabBtns[m] = b
	end

	--============ ô nhập (viên thuốc có thẻ kênh) ============
	local fields = {}
	local function makeField(letter, onCommit, badgeColor)
		local holder = library:Create("Frame", {
			Size = UDim2.new(0, 40, 0, fieldH),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.94,
			Visible = false,
			Parent = body
		})
		corner(holder, 9)
		local st = stroke(holder, WHITE, 1, 0.92)
		local bw = 16
		local badge = library:Create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 5, 0.5, 0),
			Size = UDim2.new(0, bw, 0, 16),
			BackgroundColor3 = badgeColor or WHITE,
			BackgroundTransparency = 0.12,
			Parent = holder
		})
		corner(badge, 5)
		library:Create("TextLabel", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			Text = letter,
			TextSize = 9,
			Font = Enum.Font.GothamBold,
			TextColor3 = Color3.fromRGB(12, 12, 12),
			Parent = badge
		})
		local box = library:Create("TextBox", {
			Position = UDim2.new(0, 5 + bw + 5, 0, 0),
			Size = UDim2.new(1, -(5 + bw + 5 + 4), 1, 0),
			BackgroundTransparency = 1,
			Text = "",
			TextSize = 12,
			Font = Enum.Font.GothamSemibold,
			TextXAlignment = Enum.TextXAlignment.Left,
			ClearTextOnFocus = false,
			ClipsDescendants = true,
			Parent = holder
		})
		local f = {holder = holder, box = box, stroke = st, badge = badge}
		box.Focused:Connect(function()
			tween(st, 0.15, {Color = theme.Accent, Transparency = 0})
			holder.BackgroundTransparency = 0.9
			pcall(function()
				box.SelectionStart = 1
				box.CursorPosition = #box.Text + 1
			end)
		end)
		box.FocusLost:Connect(function()
			tween(st, 0.15, {Color = WHITE, Transparency = 0.92})
			holder.BackgroundTransparency = 0.94
			if not option.disabled then onCommit(box.Text) end
		end)
		function f.set(t)
			if not box:IsFocused() then box.Text = t end
		end
		fields[#fields + 1] = f
		return f
	end

	local function numberOf(text)
		return tonumber((string.gsub(trimStr(text), "[%%°]", "")))
	end

	--chạy lại nhiều thứ nên khai báo trước
	local refreshFields

	local hexF = makeField("#", function(text)
		local c, a = parseHex(text)
		if not c then
			refreshFields()
			return
		end
		applyColor(c, hasAlpha and a or nil)
	end, Color3.fromRGB(230, 230, 230))
	local rF = makeField("R", function(text)
		local n = numberOf(text)
		if not n then refreshFields() return end
		local r, g, b = rgb8(Color3.fromHSV(cur.h, cur.s, cur.v))
		applyColor(Color3.fromRGB(math.clamp(math.floor(n + 0.5), 0, 255), g, b))
	end, Color3.fromRGB(255, 99, 99))
	local gF = makeField("G", function(text)
		local n = numberOf(text)
		if not n then refreshFields() return end
		local r, g, b = rgb8(Color3.fromHSV(cur.h, cur.s, cur.v))
		applyColor(Color3.fromRGB(r, math.clamp(math.floor(n + 0.5), 0, 255), b))
	end, Color3.fromRGB(88, 214, 141))
	local bF = makeField("B", function(text)
		local n = numberOf(text)
		if not n then refreshFields() return end
		local r, g, b = rgb8(Color3.fromHSV(cur.h, cur.s, cur.v))
		applyColor(Color3.fromRGB(r, g, math.clamp(math.floor(n + 0.5), 0, 255)))
	end, Color3.fromRGB(96, 165, 250))
	local hF = makeField("H", function(text)
		local n = numberOf(text)
		if not n then refreshFields() return end
		userSet(math.min(((n % 360) + 360) % 360 / 360, 0.9999), cur.s, cur.v)
	end)
	local sF = makeField("S", function(text)
		local n = numberOf(text)
		if not n then refreshFields() return end
		userSet(cur.h, c01(n / 100), cur.v)
	end)
	local vF = makeField("V", function(text)
		local n = numberOf(text)
		if not n then refreshFields() return end
		userSet(cur.h, cur.s, c01(n / 100))
	end)
	local aF = hasAlpha and makeField("A", function(text)
		local n = numberOf(text)
		if not n then refreshFields() return end
		userSet(cur.h, cur.s, cur.v, c01(n / 100))
	end, Color3.fromRGB(200, 200, 200)) or nil

	refreshFields = function()
		local c = Color3.fromHSV(cur.h, cur.s, cur.v)
		local r, g, b = rgb8(c)
		hexF.set(hexOf(c, hasAlpha and cur.a or nil))
		rF.set(tostring(r))
		gF.set(tostring(g))
		bF.set(tostring(b))
		hF.set(tostring(math.floor(cur.h * 360 + 0.5) % 360))
		sF.set(tostring(math.floor(cur.s * 100 + 0.5)))
		vF.set(tostring(math.floor(cur.v * 100 + 0.5)))
		if aF then aF.set(tostring(math.floor(cur.a * 100 + 0.5))) end
		--thẻ H / S / V đổi theo màu đang chọn
		hF.badge.BackgroundColor3 = Color3.fromHSV(cur.h, 1, 1)
		sF.badge.BackgroundColor3 = c:Lerp(WHITE, 0.45)
		vF.badge.BackgroundColor3 = c:Lerp(Color3.new(0, 0, 0), 0.35):Lerp(WHITE, 0.25)
	end

	local function layoutFields()
		for _, f in ipairs(fields) do f.holder.Visible = false end
		if mode == "HEX" then
			hexF.holder.Visible = true
			hexF.holder.Position = UDim2.new(0, PADX, 0, fieldsY)
			hexF.holder.Size = UDim2.new(0, IW, 0, fieldH)
		else
			local list = mode == "RGB" and {rF, gF, bF} or {hF, sF, vF}
			if aF then list[#list + 1] = aF end
			local n = #list
			local w = math.floor((IW - (n - 1) * 4) / n)
			for i, f in ipairs(list) do
				f.holder.Visible = true
				f.holder.Position = UDim2.new(0, PADX + (i - 1) * (w + 4), 0, fieldsY)
				f.holder.Size = UDim2.new(0, w, 0, fieldH)
			end
		end
	end

	local function paintTabs()
		for _, m in ipairs(modes) do
			tabBtns[m].TextColor3 = m == mode and theme.Text or theme.SubText
		end
	end

	setMode = function(m)
		mode = m
		option.mode = m
		for i, name in ipairs(modes) do
			if name == m then tabM:Goal(i - 1) end
		end
		paintTabs()
		layoutFields()
		refreshFields()
	end

	--============ bảng màu có sẵn + màu gần đây (chấm tròn) ============
	local gap = library._pick(7, 6, 6)
	local cols = library._pick(8, 10, 8)
	local sw = math.floor((IW - (cols - 1) * gap) / cols) --chấm tự co giãn cho vừa đúng chiều rộng
	local paletteBtns, recentBtns = {}, {}
	local recentCaption = library:Create("TextLabel", {
		Size = UDim2.new(0, IW, 0, 11),
		BackgroundTransparency = 1,
		Text = labelOf(option, "recent", "Recent"),
		TextSize = 10,
		Font = Enum.Font.GothamBold,
		TextColor3 = theme.Muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		Visible = false,
		Parent = body
	})

	local function swatchButton(col)
		local btn = library:Create("TextButton", {
			Size = UDim2.new(0, sw, 0, sw),
			BackgroundColor3 = col,
			Visible = false,
			Parent = body
		})
		round(btn)
		local st = stroke(btn, WHITE, 1, 0.85)
		local mark = library:Create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.new(0, 6, 0, 6),
			BackgroundColor3 = onColor(col),
			Visible = false,
			Parent = btn
		})
		round(mark)
		local e = {btn = btn, stroke = st, mark = mark, color = col, hover = false}
		interact(btn, function(h)
			e.hover = h
			popup.paletteMark()
		end)
		btn.Activated:Connect(function()
			if not option.disabled then applyColor(col) end
		end)
		return e
	end

	function popup.paletteMark()
		local c = Color3.fromHSV(cur.h, cur.s, cur.v)
		for _, list in ipairs({paletteBtns, recentBtns}) do
			for _, e in ipairs(list) do
				local on = sameColor(e.color, c)
				e.stroke.Color = on and theme.Accent or WHITE
				e.stroke.Thickness = on and 2 or 1
				e.stroke.Transparency = on and 0 or (e.hover and 0.45 or 0.85)
				e.mark.Visible = on
			end
		end
	end

	function popup.rebuildPalette()
		for _, e in ipairs(paletteBtns) do e.btn:Destroy() end
		paletteBtns = {}
		local list = option.palette
		if list == false then return end
		if type(list) ~= "table" then list = COLOR_PRESETS end
		for _, entry in ipairs(list) do
			if #paletteBtns >= cols * 2 then break end
			local col = toColor3(entry, nil)
			if col then paletteBtns[#paletteBtns + 1] = swatchButton(col) end
		end
	end

	function popup.refreshRecent()
		for _, e in ipairs(recentBtns) do e.btn:Destroy() end
		recentBtns = {}
		for i = 1, math.min(#recentColors, cols) do
			recentBtns[#recentBtns + 1] = swatchButton(recentColors[i])
		end
		if option.open then
			popup.relayout()
			popup.paletteMark()
		end
	end

	--============ hàng nút dưới cùng ============
	--nút "ma": không viền, chỉ sáng nền khi rê / nhấn
	local function ghostButton(text)
		local hoverV, pressV = 0, 0
		local ctl = {}
		local btn = library:Create("TextButton", {
			Size = UDim2.new(0, 10, 0, btnH),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 1,
			Parent = body
		})
		corner(btn, 9)
		local label = library:Create("TextLabel", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			Text = text,
			TextSize = 11,
			Font = Enum.Font.GothamSemibold,
			Parent = btn
		})
		local grad = library:Create("UIGradient", {Color = ColorSequence.new(keypoints), Enabled = false, Parent = label})
		local function paint()
			btn.BackgroundTransparency = c01(mix(mix(1, 0.93, hoverV), 0.86, pressV))
			label.TextColor3 = ctl.tint or theme.SubText:Lerp(theme.Text, c01(math.max(hoverV, pressV)))
		end
		local hoverM = motor(0, function(v) hoverV = v; paint() end, 22, 1)
		local pressM = motor(0, function(v) pressV = v; paint() end, 26, 1)
		interact(btn, function(h, d)
			hoverM:Goal(h and 1 or 0)
			pressM:Goal(d and 1 or 0)
		end)
		ctl.button, ctl.label, ctl.paint, ctl.grad = btn, label, paint, grad
		return ctl
	end

	local resetBtn = ghostButton(labelOf(option, "reset", "Reset"))
	local undoBtn = ghostButton(labelOf(option, "undo", "Undo"))
	local rainbowBtn = ghostButton(labelOf(option, "rainbow", "Rainbow"))
	local applyBtn = miniButton(body, labelOf(option, "apply", "Apply"), 0, 0, 10, btnH, true)
	local dividers = {}
	for i = 1, 2 do
		dividers[i] = library:Create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Size = UDim2.new(0, 1, 0, btnH - 12),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.92,
			Parent = body
		})
	end

	function popup.paintButtons()
		undoBtn.label.TextTransparency = option:CanUndo() and 0 or 0.55
		rainbowBtn.tint = option.rainbow and WHITE or nil
		rainbowBtn.grad.Enabled = option.rainbow == true
		rainbowBtn.paint()
		undoBtn.paint()
		applyBtn.button.Visible = not isLive()
	end

	resetBtn.button.Activated:Connect(function()
		if not option.disabled then option:Reset() end
	end)
	undoBtn.button.Activated:Connect(function()
		if not option.disabled then option:Undo() end
	end)
	applyBtn.button.Activated:Connect(function()
		if option.disabled or isLive() then return end
		local snap = colorSnapshot(option)
		commitFromCur()
		finishUser(snap)
	end)
	rainbowBtn.button.Activated:Connect(function()
		if not option.disabled then option:SetRainbow(not option.rainbow) end
	end)

	--============ cập nhật ============
	function popup.refresh()
		local c = Color3.fromHSV(cur.h, cur.s, cur.v)
		local pure = Color3.fromHSV(cur.h, 1, 1)
		sv.BackgroundColor3 = pure
		local p = UDim2.new(cur.s, 0, 1 - cur.v, 0)
		svKnob.Position, svDark.Position = p, p
		svKnob.BackgroundColor3 = c
		hueKnob.Position = UDim2.new(0.5, 0, cur.h, 0)
		hueKnob.BackgroundColor3 = pure
		if alphaBase then
			alphaFill.BackgroundColor3 = c
			alphaKnob.Position = UDim2.new(0.5, 0, 1 - cur.a, 0)
			alphaKnob.BackgroundColor3 = c
		end
		bloom.BackgroundColor3 = c
		heroFill.BackgroundColor3 = c
		heroFill.BackgroundTransparency = hasAlpha and (1 - cur.a) or 0
		--chữ trên dải xem trước đổi sáng / tối theo màu nền (có tính độ trong suốt)
		local shown = hasAlpha and c:Lerp(Color3.fromRGB(22, 22, 22), 1 - cur.a) or c
		local tcol = onColor(shown)
		local r, g, b = rgb8(c)
		heroHex.Text = copied and labelOf(option, "copied", "Copied") or ("#" .. hexOf(c, hasAlpha and cur.a or nil))
		heroHex.TextColor3 = tcol
		local sub = string.format("%d, %d, %d", r, g, b)
		if hasAlpha then sub = sub .. string.format("  •  %d%%", math.floor(cur.a * 100 + 0.5)) end
		heroSub.Text = sub
		heroSub.TextColor3 = tcol
		heroSub.TextTransparency = 0.35
		heroLine.Color = tcol
		wasLbl.TextColor3 = tcol
		wasLbl.TextTransparency = 0.25
		wasBtn.BackgroundColor3 = origin.c
		wasBtn.BackgroundTransparency = hasAlpha and (1 - origin.a) or 0
		refreshFields()
		popup.paletteMark()
		popup.paintButtons()
	end

	function popup.sync(source)
		if not option.open then return end
		if source ~= "popup" then
			cur.h, cur.s, cur.v, cur.a = option._h, option._s, option._v, option.alpha
		end
		popup.refresh()
	end

	--============ bố cục (tính lại mỗi lần mở: màn hình nhỏ thì bỏ bớt bảng màu) ============
	function popup.relayout()
		local avail = screenSize().Y - 24
		local palN = #paletteBtns
		local palRows = math.ceil(palN / cols)
		local palH = palRows > 0 and (palRows * sw + (palRows - 1) * gap) or 0
		local recN = #recentBtns
		local recH = recN > 0 and (13 + sw) or 0
		local live = isLive()
		local footH = live and btnH or (btnH * 2 + 6)

		local function total(svh, showPal, showRec)
			local t = PADX + HERO_H + 10 + svh + 10 + tabH + 8 + fieldH + 10 + footH + PADX
			if showPal and palH > 0 then t = t + 12 + palH end
			if showRec and recH > 0 then t = t + 8 + recH end
			return t
		end
		local svh = library._pick(120, 104, 100)
		local showPal, showRec = true, true
		if total(svh, true, true) > avail then showRec = false end
		if total(svh, true, showRec) > avail then showPal, showRec = false, false end
		local t = total(svh, showPal, showRec)
		if t > avail then svh = math.max(56, svh - (t - avail)) end
		svH = svh

		local y = PADX
		hero.Position = UDim2.new(0, PADX, 0, y)
		y = y + HERO_H + 10
		sv.Position = UDim2.new(0, PADX, 0, y)
		sv.Size = UDim2.new(0, SVW, 0, svh)
		hue.Position = UDim2.new(0, PADX + SVW + barGap, 0, y)
		hue.Size = UDim2.new(0, barW, 0, svh)
		if alphaBase then
			alphaBase.Position = UDim2.new(0, PADX + SVW + barGap + barW + barGap, 0, y)
			alphaBase.Size = UDim2.new(0, barW, 0, svh)
		end
		y = y + svh + 10
		tabs.Position = UDim2.new(0, PADX, 0, y)
		y = y + tabH + 8
		fieldsY = y
		layoutFields()
		y = y + fieldH

		local showPalN = (showPal and palH > 0) and palN or 0
		for i, e in ipairs(paletteBtns) do
			if i <= showPalN then
				local r, c = math.floor((i - 1) / cols), (i - 1) % cols
				e.btn.Visible = true
				e.btn.Position = UDim2.new(0, PADX + c * (sw + gap), 0, y + 12 + r * (sw + gap))
			else
				e.btn.Visible = false
			end
		end
		if showPalN > 0 then y = y + 12 + palH end

		local showRecN = (showRec and recH > 0) and recN or 0
		recentCaption.Visible = showRecN > 0
		for i, e in ipairs(recentBtns) do
			if i <= showRecN then
				e.btn.Visible = true
				e.btn.Position = UDim2.new(0, PADX + (i - 1) * (sw + gap), 0, y + 8 + 13)
			else
				e.btn.Visible = false
			end
		end
		if showRecN > 0 then
			recentCaption.Position = UDim2.new(0, PADX, 0, y + 8)
			y = y + 8 + recH
		end

		y = y + 10
		local w3 = math.floor(IW / 3)
		local rowY = y
		if not live then
			applyBtn.button.Position = UDim2.new(0, PADX, 0, y)
			applyBtn.button.Size = UDim2.new(0, IW, 0, btnH)
			rowY = y + btnH + 6
		end
		local items = {resetBtn, undoBtn, rainbowBtn}
		for i, b in ipairs(items) do
			b.button.Position = UDim2.new(0, PADX + (i - 1) * w3, 0, rowY)
			b.button.Size = UDim2.new(0, i == 3 and (IW - 2 * w3) or w3, 0, btnH)
		end
		for i, d in ipairs(dividers) do
			d.Position = UDim2.new(0, PADX + i * w3, 0, rowY + 6)
		end
		totalH = rowY + btnH + PADX
		wrapper.Size = UDim2.new(0, W, 0, totalH)
		popup.paintButtons()
	end

	--============ thao tác của người dùng ============
	commitFromCur = function()
		colorCommit(option, Color3.fromHSV(cur.h, cur.s, cur.v), cur.a, {cur.h, cur.s, cur.v}, false, "popup")
	end

	--kết thúc một thao tác: nhớ để Undo, thêm vào màu gần đây, báo OnRelease
	finishUser = function(snap)
		if option.color ~= snap.c or option.alpha ~= snap.a then
			colorPush(option, snap)
			pushRecent(option.color)
		end
		fireEvent(option, "release", option.color, option.alpha)
	end

	dragSet = function(h, s, v, a)
		cur.h, cur.s, cur.v = h, s, v
		if a ~= nil then cur.a = c01(a) end
		if option.rainbow then
			option._rbPhase = h - os.clock() / math.max(0.2, tonumber(option.rainbowSpeed) or 5)
		end
		popup.refresh()
		if isLive() then commitFromCur() end
	end

	userSet = function(h, s, v, a)
		if option.disabled then return end
		local snap = colorSnapshot(option)
		dragSet(h, s, v, a)
		if isLive() then finishUser(snap) end
	end

	applyColor = function(col, a)
		local h, s, v = Color3.toHSV(col)
		if v <= 0.0001 then
			h, s = cur.h, cur.s
		elseif s <= 0.0001 then
			h = cur.h
		end
		if option.rainbow then option:SetRainbow(false, nil, true) end
		userSet(math.min(h, 0.9999), s, v, a)
	end

	--bấm dải xem trước: sao chép mã; bấm "Was": quay về màu lúc mở bảng
	hero.Activated:Connect(function()
		if option:Copy() then
			copied = true
			popup.refresh()
			task.delay(1.1, function()
				copied = false
				if not option.destroyed then popup.refresh() end
			end)
		end
	end)
	wasBtn.Activated:Connect(function()
		if not option.disabled then applyColor(origin.c, hasAlpha and origin.a or nil) end
	end)

	--kéo SV / hue / alpha dùng chung bộ kéo của slider
	local function svMove(input)
		local x = c01((input.Position.X - sv.AbsolutePosition.X) / math.max(sv.AbsoluteSize.X, 1))
		local y = c01((input.Position.Y - sv.AbsolutePosition.Y) / math.max(sv.AbsoluteSize.Y, 1))
		dragSet(cur.h, x, 1 - y)
	end
	local function hueMove(input)
		local y = c01((input.Position.Y - hue.AbsolutePosition.Y) / math.max(hue.AbsoluteSize.Y, 1))
		dragSet(math.min(y, 0.9999), cur.s, cur.v)
	end
	local function alphaMove(input)
		local y = c01((input.Position.Y - alphaBase.AbsolutePosition.Y) / math.max(alphaBase.AbsoluteSize.Y, 1))
		dragSet(cur.h, cur.s, cur.v, 1 - y)
	end

	local function beginDrag(mover, isSV, input)
		if option.disabled then return end
		if sliderDrag.active then sliderDrag.active.stop() end
		ensureSliderHooks()
		local snap = colorSnapshot(option)
		option._dragging = true
		if isSV then knobM:Goal(1) end
		sliderDrag.active = {
			input = input,
			move = mover,
			stop = function()
				option._dragging = false
				knobM:Goal(0)
				if isLive() then finishUser(snap) end
			end,
		}
		mover(input)
	end
	sv.InputBegan:Connect(function(input)
		if isPress(input) then beginDrag(svMove, true, input) end
	end)
	hue.InputBegan:Connect(function(input)
		if isPress(input) then beginDrag(hueMove, false, input) end
	end)
	if alphaBase then
		alphaBase.InputBegan:Connect(function(input)
			if isPress(input) then beginDrag(alphaMove, false, input) end
		end)
	end

	--============ mở / đóng ============
	local function repaintStatic()
		paintTabs()
		recentCaption.TextColor3 = theme.Muted
		for _, f in ipairs(fields) do
			f.box.TextColor3 = theme.Text
			if not f.box:IsFocused() then
				f.stroke.Color = WHITE
				f.stroke.Transparency = 0.92
			end
		end
		popup.paletteMark()
		popup.paintButtons()
	end
	onTheme(repaintStatic)

	setupPopup(option, option.main, wrapper, scale, function()
		cur.h, cur.s, cur.v, cur.a = option._h, option._s, option._v, option.alpha
		origin.c, origin.a = option.color, option.alpha
		popup.refreshRecent()
		popup.relayout()
		popup.refresh()
		return W, totalH, -8
	end, function(open)
		if rowUi and rowUi.setSwatchOpen then rowUi.setSwatchOpen(open) end
		if open then
			ensureListKeys()
			listKeys.active = {option = option, key = function(code)
				if code == Enum.KeyCode.Escape then option:Close() end
			end}
		else
			if listKeys.active and listKeys.active.option == option then listKeys.active = nil end
			local a = sliderDrag.active
			if option._dragging and a then
				sliderDrag.active = nil
				a.stop()
			end
			for _, f in ipairs(fields) do
				if f.box:IsFocused() then f.box:ReleaseFocus() end
			end
		end
		fireEvent(option, open and "open" or "close")
	end)

	function popup.destroy()
		colorPopups[popup] = nil
		if option.open then option:Close() end
		wrapper:Destroy()
	end

	colorPopups[popup] = true
	popup.rebuildPalette()
	paintTabs()
	layoutFields()
	refreshFields()
	return popup
end

local function createColor(option, parent, holder)
	local disabled = option.disabled == true or option.Disabled == true
	option.disabled = disabled
	option.visible = option.visible ~= false and option.Visible ~= false
	local hoverV, openV, disV = 0, 0, 0
	local ORB = library._pick(22, 18, 18)
	local CHIP_H = ORB + 8
	local popup, lazyOpen
	local paintOrb, paint
	local WHITE = Color3.new(1, 1, 1)

	option.main = library:Create("TextButton", {
		Name = "Color",
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, ROW_H),
		BackgroundTransparency = 1,
		Visible = option.visible,
		Parent = parent.content
	})
	local main = option.main
	corner(main, 10)
	option.Instance = main

	--vệt màu: khi rê / mở, cả dòng được nhuộm nhẹ bằng màu đang chọn (đậm dần về phía chip)
	local wash = library:Create("Frame", {
		Name = "Wash",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = option.color,
		BackgroundTransparency = 1,
		Parent = main
	})
	corner(wash, 10)
	library:Create("UIGradient", {Transparency = NumberSequence.new(1, 0.8), Rotation = 0, Parent = wash})
	local rail = library:Create("Frame", {
		Name = "Rail",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 3, 0.5, 0),
		Size = UDim2.new(0, 3, 0, 0),
		BackgroundColor3 = option.color,
		Visible = false,
		Parent = main
	})
	corner(rail, 2)

	local icon, shift = rowIcon(option, main, 14, 0.5, 0)
	local label = library:Create("TextLabel", {
		Name = "Label",
		Position = UDim2.new(0, 14 + shift, 0, 0),
		Size = UDim2.new(1, -100, 1, 0),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = main
	})

	--chip bên phải: viên thuốc chứa viên màu tròn (+ mã hex nếu showHex)
	local chip = library:Create("Frame", {
		Name = "Chip",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.new(0, CHIP_H, 0, CHIP_H),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.93,
		Parent = main
	})
	library:Create("UICorner", {CornerRadius = UDim.new(0.5, 0), Parent = chip})
	local chipLine = stroke(chip, WHITE, 1, 0.88)

	--vòng cầu vồng (chỉ hiện khi bật rainbow)
	local rbRing = library:Create("Frame", {
		Name = "RainbowRing",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, math.floor((CHIP_H - ORB) / 2) - 2, 0.5, 0),
		Size = UDim2.new(0, ORB + 4, 0, ORB + 4),
		BackgroundColor3 = WHITE,
		Visible = false,
		Parent = chip
	})
	library:Create("UICorner", {CornerRadius = UDim.new(0.5, 0), Parent = rbRing})
	local rbKeys = {}
	for i = 0, 6 do
		rbKeys[#rbKeys + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i == 6 and 0 or i / 6, 0.9, 1))
	end
	local rbGrad = library:Create("UIGradient", {Color = ColorSequence.new(rbKeys), Parent = rbRing})

	local hexLabel = library:Create("TextLabel", {
		Name = "Hex",
		Position = UDim2.new(0, CHIP_H + 1, 0, 0),
		Size = UDim2.new(1, -(CHIP_H + 10), 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		TextSize = 11,
		Font = Enum.Font.Code,
		TextColor3 = theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		Visible = false,
		Parent = chip
	})

	local swatch, swatchFill, swatchStroke
	local function layoutRow()
		local hexW = 0
		if option.showHex then
			hexW = measureText(string.rep("0", option.alphaEnabled and 9 or 7), 11, Enum.Font.Code) + 10
		end
		hexLabel.Visible = option.showHex == true
		chip.Size = UDim2.new(0, CHIP_H + hexW, 0, CHIP_H)
		label.Position = UDim2.new(0, 14 + shift, 0, 0)
		label.Size = UDim2.new(1, -(14 + shift + CHIP_H + hexW + 18), 1, 0)
	end

	--viên màu tròn (có nền caro khi bật alpha) + lớp bóng kính
	local function buildOrb()
		if swatch then swatch:Destroy() end
		local x = math.floor((CHIP_H - ORB) / 2)
		if option.alphaEnabled then
			swatch = checker(chip, ORB, ORB, 5, ORB / 2, "corners")
			swatchFill = library:Create("Frame", {
				Size = UDim2.new(1, 0, 1, 0),
				BackgroundColor3 = option.color,
				Parent = swatch
			})
			library:Create("UICorner", {CornerRadius = UDim.new(0.5, 0), Parent = swatchFill})
		else
			swatch = library:Create("Frame", {
				Size = UDim2.new(0, ORB, 0, ORB),
				BackgroundColor3 = option.color,
				Parent = chip
			})
			library:Create("UICorner", {CornerRadius = UDim.new(0.5, 0), Parent = swatch})
			swatchFill = swatch
		end
		swatch.Name = "Swatch"
		swatch.AnchorPoint = Vector2.new(0, 0.5)
		swatch.Position = UDim2.new(0, x, 0.5, 0)
		local gloss = library:Create("Frame", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = WHITE,
			Parent = swatch
		})
		library:Create("UICorner", {CornerRadius = UDim.new(0.5, 0), Parent = gloss})
		library:Create("UIGradient", {Transparency = NumberSequence.new(0.7, 1), Rotation = 45, Parent = gloss})
		swatchStroke = stroke(swatch, WHITE, 1, 0.8)
		option.visualize = swatch
		option.swatchStroke = swatchStroke
	end

	paintOrb = function()
		swatchFill.BackgroundColor3 = option.color
		swatchFill.BackgroundTransparency = option.alphaEnabled and (1 - option.alpha) or 0
		hexLabel.Text = "#" .. hexOf(option.color, option.alphaEnabled and option.alpha or nil)
		wash.BackgroundColor3 = option.color
		rail.BackgroundColor3 = option.color
		rbRing.Visible = option.rainbow == true
		if option.rainbow then rbGrad.Rotation = (rbGrad.Rotation + 14) % 360 end
		if paint then paint() end
	end

	paint = function()
		local dis = disV
		local act = c01(math.max(hoverV, openV))
		local keep = 1 - 0.6 * dis
		wash.BackgroundTransparency = fade(c01(1 - (hoverV * 0.6 + openV * 0.7)), dis)
		local r = c01(hoverV * 0.5 + openV)
		rail.Visible = r > 0.02
		rail.Size = UDim2.new(0, 3, 0, math.floor(ROW_H * 0.5 * r + 0.5))
		rail.BackgroundTransparency = c01(1 - keep)
		local ringCol = option.color:Lerp(WHITE, 0.3)
		chip.BackgroundTransparency = fade(c01(mix(0.93, 0.88, act)), dis)
		chipLine.Color = WHITE:Lerp(ringCol, c01(openV))
		chipLine.Transparency = fade(c01(mix(mix(0.88, 0.7, hoverV), 0.05, c01(openV))), dis)
		if swatchStroke then
			swatchStroke.Transparency = fade(c01(mix(0.8, 0.5, hoverV)), dis)
		end
		label.TextColor3 = theme.Dim:Lerp(theme.Text, act)
		label.TextTransparency = 0.55 * dis
		hexLabel.TextColor3 = theme.SubText:Lerp(theme.Text, act)
		hexLabel.TextTransparency = 0.55 * dis
		paintIcon(icon, theme.SubText:Lerp(theme.Text, act))
		setIconTransparency(icon, 0.55 * dis)
	end

	buildOrb()
	layoutRow()
	paintOrb()
	local hoverM = motor(0, function(v) hoverV = v; paint() end, 22, 1)
	local openM = motor(0, function(v) openV = v; paint() end, 22, 1)
	local disM = motor(disabled and 1 or 0, function(v) disV = v; paint() end, 20, 1)

	interact(main, function(h)
		if disabled then h = false end
		hoverM:Goal(h and 1 or 0)
	end)
	main.Activated:Connect(function()
		if disabled then return end
		if option.open then
			option:Close()
		else
			option:Open()
		end
	end)
	attachTooltip(main, option)

	--bảng chọn màu chỉ dựng khi mở lần đầu
	local function ensurePopup()
		if popup then return end
		popup = createColorPopup(option, {
			setSwatchOpen = function(open) openM:Goal(open and 1 or 0) end,
		})
	end
	lazyOpen = function(self)
		if self.destroyed or disabled then return end
		ensurePopup()
		if self.Open ~= lazyOpen then self:Open() end
	end
	option.Open = lazyOpen
	option.Close = function() end

	local function rebuildPopup()
		if not popup then return end
		local wasOpen = option.open
		popup.destroy()
		popup = nil
		option.mainHolder = nil
		option.Open = lazyOpen
		option.Close = function() end
		if wasOpen then option:Open() end
	end

	option._ui = {
		update = function(source)
			paintOrb()
			if popup then popup.sync(source) end
		end,
		text = function() label.Text = option.text end,
		icon = function()
			if icon then icon.holder:Destroy() end
			icon, shift = rowIcon(option, main, 14, 0.5, 0)
			layoutRow()
			paint()
		end,
		disabled = function(state)
			disabled = state
			disM:Goal(state and 1 or 0)
			if state then
				hoverM:Goal(0)
				if option.open then option:Close() end
			end
		end,
		visible = function()
			main.Visible = option.visible
			if not option.visible then
				hideTip()
				if option.open then option:Close() end
			end
		end,
		rainbow = function()
			paintOrb()
			if popup then popup.paintButtons() end
		end,
		alphaMode = function()
			buildOrb()
			layoutRow()
			paintOrb()
			rebuildPopup()
		end,
		palette = function()
			if popup then
				popup.rebuildPalette()
				if option.open then
					popup.relayout()
					popup.paletteMark()
				end
			end
		end,
		hex = function()
			layoutRow()
			paintOrb()
		end,
		destroy = function()
			if popup then popup.destroy() end
			hideTip()
			main:Destroy()
		end,
	}
	paint()
end

--Label + Notify nằm trong một hàm riêng: file đã gần chạm giới hạn 200 biến local của chunk chính.
local labelKit = (function()
	--[[ ============================================================================
		LABEL v5  (AddLabel viết lại)
		AddLabel("chữ") hoặc AddLabel({
			text, title,                    --nội dung (title = dòng tiêu đề đậm phía trên)
			style = "default" | "muted" | "header" | "title" | "info" | "success" | "warning" | "error"
			      | "callout" | "card" | "code",
			color = Color3,                 --màu chữ (kiểu thường) hoặc màu nhấn (callout / card / code)
			icon = "lucide:info" | rbxassetid | false,   --callout có icon mặc định, icon = false để tắt
			value = "v1.0", valueColor = Color3,         --nhãn nhỏ (badge) ở bên phải
			size, font, align = "Left" | "Center" | "Right", upper,
			rich = true,                    --RichText: <b>, <i>, <font color="#f55">...
			wrap = false, maxLines = 2,     --không xuống dòng / giới hạn số dòng (cắt bằng "...")
			copy = true | "chuỗi khác",     --bấm vào để chép vào clipboard (copiedText = chữ báo "Copied")
			callback = fn, tooltip, visible
		})
		API (dùng được cả TRƯỚC lẫn SAU library:Init()): SetText(fmt, ...), SetTitle, SetValue, SetColor, SetStyle,
		SetIcon, SetTooltip, SetRich, SetSize, SetFont, SetAlign, SetWrap, SetMaxLines, SetCopyable, SetCallback,
		OnClick, Click, Flash, SetVisible, IsVisible, Update({...}), Destroy.  label.Text = "..." vẫn dùng được.
		AddLabel gọi sau Init (window / folder đã dựng) sẽ hiện ngay.
	============================================================================ ]]

	--Màu / icon theo trạng thái: dùng chung cho AddLabel (style) và Notify (Type)
	local STATUS = {
		info = {Color3.fromRGB(90, 170, 255), {"lucide:info"}},
		success = {library.themes.Emerald, {"lucide:circle-check", "lucide:check-circle"}},
		warning = {Color3.fromRGB(255, 190, 70), {"lucide:triangle-alert", "lucide:alert-triangle"}},
		error = {library.themes.Crimson, {"lucide:circle-x", "lucide:x-circle"}},
		loading = {false, {"lucide:loader-circle", "lucide:loader-2", "lucide:loader"}}, --false = dùng màu accent
	}
	local STATUS_ALIAS = {
		danger = "error", err = "error", fail = "error", failed = "error", failure = "error",
		warn = "warning", caution = "warning",
		ok = "success", done = "success", good = "success", complete = "success", completed = "success",
		note = "info", information = "info", notice = "info", tip = "info",
		busy = "loading", wait = "loading", progress = "loading", pending = "loading",
	}
	local function statusOf(name)
		if name == nil then return nil, nil end
		local key = string.lower(tostring(name))
		key = STATUS_ALIAS[key] or key
		return STATUS[key], key
	end

	--Bỏ thẻ RichText để đo / chép chữ thuần
	local function stripRich(s)
		s = string.gsub(s, "<br%s*/?>", "\n")
		s = string.gsub(s, "<[^>]->", "")
		s = string.gsub(s, "&lt;", "<")
		s = string.gsub(s, "&gt;", ">")
		s = string.gsub(s, "&quot;", "\"")
		s = string.gsub(s, "&apos;", "'")
		s = string.gsub(s, "&amp;", "&")
		return s
	end

	--Chiều cao đoạn chữ khi xuống dòng trong bề rộng width (không tin vào TextBounds vì nó chỉ có sau khi layout)
	local function textHeight(text, size, font, width, rich, wrap)
		if text == nil or text == "" then return 0 end
		if rich then text = stripRich(text) end
		local ok, v = pcall(function()
			return textService:GetTextSize(text, size, font, Vector2.new(wrap == false and 100000 or math.max(10, width), 100000))
		end)
		if ok and v then return math.ceil(v.Y) end
		local lines = wrap == false and 1 or math.max(1, math.ceil(#text * size * 0.55 / math.max(10, width)))
		return lines * (size + 3)
	end

	local function textWidth(text, size, font)
		local ok, v = pcall(function()
			return textService:GetTextSize(text, size, font, Vector2.new(100000, 100000))
		end)
		if ok and v then return math.ceil(v.X) end
		return math.ceil(#text * size * 0.55)
	end

	local lineCache = {}
	local function lineHeight(size, font)
		local key = tostring(size) .. tostring(font)
		local v = lineCache[key]
		if not v then
			v = textHeight("Ag", size, font, 100000, false, false)
			lineCache[key] = v
		end
		return v
	end

	local function resolveFont(value, default)
		if typeof(value) == "EnumItem" then return value end
		if type(value) == "string" then
			local ok, font = pcall(function() return Enum.Font[value] end)
			if ok and font then return font end
		end
		return default
	end

	local function resolveAlign(value, default)
		if typeof(value) == "EnumItem" then return value end
		local v = type(value) == "string" and string.lower(value) or nil
		if v == "center" or v == "middle" then return Enum.TextXAlignment.Center end
		if v == "right" then return Enum.TextXAlignment.Right end
		if v == "left" then return Enum.TextXAlignment.Left end
		return default
	end

	--Gỡ hàm khỏi danh sách refreshers (onTheme / motor) khi control bị huỷ, tránh rò bộ nhớ
	local function offTheme(fn)
		for i = #refreshers, 1, -1 do
			if refreshers[i] == fn then
				table.remove(refreshers, i)
				return
			end
		end
	end

	--Tên khoá viết hoa / đồng nghĩa -> tên chuẩn (chữ thường)
	local LABEL_CAPS = {
		Text = "text", Title = "title", Value = "value", Badge = "value", badge = "value",
		ValueColor = "valueColor", Color = "color", Icon = "icon",
		Style = "style", Variant = "style", variant = "style", Kind = "style", kind = "style",
		Tooltip = "tooltip", Size = "size", Font = "font",
		Align = "align", Alignment = "align", alignment = "align",
		Rich = "rich", RichText = "rich", richText = "rich", Wrap = "wrap", MaxLines = "maxLines",
		Copy = "copy", Copyable = "copy", copyable = "copy", CopyText = "copyText", CopiedText = "copiedText",
		Upper = "upper", Visible = "visible", Disabled = "disabled", Callback = "callback", OnClick = "callback", onClick = "callback",
	}

	local function normalizeLabel(option)
		for from, to in pairs(LABEL_CAPS) do
			local v = rawget(option, from)
			if v ~= nil then
				if rawget(option, to) == nil then rawset(option, to, v) end
				rawset(option, from, nil)
			end
		end
		option.text = option.text ~= nil and tostring(option.text) or ""
		if option.title ~= nil then option.title = tostring(option.title) end
		if option.value ~= nil then option.value = tostring(option.value) end
		if type(option.copy) == "string" then
			option.copyText = option.copy
			option.copy = true
		end
		option.copy = option.copy == true
		option.rich = option.rich == true
		option.visible = option.visible ~= false
		option.disabled = option.disabled == true
		if typeof(option.callback) ~= "function" then option.callback = nil end
	end

	local LABEL_KEYS = {
		text = true, title = true, value = true, valueColor = true, color = true, icon = true, style = true,
		tooltip = true, size = true, font = true, align = true, rich = true, wrap = true, maxLines = true,
		copy = true, copyText = true, copiedText = true, upper = true, visible = true, disabled = true, callback = true,
	}
	local LABEL_PROXY = {
		Text = "SetText", Title = "SetTitle", Value = "SetValue", Color = "SetColor", Icon = "SetIcon",
		Style = "SetStyle", Tooltip = "SetTooltip", Visible = "SetVisible", Disabled = "SetDisabled",
	}
	local LABEL_READ = {
		Text = "text", Title = "title", Value = "value", Color = "color", Icon = "icon",
		Style = "style", Tooltip = "tooltip", Visible = "visible", Disabled = "disabled",
	}

	local function labelApi(option)
		local function poke(self)
			local ui2 = self._ui
			if ui2 then ui2.refresh() end
			return self
		end

		function option:SetText(text, ...)
			if text == nil then text = "" end
			if select("#", ...) > 0 then
				local ok, res = pcall(string.format, tostring(text), ...)
				if ok then text = res end
			end
			self.text = tostring(text)
			return poke(self)
		end
		function option:GetText() return self.text end
		function option:SetTitle(title)
			self.title = title ~= nil and tostring(title) or nil
			return poke(self)
		end
		function option:GetTitle() return self.title end
		function option:SetValue(value, color)
			self.value = value ~= nil and tostring(value) or nil
			if color ~= nil then self.valueColor = color end
			return poke(self)
		end
		function option:SetColor(color)
			self.color = typeof(color) == "Color3" and color or nil
			return poke(self)
		end
		function option:SetStyle(style, color)
			self.style = style
			if color ~= nil then self.color = color end
			return poke(self)
		end
		function option:SetIcon(icon) --SetIcon(nil) = icon mặc định của style, SetIcon(false) = không icon
			self.icon = icon
			return poke(self)
		end
		function option:SetTooltip(text) self.tooltip = text end
		function option:SetRich(state) self.rich = state == true; return poke(self) end
		function option:SetSize(size) self.size = tonumber(size); return poke(self) end
		function option:SetFont(font) self.font = font; return poke(self) end
		function option:SetAlign(align) self.align = align; return poke(self) end
		function option:SetWrap(state) self.wrap = state; return poke(self) end
		function option:SetMaxLines(n) self.maxLines = tonumber(n); return poke(self) end
		function option:SetCopyable(state, text)
			self.copy = state ~= false and state ~= nil
			if text ~= nil then self.copyText = tostring(text) end
			return poke(self)
		end
		function option:SetCallback(fn)
			self.callback = typeof(fn) == "function" and fn or nil
			return poke(self)
		end
		function option:OnClick(fn)
			local conn = addListener(self, fn)
			poke(self)
			return conn
		end
		function option:Click()
			local ui2 = self._ui
			if ui2 then ui2.click() else
				safeCall("label callback", self.callback, self)
				fireListeners(self)
			end
		end
		function option:Flash(color)
			local ui2 = self._ui
			if ui2 then ui2.flash(color) end
		end
		function option:SetVisible(state)
			self.visible = state ~= false
			local ui2 = self._ui
			if ui2 then ui2.refresh() end
			if not self.visible then hideTip() end
			return self
		end
		function option:IsVisible() return self.visible ~= false end
		function option:Show() return self:SetVisible(true) end
		function option:Hide() return self:SetVisible(false) end
		function option:Toggle() return self:SetVisible(self.visible == false) end
		--vô hiệu hoá: mờ đi và không bấm được (Click() bằng code vẫn chạy, giống Button)
		function option:SetDisabled(state)
			self.disabled = state and true or false
			return poke(self)
		end
		function option:IsDisabled() return self.disabled == true end
		function option:GetValue() return self.value end
		function option:GetColor() return self.color end
		function option:GetStyle() return self.style or "default" end
		function option:GetIcon() return self.icon end
		function option:GetTooltip() return self.tooltip end
		function option:IsCopyable() return self.copy == true end
		function option:Update(patch)
			if type(patch) ~= "table" then return self end
			local copy = {}
			for k, v in pairs(patch) do copy[k] = v end
			normalizeLabel(copy)
			for k, v in pairs(patch) do
				local to = LABEL_CAPS[k] or k
				if LABEL_KEYS[to] then
					rawset(self, to, copy[to])
				end
			end
			return poke(self)
		end
		function option:Destroy()
			if self.destroyed then return end
			self.destroyed = true
			local ui2 = self._ui
			if ui2 then ui2.destroy() end
			hideTip()
		end

		setmetatable(option, {
			__newindex = function(t, k, v)
				local fn = LABEL_PROXY[k]
				if fn then t[fn](t, v) else rawset(t, k, v) end
			end,
			__index = function(_, k)
				local field = LABEL_READ[k]
				if field then return rawget(option, field) end
				return nil
			end,
		})
	end

	local function createLabel(option, parent)
		if option._ui or option.destroyed then return end
		local ui2 = {}
		rawset(option, "_ui", ui2)

		local destroyed = false
		local hoverV, pressV, flashV = 0, 0, 0
		local hoverM, pressM, flashM
		local style, metrics, shownText
		local iconObj, iconKey
		local baseText = theme.SubText
		local flashColor
		local paint, themeFn

		local holder = library:Create("Frame", {
			Name = "Label",
			LayoutOrder = option.position,
			Size = UDim2.new(1, 0, 0, 24),
			BackgroundTransparency = 1,
			Visible = option.visible ~= false,
			Parent = parent.content,
		})
		option.Instance = holder

		local surface = library:Create("TextButton", {
			Name = "Surface",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = theme.Fill,
			BackgroundTransparency = 1,
			Active = false,
			Parent = holder,
		})
		corner(surface, 8)
		local line = stroke(surface, theme.Fill, 1, 1)

		--các phần tử tạo khi cần (ZIndex cố định để phần tạo sau không đè lên chữ)
		local glow, bar, chip, chipText, chipStroke, headLine, pill, titleLabel

		local textLabel = library:Create("TextLabel", {
			Name = "Text",
			BackgroundTransparency = 1,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
			ZIndex = 3,
			Parent = surface,
		})

		local function getTitle()
			if not titleLabel then
				titleLabel = library:Create("TextLabel", {
					Name = "Title",
					BackgroundTransparency = 1,
					Font = Enum.Font.GothamBold,
					TextSize = 13,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Top,
					TextTruncate = Enum.TextTruncate.AtEnd,
					ZIndex = 3,
					Parent = surface,
				})
			end
			return titleLabel
		end
		local function getGlow()
			if not glow then
				glow = library:Create("Frame", {
					Name = "Glow",
					Size = UDim2.new(1, 0, 1, 0),
					BackgroundColor3 = theme.Fill,
					BackgroundTransparency = 0,
					ZIndex = 1,
					Parent = surface,
				})
				corner(glow, 8)
				library:Create("UIGradient", {
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0.86),
						NumberSequenceKeypoint.new(0.6, 1),
						NumberSequenceKeypoint.new(1, 1),
					}),
					Parent = glow,
				})
			end
			return glow
		end
		local function getBar()
			if not bar then
				bar = library:Create("Frame", {
					Name = "Bar",
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, 8, 0.5, 0),
					Size = UDim2.new(0, 3, 1, -16),
					BackgroundColor3 = theme.Accent,
					ZIndex = 2,
					Parent = surface,
				})
				corner(bar, 2)
			end
			return bar
		end
		local function getChip()
			if not chip then
				chip = library:Create("Frame", {
					Name = "Value",
					AnchorPoint = Vector2.new(1, 0),
					BackgroundColor3 = theme.Fill,
					BackgroundTransparency = 0.9,
					ZIndex = 3,
					Parent = surface,
				})
				corner(chip, 6)
				chipStroke = stroke(chip, theme.Fill, 1, 0.88)
				chipText = library:Create("TextLabel", {
					Size = UDim2.new(1, 0, 1, 0),
					BackgroundTransparency = 1,
					TextSize = 11,
					Font = Enum.Font.GothamSemibold,
					TextXAlignment = Enum.TextXAlignment.Center,
					ZIndex = 4,
					Parent = chip,
				})
			end
			return chip
		end
		local function getRule()
			if not headLine then
				headLine = library:Create("Frame", {
					Name = "Rule",
					AnchorPoint = Vector2.new(0, 0.5),
					BackgroundColor3 = theme.Fill,
					BackgroundTransparency = 0.86,
					ZIndex = 2,
					Parent = surface,
				})
				library:Create("UIGradient", {Transparency = NumberSequence.new(0, 1), Parent = headLine})
			end
			return headLine
		end

		local function clickable()
			if option.disabled == true then return false end
			return typeof(option.callback) == "function"
				or (option.listeners ~= nil and #option.listeners > 0)
				or option.copy == true
		end

		local function ensureMotors()
			if hoverM then return end
			hoverM = motor(0, function(v) hoverV = v; paint() end, 22, 1)
			pressM = motor(0, function(v) pressV = v; paint() end, 26, 1)
			flashM = motor(0, function(v) flashV = v; paint() end, 14, 1)
		end

		--Style: quyết định kiểu hiển thị + kích thước
		local function resolve()
			local raw = string.lower(tostring(option.style or "default"))
			local custom = typeof(option.color) == "Color3" and option.color or nil
			local status, statusName = statusOf(raw)
			if statusName == "loading" then status = nil end
			local s = {mode = "plain", custom = custom}
			if status then
				s.mode = "callout"
				s.tint = custom or status[1]
				s.statusIcon = status[2]
			elseif raw == "callout" or raw == "alert" or raw == "banner" then
				s.mode = "callout"
				s.tint = custom or theme.Accent
			elseif raw == "header" or raw == "heading" or raw == "section" then
				s.mode = "header"
			elseif raw == "title" then
				s.mode = "title"
			elseif raw == "code" or raw == "mono" or raw == "monospace" then
				s.mode = "code"
				s.tint = custom
			elseif raw == "card" or raw == "box" or raw == "panel" then
				s.mode = "card"
				s.tint = custom
			elseif raw == "muted" or raw == "subtle" or raw == "dim" then
				s.muted = true
			end

			local m = {titleSize = 13}
			local sizeOpt = tonumber(option.size)
			local mode = s.mode
			if mode == "header" then
				m.padL, m.padR, m.padT, m.padB, m.minH = 10, 10, 6, 4, 26
				m.size, m.font, m.icon, m.wrap = sizeOpt or 12, resolveFont(option.font, Enum.Font.GothamBold), 14, false
			elseif mode == "title" then
				m.padL, m.padR, m.padT, m.padB, m.minH = 10, 10, 6, 4, 0
				m.size, m.font, m.icon, m.wrap = sizeOpt or 15, resolveFont(option.font, Enum.Font.GothamBold), 18, true
			elseif mode == "code" then
				m.padL, m.padR, m.padT, m.padB, m.minH = 12, 12, 9, 9, 0
				m.size, m.font, m.icon, m.wrap = sizeOpt or 12, resolveFont(option.font, Enum.Font.Code), 14, true
			elseif mode == "card" then
				m.padL, m.padR, m.padT, m.padB, m.minH = 12, 12, 10, 10, 0
				m.size, m.font, m.icon, m.wrap = sizeOpt or 12, resolveFont(option.font, Enum.Font.GothamMedium), 16, true
			elseif mode == "callout" then
				m.padL, m.padR, m.padT, m.padB, m.minH = 22, 12, 10, 10, 0
				m.size, m.font, m.icon, m.wrap = sizeOpt or 12, resolveFont(option.font, Enum.Font.GothamMedium), 16, true
			else
				m.padL, m.padR, m.padT, m.padB, m.minH = 10, 10, 4, 4, 24
				m.size, m.font, m.icon, m.wrap = sizeOpt or 12, resolveFont(option.font, Enum.Font.GothamMedium), 14, true
			end
			if option.wrap == true then m.wrap = true elseif option.wrap == false then m.wrap = false end
			m.lines = tonumber(option.maxLines)
			if m.lines and m.lines < 1 then m.lines = nil end
			return s, m
		end

		local function applyColors()
			if not style then return end
			local mode, tint, custom = style.mode, style.tint, style.custom
			local textCol, titleCol, iconCol
			if mode == "plain" then
				textCol = custom or (style.muted and theme.SubText:Lerp(theme.Muted, 0.45) or theme.SubText)
				titleCol, iconCol = theme.Text, custom or theme.SubText
			elseif mode == "header" then
				textCol, titleCol, iconCol = custom or theme.Dim, theme.Text, custom or theme.SubText
			elseif mode == "title" then
				textCol, titleCol, iconCol = custom or theme.Text, theme.Text, custom or theme.Text
			elseif mode == "code" then
				textCol, titleCol, iconCol = custom or theme.Text, theme.Text, tint or theme.SubText
			else
				textCol, titleCol, iconCol = theme.Dim, theme.Text, tint or theme.SubText
			end
			baseText = textCol
			textLabel.TextColor3 = textCol
			if titleLabel then titleLabel.TextColor3 = titleCol end
			paintIcon(iconObj, iconCol)
			if bar then bar.BackgroundColor3 = tint or theme.Accent end
			if glow then glow.BackgroundColor3 = tint or theme.Fill end
			if chip then
				local vc = typeof(option.valueColor) == "Color3" and option.valueColor or tint
				chip.BackgroundColor3 = vc or theme.Fill
				chip.BackgroundTransparency = vc and 0.84 or 0.9
				chipStroke.Color = vc or theme.Fill
				chipStroke.Transparency = vc and 0.6 or 0.88
				chipText.TextColor3 = vc and vc:Lerp(Color3.new(1, 1, 1), 0.35) or theme.Dim
			end
			if headLine then headLine.BackgroundColor3 = theme.Fill end
			if pill then
				pill.BackgroundColor3 = theme.Text
				pill.TextColor3 = onColor(theme.Text)
			end
			--vô hiệu hoá: làm mờ chữ / icon / badge
			local dim = option.disabled == true and 0.55 or 0
			textLabel.TextTransparency = dim
			if titleLabel then titleLabel.TextTransparency = dim end
			setIconTransparency(iconObj, dim)
			if chipText then chipText.TextTransparency = dim end
		end

		local function layout()
			if destroyed or not style or not metrics or shownText == nil then return end
			local m = metrics
			local w = holder.AbsoluteSize.X > 0 and holder.AbsoluteSize.X / library.uiScale or (WIDTH - 16)
			local hasIcon = iconObj ~= nil
			local iconShift = hasIcon and (m.icon + 8) or 0
			local value = (option.value ~= nil and option.value ~= "") and tostring(option.value) or nil
			local chipW = value and (textWidth(value, 11, Enum.Font.GothamSemibold) + 16) or 0
			local chipShift = value and (chipW + 8) or 0
			local textX = m.padL + iconShift
			local tw = math.max(24, math.floor(w - textX - m.padR - chipShift))

			local title = (titleLabel and option.title ~= nil and option.title ~= "") and tostring(option.title) or nil --titleLabel có thể chưa tạo nếu layout chạy giữa chừng refresh
			local rich = option.rich == true
			local bodyLine = lineHeight(m.size, m.font)
			local titleH = title and lineHeight(m.titleSize, Enum.Font.GothamBold) or 0
			local bodyH = 0
			if shownText ~= "" then
				if m.wrap then
					bodyH = textHeight(shownText, m.size, m.font, tw, rich, true)
					if m.lines then bodyH = math.min(bodyH, m.lines * bodyLine) end
				else
					bodyH = bodyLine
				end
			end
			local gap = (title and bodyH > 0) and 2 or 0
			local content = titleH + gap + bodyH
			local firstLine = title and titleH or (bodyH > 0 and bodyLine or titleH)
			if hasIcon then content = math.max(content, m.icon) end
			local total = m.padT + content + m.padB
			local height = math.max(m.minH, total)
			local top = m.padT + math.floor((height - total) / 2)

			if title then
				titleLabel.Position = UDim2.new(0, textX, 0, top)
				titleLabel.Size = UDim2.new(0, tw, 0, titleH)
			end
			textLabel.Position = UDim2.new(0, textX, 0, top + titleH + gap)
			textLabel.Size = UDim2.new(0, tw, 0, bodyH)

			if iconObj then
				iconObj.holder.AnchorPoint = Vector2.new(0, 0)
				iconObj.holder.Position = UDim2.new(0, m.padL, 0, math.floor(top + (firstLine - m.icon) / 2 + 0.5))
			end
			if chip then
				chip.Visible = value ~= nil
				if value then
					chip.Size = UDim2.new(0, chipW, 0, 18)
					chip.Position = UDim2.new(1, -m.padR, 0, math.floor(top + (firstLine - 18) / 2 + 0.5))
				end
			end
			if style.mode == "header" then
				local rule = getRule()
				local used = math.min(tw, textWidth(shownText, m.size, m.font))
				local x0 = textX + used + 10
				local rw = math.floor(w - x0 - m.padR - chipShift)
				rule.Visible = shownText ~= "" and rw >= 16
				rule.Position = UDim2.new(0, x0, 0, math.floor(top + bodyLine / 2))
				rule.Size = UDim2.new(0, math.max(0, rw), 0, 1)
			elseif headLine then
				headLine.Visible = false
			end
			holder.Size = UDim2.new(1, 0, 0, height)
		end

		function paint()
			if destroyed or not style then return end
			local mode, tint = style.mode, style.tint
			local hv, pv, fv = hoverV, pressV, flashV
			local clk = clickable()
			local fcol = flashColor or tint or theme.Fill
			if mode == "callout" or mode == "card" or mode == "code" then
				local baseT = mode == "callout" and 0.9 or (mode == "code" and 0.93 or 0.955)
				surface.BackgroundColor3 = fv > 0.01 and (tint or theme.Fill):Lerp(fcol, c01(fv)) or (tint or theme.Fill)
				surface.BackgroundTransparency = c01(baseT - (clk and (0.04 * hv + 0.05 * pv) or 0) - 0.22 * fv)
				line.Color = tint or theme.Fill
				line.Transparency = c01((tint and 0.72 or 0.9) - (clk and (tint and 0.2 or 0.1) * hv or 0) - 0.3 * fv)
			else
				surface.BackgroundColor3 = fv > 0.01 and fcol or theme.Fill
				surface.BackgroundTransparency = c01(1 - (clk and (0.06 * hv + 0.04 * pv) or 0) - 0.2 * fv)
				line.Transparency = 1
				textLabel.TextColor3 = clk and baseText:Lerp(theme.Text, c01(hv)) or baseText
			end
		end

		local function setIcon()
			local m = metrics
			local want = option.icon
			if want == nil and style.statusIcon then want = style.statusIcon end
			if want == false then want = nil end
			local key = (want ~= nil and tostring(want) or "") .. ":" .. tostring(m.icon)
			if key == iconKey then return end
			iconKey = key
			if iconObj then
				iconObj.holder:Destroy()
				iconObj = nil
			end
			if want ~= nil then
				iconObj = createIcon(surface, want, m.icon, theme.SubText)
				if iconObj then iconObj.holder.ZIndex = 3 end
			end
		end

		local function refresh()
			if destroyed then return end
			style, metrics = resolve()
			local m = metrics
			holder.Visible = option.visible ~= false
			setIcon()

			local raw = option.text or ""
			shownText = option.upper == true and string.upper(raw) or raw
			textLabel.Text = shownText
			textLabel.Font = m.font
			textLabel.TextSize = m.size
			textLabel.RichText = option.rich == true
			textLabel.TextWrapped = m.wrap
			textLabel.TextXAlignment = resolveAlign(option.align, Enum.TextXAlignment.Left)
			textLabel.TextTruncate = (m.lines or not m.wrap) and Enum.TextTruncate.AtEnd or Enum.TextTruncate.None
			textLabel.Visible = shownText ~= ""

			local hasTitle = option.title ~= nil and option.title ~= ""
			if hasTitle then
				local tl = getTitle()
				tl.Visible = true
				tl.Text = tostring(option.title)
				tl.TextSize = m.titleSize
				tl.RichText = option.rich == true
				tl.TextXAlignment = resolveAlign(option.align, Enum.TextXAlignment.Left)
			elseif titleLabel then
				titleLabel.Visible = false
			end

			local mode = style.mode
			if mode == "callout" then
				getBar().Visible = true
				getGlow().Visible = not library.lite
			else
				if bar then bar.Visible = false end
				if glow then glow.Visible = false end
			end

			local hasValue = option.value ~= nil and option.value ~= ""
			if hasValue then
				getChip().Visible = true
				chipText.Text = tostring(option.value)
			elseif chip then
				chip.Visible = false
			end

			surface.Active = clickable()
			applyColors()
			layout()
			paint()
		end

		--chữ "Copied" nhỏ hiện thoáng qua ở góc phải khi chép xong
		local pillToken = 0
		local function showPill(text)
			if not pill then
				pill = library:Create("TextLabel", {
					Name = "Copied",
					AnchorPoint = Vector2.new(1, 0),
					BackgroundColor3 = theme.Text,
					BackgroundTransparency = 1,
					TextColor3 = onColor(theme.Text),
					TextTransparency = 1,
					TextSize = 11,
					Font = Enum.Font.GothamBold,
					ZIndex = 6,
					Parent = surface,
				})
				corner(pill, 9)
			end
			pillToken = pillToken + 1
			local token = pillToken
			pill.Text = text
			pill.Size = UDim2.new(0, textWidth(text, 11, Enum.Font.GothamBold) + 18, 0, 18)
			pill.Position = UDim2.new(1, -8, 0, 6)
			tween(pill, 0.15, {BackgroundTransparency = 0.08, TextTransparency = 0})
			task.delay(1.2, function()
				if token == pillToken and not destroyed then
					tween(pill, 0.25, {BackgroundTransparency = 1, TextTransparency = 1})
				end
			end)
		end

		function ui2.flash(color)
			if destroyed then return end
			flashColor = typeof(color) == "Color3" and color or nil
			ensureMotors()
			flashM:Snap(1)
			flashM:Goal(0)
		end

		function ui2.click()
			if destroyed then return end
			if option.copy then
				local src = option.copyText
				if src == nil then
					src = option.rich and stripRich(option.text or "") or (option.text or "")
				end
				if clipboardSet(src) then
					showPill(option.copiedText and tostring(option.copiedText) or "Copied")
				end
			end
			ui2.flash(nil)
			safeCall("label callback", option.callback, option)
			fireListeners(option)
		end

		function ui2.refresh() refresh() end

		function ui2.destroy()
			if destroyed then return end
			destroyed = true
			if themeFn then offTheme(themeFn) end
			for _, m in ipairs({hoverM, pressM, flashM}) do
				if m then m:Destroy() end
			end
			holder:Destroy()
			rawset(option, "_ui", nil)
		end

		interact(surface, function(h, d)
			if destroyed or not clickable() then return end
			ensureMotors()
			hoverM:Goal(h and 1 or 0)
			pressM:Goal(d and 1 or 0)
		end)
		surface.Activated:Connect(function()
			if destroyed or not clickable() then return end
			ui2.click()
		end)
		holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			layout()
		end)
		textLabel:GetPropertyChangedSignal("TextBounds"):Connect(function()
			if option.rich == true then layout() end --RichText: đo lại theo chữ thật sau khi vẽ
		end)
		attachTooltip(surface, option)

		themeFn = onTheme(function()
			if destroyed then return end
			applyColors()
			paint()
		end)

		refresh()
	end


	--[[ ============================================================================
		NOTIFY v5  (library:Notify viết lại)
		library:Notify("nội dung", 4)  |  library:Notify("Tiêu đề", "nội dung", 4)  |  library:Notify({
			Title, Content (Description / Text / Message),
			Duration = 4,                   --giây; <= 0 hoặc Persistent = true: không tự đóng
			Type = "success" | "error" | "warning" | "info" | "loading"   (loading: vòng xoay, không tự đóng)
			Icon = "lucide:bell" | rbxassetid | false,  IconColor = Color3,  Color = Color3 (màu nhấn riêng),
			Progress = 0..1 (hoặc 0..100)   --thanh tiến trình thật; không có thì thanh chạy theo thời gian
			Buttons = { {Text = "Hoàn tác", Callback = fn, Style = "primary"|"danger"|"success", Keep = false}, "Đóng" },
			Id = "khoá",                    --cùng Id thì cập nhật toast cũ thay vì tạo thêm
			Position = "TopRight" | "TopLeft" | "TopCenter" | "BottomRight" | "BottomLeft" | "BottomCenter",
			Width, RichText, Sound = rbxassetid, Volume,
			Closable = true, ClickToDismiss = true, Swipe = true, PauseOnHover = true, ShowProgress = true,
			Callback = fn (bấm vào toast), OnClose = fn(handle, lý do)
		})
		Trả về handle: Close, Update({...}), SetTitle, SetContent, SetType, SetIcon, SetProgress, SetDuration,
		Pause, Resume, Restart, IsOpen, OnClose(fn).  (handle.Close() không cần dấu ":" như bản cũ)
		library:ClearNotifications(), library:SetNotifyPosition(pos), library.maxNotifications, library.notifyWidth.
		Gọi Notify trước library:Init() vẫn được: toast được xếp hàng và hiện khi Init.
	============================================================================ ]]

	local TOAST_GAP = 8
	local toastDrag --{t, input, start, moved}: toast đang bị nhấn / kéo

	local function removeValue(list, value)
		if not list then return end
		for i = #list, 1, -1 do
			if list[i] == value then
				table.remove(list, i)
				return
			end
		end
	end

	local function pick(info, ...)
		for i = 1, select("#", ...) do
			local v = info[(select(i, ...))]
			if v ~= nil then return v end
		end
		return nil
	end

	local function normProgress(p)
		if p == nil or p == false then return nil end
		p = tonumber(p)
		if not p then return nil end
		if p > 1 then p = p / 100 end
		return c01(p)
	end

	--Đọc bảng info (chấp nhận nhiều tên khoá) thành state chuẩn; chỉ trả về khoá có trong info
	local function readInfo(info)
		local s = {}
		local function put(key, ...)
			local v = pick(info, ...)
			if v ~= nil then s[key] = v end
		end
		put("title", "Title", "title", "Header", "Heading")
		put("content", "Content", "Description", "Text", "Message", "Body", "content", "description", "text", "message", "body")
		put("duration", "Duration", "Time", "duration", "time", "Lifetime", "lifetime")
		put("kind", "Type", "type", "Kind", "kind", "Style", "style", "Variant", "variant")
		put("icon", "Icon", "icon")
		put("iconColor", "IconColor", "iconColor")
		put("color", "Color", "color", "Accent", "accent")
		put("progress", "Progress", "progress")
		put("buttons", "Buttons", "buttons", "Actions", "actions")
		put("closable", "Closable", "closable", "CloseButton", "closeButton", "ShowClose")
		put("clickToDismiss", "ClickToDismiss", "clickToDismiss", "Dismissable", "dismissable")
		put("swipe", "Swipe", "swipe", "SwipeToDismiss")
		put("pauseOnHover", "PauseOnHover", "pauseOnHover")
		put("showBar", "ShowProgress", "ShowBar", "showBar", "showProgress")
		put("rich", "RichText", "Rich", "richText", "rich")
		put("sound", "Sound", "sound")
		put("volume", "Volume", "volume")
		put("id", "Id", "ID", "id", "Key", "key")
		put("callback", "Callback", "callback", "OnClick", "onClick")
		put("onClose", "OnClose", "onClose")
		put("position", "Position", "position")
		put("width", "Width", "width")
		put("persistent", "Persistent", "persistent", "Sticky", "sticky")
		put("image", "Image", "image", "Avatar", "avatar", "Thumbnail", "thumbnail")
		if s.title ~= nil then s.title = tostring(s.title) end
		if s.content ~= nil then s.content = tostring(s.content) end
		if s.kind ~= nil then s.kind = string.lower(tostring(s.kind)) end
		return s
	end

	local function computeDuration(st)
		if st.persistent == true then return nil end
		local d = tonumber(st.duration)
		if d then
			if d <= 0 or d == math.huge then return nil end
			return d
		end
		local _, kind = statusOf(st.kind)
		if kind == "loading" then return nil end
		local len = #(st.title or "") + #(st.content or "")
		return math.clamp(3 + len / 22, 4, 10)
	end

	local function notifyPositionKey(pos)
		local p = string.lower(tostring(pos or ""))
		p = string.gsub(p, "[%s_%-]", "")
		local vertical = (string.find(p, "bottom") and "Bottom") or (string.find(p, "top") and "Top") or (TOUCH and "Top" or "Bottom")
		local horizontal = (string.find(p, "left") and "Left") or (string.find(p, "center") and "Center")
			or (string.find(p, "middle") and "Center") or "Right"
		return vertical .. horizontal
	end

	local function toastWidth(st)
		local w = tonumber(st and st.width) or tonumber(library.notifyWidth) or (NOTIFY_W + 20)
		return math.floor(math.clamp(w, 200, math.max(200, screenSize().X - 24)))
	end

	--Mỗi góc màn hình một khung chứa riêng (xếp chồng bằng UIListLayout)
	local function notifyHolderFor(key)
		local holders = library.notifyHolders
		if not holders then
			holders = {}
			library.notifyHolders = holders
		end
		local h = holders[key]
		if h and h.frame and h.frame.Parent then return h end
		local top = string.find(key, "Top") ~= nil
		local side = string.find(key, "Left") and "left" or (string.find(key, "Center") and "center" or "right")
		local ax = side == "right" and 1 or (side == "left" and 0 or 0.5)
		local ox = side == "right" and -16 or (side == "left" and 16 or 0)
		local frame = library:Create("Frame", {
			Name = "Notifications_" .. key,
			AnchorPoint = Vector2.new(ax, top and 0 or 1),
			Position = UDim2.new(ax, ox, top and 0 or 1, top and 16 or -8),
			Size = UDim2.new(0, NOTIFY_W + 20, 1, -24),
			BackgroundTransparency = 1,
			ZIndex = POPUP_Z + 20,
			Parent = library.root,
		})
		library:Create("UIListLayout", {
			Padding = UDim.new(0, 0),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = side == "right" and Enum.HorizontalAlignment.Right
				or (side == "left" and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Center),
			VerticalAlignment = top and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom,
			Parent = frame,
		})
		h = {frame = frame, list = {}, key = key, top = top, side = side, order = 0}
		holders[key] = h
		return h
	end

	local function playToastSound(id, volume)
		pcall(function()
			local s = Instance.new("Sound")
			s.SoundId = type(id) == "number" and ("rbxassetid://" .. id) or tostring(id)
			s.Volume = tonumber(volume) or 0.5
			s.Parent = game:GetService("SoundService")
			s:Play()
			task.delay(8, function() s:Destroy() end)
		end)
	end

	local function fireClosed(handle, reason)
		local id = handle.state.id
		if id ~= nil and library.toastIds and library.toastIds[id] == handle then
			library.toastIds[id] = nil
		end
		safeCall("notify OnClose", handle.state.onClose, handle, reason)
		local copy = {}
		for i, fn in ipairs(handle._closeFns) do copy[i] = fn end
		for _, fn in ipairs(copy) do safeCall("notify OnClose", fn, reason) end
	end

	local function toastTick(dt)
		local list = library.toasts
		if not list or #list == 0 then
			if library.toastLoop then
				library.toastLoop:Disconnect()
				library.toastLoop = nil
			end
			return
		end
		dt = math.min(dt or 1 / 60, 0.1)
		for i = #list, 1, -1 do
			local t = list[i]
			if t and not t.closed and not t.dead then
				t.tick(dt)
			end
		end
	end

	local function startToastLoop()
		if not library.toastLoop then
			library.toastLoop = runService.Heartbeat:Connect(toastTick)
		end
	end

	--Kéo / nhả toast: dùng chung một cặp sự kiện toàn cục (đăng ký một lần)
	local function ensureToastDrag()
		if library.toastDragBound then return end
		library.toastDragBound = true
		bind(inputService.InputChanged, function(input)
			local d = toastDrag
			if not d then return end
			if input.UserInputType == moveInput or (input.UserInputType == touchInput and input == d.input) then
				d.t.dragMove(input)
			end
		end)
		bind(inputService.InputEnded, function(input)
			local d = toastDrag
			if not d or not isPress(input) then return end
			if input.UserInputType == touchInput and input ~= d.input then return end
			toastDrag = nil
			d.t.dragEnd(d)
		end)
	end

	local function buildToast(handle)
		if handle.Closed or handle._t or not library.root then return end
		local st = handle.state
		local holder = notifyHolderFor(notifyPositionKey(st.position or library.notifyPosition))
		local dirX = holder.side == "right" and 1 or (holder.side == "left" and -1 or 0)
		local dirY = holder.side == "center" and (holder.top and -1 or 1) or 0
		local lite = library.lite == true
		local BTN_H = library._pick(32, 28, 30)
		local CLOSE = library._pick(28, 24, 26)

		local t = {nw = toastWidth(st), elapsed = 0, progShown = 0, hover = false, held = false, paused = false,
			closed = false, dead = false, spinAngle = 0}
		handle._t = t
		t.handle = handle
		holder.order = holder.order + 1
		holder.frame.Size = UDim2.new(0, t.nw, 1, -24)

		local tint, iconColor, iconObj, iconKey, dot = theme.Accent, theme.Text, nil, nil, nil
		local appearV, heightV, swipeV, hoverV, closeV = 0, 0, 0, 0, 0
		local appearM, heightM, swipeM, hoverM, closeM
		local btns, btnRow = {}, nil
		local barMode = "none"
		local paint, fit

		--khung
		local wrapper = library:Create("Frame", {
			Name = "Toast",
			LayoutOrder = holder.order,
			Size = UDim2.new(0, t.nw, 0, 0),
			BackgroundTransparency = 1,
			Parent = holder.frame,
		})
		local slide = library:Create("Frame", {
			Name = "Slide",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 0),
			Size = UDim2.new(1, 0, 0, 0),
			BackgroundTransparency = 1,
			Parent = wrapper,
		})
		local scale = library:Create("UIScale", {Scale = lite and 1 or 0.92, Parent = slide})
		shadow(slide)
		local toast = library:Create("TextButton", {
			Name = "Card",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = theme.Header,
			ClipsDescendants = true,
			Parent = slide,
		})
		corner(toast, 12)
		local line = stroke(toast, theme.Fill, 1, 0.84)
		handle.Instance = toast

		local glow = library:Create("Frame", {
			Name = "Glow",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = tint,
			BackgroundTransparency = 1,
			Visible = not lite,
			ZIndex = 1,
			Parent = toast,
		})
		corner(glow, 12)
		library:Create("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.84),
				NumberSequenceKeypoint.new(0.6, 1),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Parent = glow,
		})

		local badge = library:Create("Frame", {
			Name = "Badge",
			Position = UDim2.new(0, 14, 0, 14),
			Size = UDim2.new(0, 28, 0, 28),
			BackgroundColor3 = tint,
			BackgroundTransparency = 0.84,
			Visible = false,
			ZIndex = 2,
			Parent = toast,
		})
		library:Create("UICorner", {CornerRadius = UDim.new(0.5, 0), Parent = badge})
		dot = library:Create("Frame", {
			Name = "Dot",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.new(0, 8, 0, 8),
			BackgroundColor3 = tint,
			Visible = false,
			ZIndex = 3,
			Parent = badge,
		})
		library:Create("UICorner", {CornerRadius = UDim.new(0.5, 0), Parent = dot})
		--ảnh (Image = rbxassetid, vd avatar): thay icon trong huy hiệu, bo tròn
		local imageLabel = library:Create("ImageLabel", {
			Name = "Image",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Crop,
			Visible = false,
			ZIndex = 3,
			Parent = badge,
		})
		library:Create("UICorner", {CornerRadius = UDim.new(0.5, 0), Parent = imageLabel})

		local titleLabel = library:Create("TextLabel", {
			Name = "Title",
			BackgroundTransparency = 1,
			TextSize = 13,
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 3,
			Parent = toast,
		})
		local contentLabel = library:Create("TextLabel", {
			Name = "Content",
			BackgroundTransparency = 1,
			TextSize = 12,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 3,
			Parent = toast,
		})

		local closeBtn = library:Create("TextButton", {
			Name = "Close",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -8, 0, 8),
			Size = UDim2.new(0, CLOSE, 0, CLOSE),
			BackgroundColor3 = theme.Fill,
			BackgroundTransparency = 1,
			ZIndex = 4,
			Parent = toast,
		})
		corner(closeBtn, CLOSE / 2)
		local closeGlyph = glyph(closeBtn, {"lucide:x"}, "x", 13, theme.SubText)

		local track = library:Create("Frame", {
			Name = "Track",
			Position = UDim2.new(0, 14, 1, -13),
			Size = UDim2.new(1, -28, 0, 3),
			BackgroundColor3 = theme.Fill,
			BackgroundTransparency = 0.92,
			ClipsDescendants = true,
			Visible = false,
			ZIndex = 2,
			Parent = toast,
		})
		corner(track, 2)
		local fill = library:Create("Frame", {
			Name = "Fill",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = tint,
			ZIndex = 3,
			Parent = track,
		})
		corner(fill, 2)

		local function overControl(pos)
			if closeBtn.Visible and insideObj(closeBtn, pos) then return true end
			for _, b in ipairs(btns) do
				if insideObj(b.btn, pos) then return true end
			end
			return false
		end

		--Vẽ lại theo các giá trị lò xo (xuất hiện, chiều cao, vuốt, hover)
		function paint()
			if t.dead then return end
			local W = t.nw
			local appear = appearV
			local o = c01(appear) * (1 - c01(math.abs(swipeV) / (W * 0.85)))
			local function T(base) return c01(1 - (1 - base) * o) end
			local out = t.swiped and 0 or (1 - appear)
			local h = math.max(0, heightV - TOAST_GAP)

			wrapper.Size = UDim2.new(0, W, 0, math.floor(heightV + 0.5))
			slide.Size = UDim2.new(1, 0, 0, h)
			slide.Position = UDim2.new(0.5, dirX * out * (W + 24) + swipeV, 0, h / 2 + dirY * out * 48)
			scale.Scale = lite and 1 or mix(0.92, 1, c01(appear))

			toast.BackgroundColor3 = theme.Header
			toast.BackgroundTransparency = T(0.03)
			line.Color = tint:Lerp(theme.Fill, 0.5)
			line.Transparency = T(mix(0.84, 0.6, hoverV))
			glow.BackgroundColor3 = tint
			glow.BackgroundTransparency = c01(1 - o)
			badge.BackgroundColor3 = tint
			badge.BackgroundTransparency = t.hasImage and 1 or T(0.84)
			imageLabel.ImageTransparency = T(0)
			dot.BackgroundColor3 = tint
			dot.BackgroundTransparency = T(0)
			setIconTransparency(iconObj, T(0))
			titleLabel.TextTransparency = T(0)
			contentLabel.TextTransparency = T(0.04)

			closeBtn.BackgroundTransparency = T(mix(1, 0.88, closeV))
			closeGlyph.paint(theme.SubText:Lerp(theme.Text, closeV))
			closeGlyph.fade(T(mix(TOUCH and 0.2 or mix(0.65, 0.25, hoverV), 0, closeV)))

			track.BackgroundTransparency = T(0.92)
			fill.BackgroundColor3 = tint
			fill.BackgroundTransparency = T(0.05)
			for _, b in ipairs(btns) do b.paint(T) end
		end

		--Nút hành động
		local function destroyButtons()
			for _, b in ipairs(btns) do b.destroy() end
			btns = {}
			if btnRow then
				btnRow:Destroy()
				btnRow = nil
			end
		end

		local function makeButtons(list)
			destroyButtons()
			if type(list) ~= "table" or #list == 0 then return end
			btnRow = library:Create("Frame", {Name = "Actions", BackgroundTransparency = 1, ZIndex = 3, Parent = toast})
			for _, spec in ipairs(list) do
				if type(spec) == "string" or type(spec) == "number" then spec = {Text = tostring(spec)} end
				if type(spec) == "table" then
					local b = {hoverV = 0, down = false}
					local text = tostring(pick(spec, "Text", "text", "Label", "label", "Title", "title") or "OK")
					local styleName = string.lower(tostring(pick(spec, "Style", "style", "Variant", "variant") or "default"))
					local color = pick(spec, "Color", "color")
					if typeof(color) ~= "Color3" then
						color = (styleName == "danger" or styleName == "error") and library.themes.Crimson
							or (styleName == "success" and library.themes.Emerald) or nil
					end
					local solid = styleName == "primary" or styleName == "solid"
					if solid and not color then color = tint end
					local callback = pick(spec, "Callback", "callback", "OnClick", "onClick")
					local keep = pick(spec, "Keep", "keep", "KeepOpen", "keepOpen") == true

					b.btn = library:Create("TextButton", {
						Size = UDim2.new(0, 60, 1, 0),
						BackgroundColor3 = color or theme.Fill,
						ZIndex = 3,
						Parent = btnRow,
					})
					corner(b.btn, 7)
					local bline = stroke(b.btn, color or theme.Fill, 1, 0.9)
					local blabel = library:Create("TextLabel", {
						Size = UDim2.new(1, 0, 1, 0),
						BackgroundTransparency = 1,
						Text = text,
						TextSize = 12,
						Font = Enum.Font.GothamSemibold,
						TextTruncate = Enum.TextTruncate.AtEnd,
						ZIndex = 4,
						Parent = b.btn,
					})
					b.tw = textWidth(text, 12, Enum.Font.GothamSemibold)
					local onKey = color and onColor(color) or theme.Text

					b.paint = function(T)
						local hv = b.hoverV
						if solid then
							b.btn.BackgroundTransparency = T(mix(0, 0.14, hv) + (b.down and 0.12 or 0))
							bline.Transparency = 1
							blabel.TextColor3 = onKey
						elseif color then
							b.btn.BackgroundTransparency = T(mix(0.88, 0.8, hv))
							bline.Transparency = T(mix(0.6, 0.35, hv))
							blabel.TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.3)
						else
							b.btn.BackgroundTransparency = T(mix(0.93, 0.86, hv) - (b.down and 0.04 or 0))
							bline.Transparency = T(mix(0.9, 0.72, hv))
							blabel.TextColor3 = theme.Text
						end
						blabel.TextTransparency = T(0)
					end
					b.hoverM = motor(0, function(v) b.hoverV = v; paint() end, 22, 1)
					interact(b.btn, function(h, d)
						b.down = d
						b.hoverM:Goal(h and 1 or 0)
						paint()
					end)
					b.btn.Activated:Connect(function()
						if t.closed then return end
						safeCall("notify button", callback, handle)
						if not keep then t.close("button") end
					end)
					b.destroy = function()
						b.hoverM:Destroy()
					end
					table.insert(btns, b)
				end
			end
			if #btns == 0 then
				btnRow:Destroy()
				btnRow = nil
			end
		end

		function fit()
			if t.dead then return end
			local W = t.nw
			local hasBadge = badge.Visible
			local leftX = 14 + (hasBadge and 40 or 0)
			local rightPad = closeBtn.Visible and (CLOSE + 16) or 14
			local tw = math.max(60, W - leftX - rightPad)
			local hasTitle, hasBody = titleLabel.Visible, contentLabel.Visible
			local bodySize = hasTitle and 12 or 13
			contentLabel.TextSize = bodySize
			contentLabel.Font = Enum.Font.GothamMedium
			local titleH = hasTitle and 18 or 0
			local bodyH = hasBody and textHeight(contentLabel.Text, bodySize, Enum.Font.GothamMedium, tw, st.rich == true, true) or 0
			local gap = (hasTitle and hasBody) and 3 or 0
			local block = titleH + gap + bodyH
			local blockH = math.max(block, hasBadge and 28 or 0)
			local top = 14
			local textTop = top + math.floor((blockH - block) / 2)

			titleLabel.Position = UDim2.new(0, leftX, 0, textTop)
			titleLabel.Size = UDim2.new(0, tw, 0, titleH)
			contentLabel.Position = UDim2.new(0, leftX, 0, textTop + titleH + gap)
			contentLabel.Size = UDim2.new(0, tw, 0, bodyH)

			local bottom = top + blockH
			if btnRow and #btns > 0 then
				local rowY = bottom + 10
				local avail = W - leftX - 14
				local gapB = 6
				local sum = 0
				for _, b in ipairs(btns) do
					b.w = math.max(56, b.tw + 24)
					sum = sum + b.w
				end
				local gaps = gapB * (#btns - 1)
				local k = (sum + gaps) > avail and ((avail - gaps) / sum) or 1
				local x = 0
				for _, b in ipairs(btns) do
					local bw = math.max(24, math.floor(b.w * k))
					b.btn.Position = UDim2.new(0, x, 0, 0)
					b.btn.Size = UDim2.new(0, bw, 1, 0)
					x = x + bw + gapB
				end
				btnRow.Position = UDim2.new(0, leftX, 0, rowY)
				btnRow.Size = UDim2.new(0, avail, 0, BTN_H)
				bottom = rowY + BTN_H
			end
			local total = math.max(48, bottom + (track.Visible and 22 or 14))
			t.h = total
			local goal = total + TOAST_GAP
			if t.first then
				t.first = false
				heightM:Snap(goal)
			else
				heightM:Goal(goal)
			end
		end

		--Áp state (title, content, type, icon, ...) lên giao diện; gọi lại được bất cứ lúc nào (Update)
		local function refresh()
			if t.dead then return end
			st = handle.state
			local def, name = statusOf(st.kind)
			t.kindName = name
			tint = typeof(st.color) == "Color3" and st.color or ((def and def[1]) or theme.Accent)
			local spec = st.icon
			if spec == nil and def then spec = def[2] end
			if spec == false then spec = nil end
			iconColor = typeof(st.iconColor) == "Color3" and st.iconColor or tint

			local key = spec ~= nil and tostring(spec) or ""
			if key ~= iconKey then
				iconKey = key
				if iconObj then
					iconObj.holder:Destroy()
					iconObj = nil
				end
				if spec ~= nil then
					iconObj = createIcon(badge, spec, 16, iconColor)
					if iconObj then iconObj.holder.ZIndex = 3 end
				end
			end
			paintIcon(iconObj, iconColor)
			t.spin = name == "loading" and st.icon == nil and iconObj ~= nil
			if not t.spin and iconObj then iconObj.holder.Rotation = 0 end
			local img = st.image
			if type(img) == "number" then img = "rbxassetid://" .. tostring(img) end
			local hasImage = type(img) == "string" and img ~= ""
			t.hasImage = hasImage
			imageLabel.Visible = hasImage
			if hasImage then imageLabel.Image = img end
			if iconObj then iconObj.holder.Visible = not hasImage end
			dot.Visible = iconObj == nil and spec ~= nil and not hasImage
			badge.Visible = hasImage or iconObj ~= nil or dot.Visible

			local rich = st.rich == true
			local title = (st.title ~= nil and st.title ~= "") and st.title or nil
			local content = (st.content ~= nil and st.content ~= "") and st.content or nil
			titleLabel.Visible = title ~= nil
			titleLabel.Text = title or ""
			titleLabel.RichText = rich
			titleLabel.TextColor3 = theme.Text
			contentLabel.Visible = content ~= nil
			contentLabel.Text = content or ""
			contentLabel.RichText = rich
			contentLabel.TextColor3 = title and theme.Dim or theme.Text

			t.duration = computeDuration(st)
			t.progTarget = normProgress(st.progress)
			if t.progTarget ~= nil then
				barMode = "progress"
			elseif t.duration then
				barMode = "timer"
			elseif name == "loading" then
				barMode = "loading"
			else
				barMode = "none"
			end
			if st.showBar == false then barMode = "none" end
			track.Visible = barMode ~= "none"
			if barMode ~= "loading" then fill.Position = UDim2.new(0, 0, 0, 0) end
			if barMode == "progress" and t.progShown == 0 and t.progTarget and t.progTarget > 0 and t.first then
				t.progShown = t.progTarget
			end

			closeBtn.Visible = st.closable ~= false
			if t.btnSrc ~= st.buttons then
				t.btnSrc = st.buttons
				makeButtons(st.buttons)
			end
			fit()
			paint()
		end
		t.refresh = function()
			t.elapsed = 0
			refresh()
		end
		--đổi accent / theme khi toast đang hiện thì toast cũng đổi màu theo
		local themeFn = onTheme(function()
			if t.dead or t.closed then return end
			refresh()
		end)

		--Dọn dẹp / đóng
		function t.destroy()
			if t.dead then return end
			t.dead = true
			offTheme(themeFn)
			for _, m in ipairs({appearM, heightM, swipeM, hoverM, closeM}) do
				if m then m:Destroy() end
			end
			destroyButtons()
			wrapper:Destroy()
			removeValue(holder.list, t)
			removeValue(library.toasts, t)
			handle._t = nil
		end

		function t.close(reason, swipeDir)
			if t.closed then return end
			t.closed = true
			t.held = false
			handle.Closed = true
			removeValue(holder.list, t)
			removeValue(library.toasts, t)
			if toastDrag and toastDrag.t == t then toastDrag = nil end
			if swipeDir then
				t.swiped = true
				swipeM:Goal(swipeDir * (t.nw + 80))
			end
			appearM.w, appearM.d = 18, 1
			appearM:Goal(0)
			fireClosed(handle, reason or "api")
			task.delay(0.16, function()
				if not t.dead then
					heightM.w, heightM.d = 16, 1
					heightM:Goal(0)
				end
			end)
			task.delay(0.6, t.destroy)
		end

		function t.click()
			safeCall("notify callback", st.callback, handle)
			local fns = {}
			for i, fn in ipairs(handle._clickFns) do fns[i] = fn end
			for _, fn in ipairs(fns) do safeCall("notify OnClick", fn, handle) end
			if st.clickToDismiss ~= false then t.close("click") end
		end

		function t.tick(dt)
			if t.spin and iconObj then
				t.spinAngle = (t.spinAngle + dt * 420) % 360
				iconObj.holder.Rotation = t.spinAngle
			end
			local paused = t.paused or t.held or (t.hover and st.pauseOnHover ~= false)
			if t.duration and not paused then
				t.elapsed = t.elapsed + dt
				if t.elapsed >= t.duration then
					t.close("timeout")
					return
				end
			end
			if barMode == "timer" then
				fill.Size = UDim2.new(1 - c01(t.elapsed / t.duration), 0, 1, 0)
			elseif barMode == "progress" then
				local target = t.progTarget or 0
				t.progShown = t.progShown + (target - t.progShown) * c01(dt * 12)
				fill.Size = UDim2.new(c01(t.progShown), 0, 1, 0)
			elseif barMode == "loading" then
				fill.Size = UDim2.new(0.35, 0, 1, 0)
				fill.Position = UDim2.new((os.clock() * 0.8) % 1.5 - 0.35, 0, 0, 0)
			end
		end

		function t.dragMove(input)
			local d = toastDrag
			if not d or d.t ~= t or t.closed then return end
			local delta = (input.Position - d.start) / library.uiScale
			if not d.moved and (math.abs(delta.X) > 8 or math.abs(delta.Y) > 8) then d.moved = true end
			if d.moved and st.swipe ~= false then
				local dx = delta.X
				if dirX ~= 0 and dx * dirX < 0 then dx = dx * 0.25 end --kéo ngược chiều: có lực cản
				swipeM:Snap(dx)
			end
		end

		function t.dragEnd(d)
			t.held = false
			if t.closed then return end
			if d.moved then
				if st.swipe ~= false and math.abs(swipeV) > t.nw * 0.3 then
					t.close("swipe", swipeV > 0 and 1 or -1)
				else
					swipeM:Goal(0)
				end
			else
				t.click()
			end
		end

		function t.resize()
			if t.dead then return end
			t.nw = toastWidth(st)
			if not t.closed then holder.frame.Size = UDim2.new(0, t.nw, 1, -24) end
			fit()
			paint()
		end

		--Lò xo (tạo sau khi paint đã sẵn sàng)
		appearM = motor(0, function(v) appearV = v; paint() end, 14, 0.85)
		heightM = motor(0, function(v) heightV = v; paint() end, 16, 1)
		swipeM = motor(0, function(v) swipeV = v; paint() end, 18, 0.9)
		hoverM = motor(0, function(v) hoverV = v; paint() end, 20, 1)
		closeM = motor(0, function(v) closeV = v; paint() end, 22, 1)
		t.first = true

		toast.MouseEnter:Connect(function()
			if TOUCH or t.closed then return end
			t.hover = true
			hoverM:Goal(1)
		end)
		toast.MouseLeave:Connect(function()
			if TOUCH then return end
			t.hover = false
			hoverM:Goal(0)
		end)
		toast.InputBegan:Connect(function(input)
			if t.closed or not isPress(input) then return end
			if overControl(input.Position) then return end
			t.held = true
			toastDrag = {t = t, input = input, start = input.Position, moved = false}
			ensureToastDrag()
		end)
		interact(closeBtn, function(h)
			closeM:Goal(h and 1 or 0)
		end)
		closeBtn.Activated:Connect(function()
			t.close("close")
		end)

		--đăng ký + giới hạn số toast cùng lúc
		library.toasts = library.toasts or {}
		table.insert(holder.list, t)
		table.insert(library.toasts, t)
		startToastLoop()

		refresh()
		appearM:Goal(1)
		if st.sound ~= nil and st.sound ~= false then playToastSound(st.sound, st.volume) end

		local maxN = tonumber(library.maxNotifications) or (TOUCH and 3 or 6)
		while #holder.list > maxN do
			local victim
			for _, other in ipairs(holder.list) do
				if other ~= t and other.duration ~= nil then
					victim = other
					break
				end
			end
			victim = victim or holder.list[1]
			if not victim or victim == t then break end
			victim.close("limit")
		end
	end

	local function newToastHandle(state)
		local h = {Closed = false, state = state, _closeFns = {}, _clickFns = {}}

		--Close() dùng được cả "h:Close()" lẫn "h.Close()"
		h.Close = function(a, b)
			local reason = (a == h) and b or a
			if h.Closed then return end
			if h._t then
				h._t.close(type(reason) == "string" and reason or "api")
			else
				h.Closed = true
				fireClosed(h, "api")
			end
		end
		local function apply(self)
			if self._t then self._t.refresh() end
			return self
		end
		function h:Update(info)
			if type(info) ~= "table" then info = {Content = tostring(info)} end
			for k, v in pairs(readInfo(info)) do self.state[k] = v end
			return apply(self)
		end
		function h:SetTitle(v) self.state.title = v ~= nil and tostring(v) or ""; return apply(self) end
		function h:SetContent(v) self.state.content = v ~= nil and tostring(v) or ""; return apply(self) end
		function h:SetType(v)
			self.state.kind = v ~= nil and string.lower(tostring(v)) or "default"
			self.state.icon = nil
			return apply(self)
		end
		function h:SetIcon(v) self.state.icon = v; return apply(self) end
		function h:SetProgress(v) self.state.progress = v == nil and false or v; return apply(self) end
		function h:SetDuration(v) self.state.duration = v; self.state.persistent = nil; return apply(self) end
		function h:Pause() if self._t then self._t.paused = true end return self end
		function h:Resume() if self._t then self._t.paused = false end return self end
		function h:Restart() if self._t then self._t.elapsed = 0 end return self end
		function h:IsOpen() return not self.Closed end
		function h:IsPaused() return self._t ~= nil and self._t.paused == true end
		function h:GetTitle() return self.state.title end
		function h:GetContent() return self.state.content end
		function h:GetType() return self.state.kind end
		function h:GetProgress() return normProgress(self.state.progress) end
		function h:GetDuration()
			if self._t then return self._t.duration end
			return computeDuration(self.state)
		end
		function h:GetTimeLeft()
			local t = self._t
			if t and t.duration then return math.max(0, t.duration - t.elapsed) end
			return nil
		end
		function h:SetColor(v) self.state.color = v; return apply(self) end
		function h:SetImage(v) self.state.image = v == nil and false or v; return apply(self) end
		function h:SetButtons(list) self.state.buttons = list or false; return apply(self) end
		function h:SetClosable(v) self.state.closable = v ~= false; return apply(self) end
		function h:SetCallback(fn) self.state.callback = typeof(fn) == "function" and fn or nil; return self end
		function h:OnClick(fn)
			if typeof(fn) ~= "function" then return {Disconnect = function() end} end
			table.insert(self._clickFns, fn)
			return {Disconnect = function() removeValue(self._clickFns, fn) end}
		end
		function h:OnClose(fn)
			if typeof(fn) ~= "function" then return {Disconnect = function() end} end
			table.insert(self._closeFns, fn)
			return {Disconnect = function() removeValue(self._closeFns, fn) end}
		end
		return h
	end

	function library:Notify(info, duration, extra)
		if type(info) == "string" or type(info) == "number" then
			if type(duration) == "string" then
				info = {Title = tostring(info), Content = duration, Duration = extra}
			else
				info = {Content = tostring(info), Duration = duration}
			end
		elseif type(info) ~= "table" then
			info = {Content = tostring(info), Duration = duration}
		end

		local handle = rawget(info, "_handle") --toast xếp hàng trước Init đã có sẵn handle
		if not handle then
			local copy = {}
			for k, v in pairs(info) do copy[k] = v end
			if duration ~= nil and type(info) == "table" and pick(copy, "Duration", "Time", "duration", "time") == nil
				and type(duration) == "number" then
				copy.Duration = duration
			end
			local state = {}
			if type(self.notifyDefaults) == "table" then
				for k, v in pairs(readInfo(self.notifyDefaults)) do state[k] = v end
			end
			for k, v in pairs(readInfo(copy)) do state[k] = v end
			if state.id ~= nil then
				local old = self.toastIds and self.toastIds[state.id]
				if old and not old.Closed then
					for k, v in pairs(state) do old.state[k] = v end
					if old._t then old._t.refresh() end
					return old
				end
			end
			handle = newToastHandle(state)
			if state.id ~= nil then
				self.toastIds = self.toastIds or {}
				self.toastIds[state.id] = handle
			end
		end

		if not self.root then
			self.pendingNotify = self.pendingNotify or {}
			table.insert(self.pendingNotify, {_handle = handle})
			return handle
		end
		if not handle.Closed then buildToast(handle) end
		return handle
	end

	function library:SetNotifyPosition(pos)
		self.notifyPosition = pos
	end

	--Toast mặc định cho mọi Notify, vd library:SetNotifyDefaults({Duration = 6, PauseOnHover = true, Position = "TopCenter"})
	function library:SetNotifyDefaults(tbl)
		self.notifyDefaults = type(tbl) == "table" and tbl or nil
	end
	function library:SetMaxNotifications(n)
		self.maxNotifications = tonumber(n)
	end
	function library:SetNotifyWidth(n)
		self.notifyWidth = tonumber(n)
		if self.root then self:_refreshNotify() end
	end
	--Danh sách handle của các toast đang hiện
	function library:GetNotifications()
		local out = {}
		for _, t in ipairs(self.toasts or {}) do
			if t.handle then out[#out + 1] = t.handle end
		end
		return out
	end

	--Lối tắt: library:NotifySuccess("Xong") | NotifyError("Lỗi", "chi tiết", 5) | NotifyWarning | NotifyInfo | NotifyLoading
	for _, kind in ipairs({"Success", "Error", "Warning", "Info", "Loading"}) do
		library["Notify" .. kind] = function(self, info, duration, extra)
			if type(info) == "table" then
				local copy = {}
				for k, v in pairs(info) do copy[k] = v end
				copy.Type = kind
				return self:Notify(copy, duration)
			end
			if type(info) == "string" and type(duration) == "string" then
				return self:Notify({Title = info, Content = duration, Duration = extra, Type = kind})
			end
			return self:Notify({Content = tostring(info), Duration = duration, Type = kind})
		end
	end

	function library:ClearNotifications()
		local list = {}
		for i, t in ipairs(self.toasts or {}) do list[i] = t end
		for _, t in ipairs(list) do t.close("clear") end
		for _, item in ipairs(self.pendingNotify or {}) do
			if item._handle and not item._handle.Closed then
				item._handle.Closed = true
				fireClosed(item._handle, "clear")
			end
		end
		self.pendingNotify = nil
	end

	--Bề rộng toast / vị trí theo màn hình mới (gọi từ Relayout)
	function library:_refreshNotify()
		for _, t in ipairs(self.toasts or {}) do
			if t.resize then t.resize() end
		end
	end


	return {create = createLabel, api = labelApi, normalize = normalizeLabel}
end)()

local function loadOptions(option, holder)
	for _, newOption in next, option.options do
		if newOption.type == "label" then
			labelKit.create(newOption, option)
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
	--AddLabel("chữ") | AddLabel("chữ", {style = "info", ...}) | AddLabel({text, title, style, icon, value, color, rich, copy, callback, ...})
	--Xem mô tả đầy đủ ở khối LABEL v5. Gọi sau library:Init() thì label hiện ngay.
	function parent:AddLabel(option, extra)
		if type(option) == "string" or type(option) == "number" then
			local text = tostring(option)
			option = type(extra) == "table" and extra or {}
			if option.text == nil and option.Text == nil then option.text = text end
		elseif typeof(option) ~= "table" then
			option = {}
		end
		labelKit.normalize(option)
		option.icon = option.icon or option.Icon
		option.Icon = nil
		option.type = "label"
		option.position = #self.options
		table.insert(self.options, option)
		labelKit.api(option)
		if self.content and library.base then
			labelKit.create(option, self)
		end

		return option
	end

	function parent:AddDivider()
		local option = {type = "divider", position = #self.options}
		table.insert(self.options, option)

		return option
	end

	function parent:AddToggle(option)
		option = typeof(option) == "table" and option or {}
		option.icon = option.icon or option.Icon
		option.text = tostring(option.text)
		option.state = typeof(option.state) == "boolean" and option.state or false
		option.callback = typeof(option.callback) == "function" and option.callback or function() end
		option.type = "toggle"
		option.position = #self.options
		option.flag = option.flag or option.text
		library.flags[option.flag] = option.state
		table.insert(self.options, option)
		toggleApi(option)

		return option
	end

	function parent:AddButton(option)
		option = typeof(option) == "table" and option or {}
		option.icon = option.icon or option.Icon
		option.text = tostring(option.text)
		option.callback = typeof(option.callback) == "function" and option.callback or function() end
		option.type = "button"
		option.position = #self.options
		option.flag = option.flag or option.text
		table.insert(self.options, option)
		buttonApi(option)

		return option
	end

	function parent:AddBind(option)
		option = typeof(option) == "table" and option or {}
		option.icon = option.icon or option.Icon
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
		option.icon = option.icon or option.Icon
		option.text = tostring(option.text)
		option.callback = typeof(option.callback) == "function" and option.callback or function() end
		option.type = "slider"
		option.position = #self.options
		option.flag = option.flag or option.text
		sliderInit(option)
		table.insert(self.options, option)
		sliderApi(option)

		return option
	end

	function parent:AddList(option)
		option = typeof(option) == "table" and option or {}
		option.icon = option.icon or option.Icon
		option.text = tostring(option.text)
		option.callback = typeof(option.callback) == "function" and option.callback or function() end
		option.open = false
		option.type = "list"
		option.position = #self.options
		option.flag = option.flag or option.text
		listInit(option)
		table.insert(self.options, option)
		listApi(option)

		return option
	end

	function parent:AddBox(option)
		option = typeof(option) == "table" and option or {}
		option.icon = option.icon or option.Icon
		option.text = tostring(option.text == nil and "" or option.text)
		option.placeholder = option.placeholder or option.Placeholder
		option.callback = typeof(option.callback) == "function" and option.callback or function() end
		option.type = "box"
		option.position = #self.options
		if option.flag == nil or option.flag == "" then
			option.flag = option.text ~= "" and option.text or ("Box_" .. tostring(option.position))
		end
		boxInit(option)
		library.flags[option.flag] = option.value
		table.insert(self.options, option)
		boxApi(option)

		return option
	end

	function parent:AddColor(option)
		option = typeof(option) == "table" and option or {}
		option.icon = option.icon or option.Icon
		option.text = tostring(option.text)
		option.callback = typeof(option.callback) == "function" and option.callback or function() end
		option.type = "color"
		option.position = #self.options
		option.flag = option.flag or option.text
		local wantRainbow = option.rainbow == true
		option.rainbow = false
		colorInit(option)
		library.flags[option.flag] = option.color
		if option.alphaEnabled then
			library.flags[option.flag .. "_alpha"] = option.alpha
		end
		table.insert(self.options, option)
		colorApi(option)
		if wantRainbow then option:SetRainbow(true) end

		return option
	end

	function parent:AddFolder(title, icon)
		if type(title) == "table" then
			icon = icon or title.Icon or title.icon
			title = title.Title or title.title
		end
		local option = {}
		option.title = tostring(title)
		option.icon = icon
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

function library:CreateWindow(title, icon)
	if type(title) == "table" then
		icon = icon or title.Icon or title.icon
		title = title.Title or title.title
	end
	local window = {title = tostring(title), icon = icon, options = {}, open = true, canInit = true, init = false, position = #self.windows}
	getFnctions(window)

	table.insert(library.windows, window)

	return window
end

--Thông báo: library:Notify được định nghĩa trong khối NOTIFY v5 (phía trên, cạnh AddLabel)

--Nút tròn bật / tắt UI trên điện thoại (kéo được): nền đen, viền LED chạy quanh, không icon, có hiệu ứng khi ẩn / hiện
local function clampMobileButton()
	local btn = library.mobileGui
	if not btn then return end
	local half = library._pick(48, 44, 40) / 2
	local screen = screenSize()
	local p = btn.Position
	btn.Position = UDim2.new(0, math.clamp(p.X.Offset, half, math.max(half, screen.X - half)), 0, math.clamp(p.Y.Offset, half, math.max(half, screen.Y - half)))
end

local function createMobileButton()
	if library.mobileGui or not library.root then return end
	local size = library._pick(48, 44, 40)
	local RING = 2 --độ dày viền LED

	--nút: tròn, đen, không icon
	local btn = library:Create("TextButton", {
		Name = "MobileToggle",
		ZIndex = POPUP_Z - 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, START_X + 16, 0, 90),
		Size = UDim2.new(0, size, 0, size),
		BackgroundColor3 = Color3.fromRGB(6, 6, 6),
		Parent = library.root
	})
	corner(btn, size / 2)
	local pressScale = library:Create("UIScale", {Parent = btn})

	--viền LED: UIStroke + UIGradient xoay. Đầu sáng chạy quanh nút, phần còn lại của vòng chỉ le lói.
	--library.mobileLed = "rainbow" cho LED đổi màu cầu vồng (mặc định theo màu accent).
	local sweep = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.18, 0.55),
		NumberSequenceKeypoint.new(0.4, 0.88),
		NumberSequenceKeypoint.new(1, 0.88),
	})
	local grads = {}
	local function addGradient(parent)
		grads[#grads + 1] = library:Create("UIGradient", {Transparency = sweep, Parent = parent})
	end
	local ledStroke = library:Create("UIStroke", {
		Name = "LED",
		Thickness = RING,
		Color = Color3.new(1, 1, 1),
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = btn
	})
	addGradient(ledStroke)

	--quầng sáng mờ bên ngoài viền (2 lớp, cùng gradient xoay)
	local function halo(extra, thickness)
		local f = library:Create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.new(0, size + extra, 0, size + extra),
			BackgroundTransparency = 1,
			Parent = btn
		})
		corner(f, (size + extra) / 2)
		local st = library:Create("UIStroke", {
			Thickness = thickness,
			Color = Color3.new(1, 1, 1),
			Transparency = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = f
		})
		addGradient(st)
		return st
	end
	local halo1 = halo(RING * 2, 4)
	local halo2 = halo(RING * 2 + 6, 6)

	local function paintLed()
		local seq = ColorSequence.new({
			ColorSequenceKeypoint.new(0, theme.Accent),
			ColorSequenceKeypoint.new(0.5, theme.Accent2),
			ColorSequenceKeypoint.new(1, theme.Accent),
		})
		for _, g in ipairs(grads) do
			g.Color = seq
		end
	end
	paintLed()
	onTheme(paintLed)

	library.mobileGui = btn
	clampMobileButton()

	--hiệu ứng: scaleM = nhấn / kéo / nảy khi bật tắt, openM = UI đang mở (1) hay ẩn (0), burstM = LED bừng sáng
	local scaleM = motor(1, function(v) pressScale.Scale = v end, 24, 0.5)
	local openM = motor(library.open and 1 or 0, function() end, 8, 1)
	local burstM = motor(0, function() end, 4.5, 1)

	--vòng sóng lan ra khi HIỆN UI, thu vào khi ẨN UI
	local function ripple(opening, reach, thickness)
		local ring = library:Create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			BackgroundTransparency = 1,
			ZIndex = 2,
			Parent = btn
		})
		corner(ring, 1000)
		local rs = library:Create("UIStroke", {
			Thickness = thickness,
			Color = library.mobileLed == "rainbow" and chroma() or theme.Accent,
			Transparency = opening and 0.1 or 0.8,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = ring
		})
		local small, big = size + RING * 2, size * reach
		if opening then
			ring.Size = UDim2.new(0, small, 0, small)
			tween(ring, 0.6, {Size = UDim2.new(0, big, 0, big)}, Enum.EasingStyle.Quart)
			tween(rs, 0.6, {Transparency = 1, Thickness = 0.5}, Enum.EasingStyle.Quad)
			task.delay(0.65, function() ring:Destroy() end)
		else
			ring.Size = UDim2.new(0, big, 0, big)
			tween(ring, 0.32, {Size = UDim2.new(0, small, 0, small)}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			tween(rs, 0.32, {Transparency = 0.2}, Enum.EasingStyle.Quad)
			task.delay(0.32, function()
				if ring.Parent then
					tween(rs, 0.16, {Transparency = 1}, Enum.EasingStyle.Quad)
				end
			end)
			task.delay(0.5, function() ring:Destroy() end)
		end
	end

	--library:Close() gọi hàm này mỗi lần bật / tắt UI (kể cả khi bấm phím tắt)
	library.mobileFx = function(open)
		openM:Goal(open and 1 or 0)
		burstM:Snap(1)
		burstM:Goal(0)
		scaleM:Snap(open and 0.8 or 0.86)
		scaleM:Goal(1)
		ripple(open, open and 2.4 or 2.1, open and 2.5 or 1.6)
		if open then
			task.delay(0.09, function()
				if btn.Parent then
					ripple(true, 1.8, 1.2)
				end
			end)
		end
	end

	--LED chạy quanh nút: mở UI thì quay nhanh + sáng; ẩn UI thì quay chậm, mờ và "thở" như đèn chờ
	local angle, wasRainbow, loop = 0, false, nil
	loop = bind(runService.RenderStepped, function(dt)
		if not btn.Parent then
			loop:Disconnect()
			return
		end
		local t = tick()
		local o, b = openM.pos, burstM.pos
		angle = (angle + (mix(40, 150, o) + 520 * b) * dt) % 360
		local breath = (1 - o) * (0.5 + 0.5 * math.sin(t * 2.4))
		local glow = c01(mix(0.5 + 0.3 * breath, 1, o) + 0.4 * b)
		ledStroke.Transparency = c01(1 - glow)
		ledStroke.Thickness = RING + 1.2 * b
		halo1.Transparency = c01(1 - (0.3 * glow * (0.4 + 0.6 * o) + 0.3 * b))
		halo2.Transparency = c01(1 - (0.14 * glow * (0.3 + 0.7 * o) + 0.2 * b))
		local rainbow = library.mobileLed == "rainbow"
		if rainbow then
			local h = (t % 6) / 6
			local keys = {}
			for i = 0, 5 do
				keys[#keys + 1] = ColorSequenceKeypoint.new(i / 5, Color3.fromHSV((h + i / 5) % 1, 0.85, 1))
			end
			local seq = ColorSequence.new(keys)
			for _, g in ipairs(grads) do
				g.Color = seq
				g.Rotation = angle
			end
		else
			if wasRainbow then
				paintLed()
			end
			for _, g in ipairs(grads) do
				g.Rotation = angle
			end
		end
		wasRainbow = rainbow
	end)

	local startInput, startMouse, startPosV, moved
	btn.InputBegan:Connect(function(input)
		if isPress(input) then
			startInput = input
			startMouse = input.Position
			startPosV = btn.Position
			moved = false
			scaleM:Goal(0.9)
		end
	end)
	bind(inputService.InputChanged, function(input)
		if not startInput then return end
		if input.UserInputType == moveInput or (input.UserInputType == touchInput and input == startInput) then
			local d = (input.Position - startMouse) / library.uiScale
			if d.Magnitude > (TOUCH and 10 or 6) then
				if not moved then
					scaleM:Goal(1.1) --đang kéo: nút phồng nhẹ
				end
				moved = true
			end
			if moved then
				local screen = screenSize()
				local half = size / 2
				btn.Position = UDim2.new(0, math.clamp(startPosV.X.Offset + d.X, half, math.max(half, screen.X - half)), 0, math.clamp(startPosV.Y.Offset + d.Y, half, math.max(half, screen.Y - half)))
			end
		end
	end)
	bind(inputService.InputEnded, function(input)
		if startInput and isPress(input) then
			scaleM:Goal(1)
			if not moved then
				library:Close()
			end
			startInput = nil
		end
	end)
end

--Bàn phím ảo: đẩy cả UI lên khi ô nhập đang focus nằm dưới bàn phím
local function avoidKeyboard()
	if not library.root then return end
	local shift = 0
	pcall(function()
		local box = inputService:GetFocusedTextBox()
		if box and inputService.OnScreenKeyboardVisible and library.base and box:IsDescendantOf(library.base) then
			local screenH = physicalSize().Y
			local inset = guiService:GetGuiInset().Y
			local kbTop = inputService.OnScreenKeyboardPosition.Y
			if kbTop <= 0 or kbTop >= screenH + inset then
				kbTop = (screenH + inset) * 0.5 --không đọc được vị trí bàn phím: coi như che nửa dưới màn hình
			end
			local current = -library.root.Position.Y.Offset
			local bottom = box.AbsolutePosition.Y + current + box.AbsoluteSize.Y + inset + 14
			shift = math.clamp(bottom - kbTop, 0, screenH * 0.7)
		end
	end)
	if math.abs(shift - (library.kbShift or 0)) < 1 then return end
	library.kbShift = shift
	tween(library.root, 0.2, {Position = UDim2.fromOffset(0, -shift)})
end

--Tính lại co giãn + vị trí khi màn hình đổi kích thước (xoay màn hình, kéo cửa sổ, đổi độ phân giải)
function library:Relayout()
	if not self.base or not self.root then return end
	if self.activePopup then
		self.activePopup:Close()
	end
	hideTip()
	applyScale()
	local screen = screenSize()
	for _, window in next, self.windows do
		if window.main then
			local ty
			if window.moved then
				local p = window.main.Position
				ty = math.clamp(p.Y.Offset, 0, math.max(0, screen.Y - HEADER_H))
				window.main.Position = UDim2.new(p.X.Scale, math.clamp(p.X.Offset, 0, math.max(0, screen.X - WIDTH)), p.Y.Scale, ty)
			else
				local sx, sy = windowSlot(window.position or 0)
				ty = sy
				window.main.Position = UDim2.fromOffset(sx, sy)
			end
			window.targetY = ty
			if window.refreshLayout then
				window.refreshLayout()
			end
		end
	end
	clampMobileButton()
	avoidKeyboard()
	if self._refreshNotify then
		pcall(self._refreshNotify, self)
	end
end

--Xếp lại toàn bộ window theo vị trí mặc định (bỏ vị trí người dùng đã kéo)
function library:Arrange()
	for _, window in next, self.windows do
		window.moved = false
	end
	self:Relayout()
end

--library:SetScale("auto") hoặc library:SetScale(1.25)
function library:SetScale(value)
	if type(value) == "number" then
		self.scaleSetting = math.clamp(value, 0.4, 4)
	else
		self.scaleSetting = "auto"
	end
	if self.base then
		self:Relayout()
	end
end

local relayoutToken = 0
local function scheduleRelayout()
	relayoutToken = relayoutToken + 1
	local token = relayoutToken
	task.delay(0.08, function()
		if token == relayoutToken and library.base then
			library:Relayout()
		end
	end)
end

local function hookDeviceEvents()
	bind(library.base:GetPropertyChangedSignal("AbsoluteSize"), scheduleRelayout)
	local function hookCamera()
		local cam = workspace.CurrentCamera
		if cam then
			bind(cam:GetPropertyChangedSignal("ViewportSize"), scheduleRelayout)
		end
	end
	hookCamera()
	bind(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
		hookCamera()
		scheduleRelayout()
	end)
	bind(inputService.TextBoxFocused, function()
		task.delay(0.3, avoidKeyboard)
	end)
	bind(inputService.TextBoxFocusReleased, function()
		task.delay(0.05, avoidKeyboard)
	end)
	pcall(function()
		bind(inputService:GetPropertyChangedSignal("OnScreenKeyboardVisible"), function()
			task.delay(0.2, avoidKeyboard)
		end)
	end)
end

function library:Init()
	local first = not self.base
	if first then
		self.device = self.device or detectDevice()
		if self.touch == nil then
			self.touch = detectTouch()
		end
		TOUCH = self.touch
		if self.compact == nil then
			self.compact = self.device == "Phone"
		end
		applyMetrics()
		if self.lite == nil then
			self.lite = self.device == "Phone"
		end
	end

	self.base = self.base or self:Create("ScreenGui")
	self.base.Name = "ToraScript"
	self.base.ResetOnSpawn = false
	self.base.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	pcall(function()
		self.base.DisplayOrder = 999
	end)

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

	--mọi thứ nằm trong root; root được UIScale co giãn theo màn hình
	self.root = self.root or self:Create("Frame", {
		Name = "Root",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Parent = self.base
	})
	self.scaleObj = self.scaleObj or self:Create("UIScale", {Parent = self.root})

	--điểm gốc để tính vị trí popup, không phụ thuộc vào GuiInset
	self.origin = self.origin or self:Create("Frame", {
		Name = "Origin",
		Size = UDim2.new(0, 0, 0, 0),
		BackgroundTransparency = 1,
		Parent = self.root
	})

	applyScale()
	if first then
		hookDeviceEvents()
	end

	for _, window in next, self.windows do
		if window.canInit and not window.init then
			window.init = true
			createOptionHolder(window.title, self.root, window)
			loadOptions(window)
		end
	end

	local wantButton = self.mobileButton
	if wantButton == nil then
		wantButton = self.device == "Phone" or self.device == "Tablet"
	end
	if wantButton then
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
	if self.mobileFx then
		pcall(self.mobileFx, self.open)
	end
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

--Huỷ hoàn toàn: gỡ UI và ngắt mọi kết nối. Muốn dùng lại thì chạy lại script để tạo library mới.
function library:Destroy()
	if self.activePopup then
		pcall(function()
			self.activePopup:Close()
		end)
	end
	for _, c in ipairs(connections) do
		pcall(function()
			c:Disconnect()
		end)
	end
	for i = #connections, 1, -1 do
		connections[i] = nil
	end
	for s in next, springs do
		springs[s] = nil
	end
	if self.base then
		self.base:Destroy()
	end
	tipState.frame, tipState.label = nil, nil
	self.base, self.root, self.scaleObj, self.origin = nil, nil, nil, nil
	self.mobileGui, self.mobileFx, self.notifyHolder, self.activePopup = nil, nil, nil, nil
	if self.toastLoop then
		pcall(function()
			self.toastLoop:Disconnect()
		end)
	end
	self.toastLoop, self.toastDragBound = nil, nil
	self.notifyHolders, self.toasts, self.toastIds, self.pendingNotify = nil, nil, nil, nil
end

--Đóng popup khi bấm ra ngoài
bind(inputService.InputBegan, function(input)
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

--Phím bật / tắt UI (đặt library.toggleKey = Enum.KeyCode.RightShift)
bind(inputService.InputBegan, function(input, processed)
	local key = library.toggleKey
	if not key or processed then return end
	local name = typeof(key) == "EnumItem" and key.Name or tostring(key)
	if input.KeyCode.Name == name then
		library:Close()
	end
end)

--Kéo window
bind(inputService.InputChanged, function(input)
	if not dragging then return end
	if input.UserInputType == moveInput or (input.UserInputType == touchInput and input == dragInput) then
		update(input)
	end
end)

bind(inputService.InputEnded, function(input)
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
		bind(game:GetService("Players").LocalPlayer.Idled, function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end)
end)

return library
