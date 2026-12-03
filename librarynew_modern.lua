--[[
	Tora UI Library - v4 (đen trắng, hiện đại, có icon)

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

	Mới trong v3 (chạy tốt trên các thiết bị chạy được executor: PC / điện thoại / máy tính bảng):
		library.device = "Phone" | "Tablet" | "Desktop"             -- tự nhận diện (có thể gán trước khi Init để ép)
		library.touch = true / false                                    -- đang dùng cảm ứng (nút to hơn, dễ bấm hơn)
		Tự co giãn UI theo độ phân giải, xoay màn hình, đổi kích thước cửa sổ:
			library:SetScale("auto")  /  library:SetScale(1.2)         -- "auto" là mặc định
		library:Arrange()                                               -- xếp lại các window cho vừa màn hình
		library:Relayout()                                              -- tính lại bố cục (tự gọi khi đổi kích thước)
		library.toggleKey = Enum.KeyCode.RightShift                     -- phím bật / tắt UI trên PC (mặc định tắt)
		library.notifyPosition = "TopRight" | "BottomRight"             -- mặc định: cảm ứng ở trên, PC ở dưới
		library.lite = true / false                                     -- bỏ bóng đổ cho máy yếu (mặc định bật trên điện thoại)
		Điện thoại: AddBind chạm là chạy (không cần bàn phím), tooltip hiện khi nhấn giữ,
					bàn phím ảo tự đẩy UI lên để không che ô nhập, kéo window / slider mượt hơn

	Mới trong v4 (icon - dùng module Footagesus/Icons: lucide / solar / craft / geist / sfsymbols / gravity):
		library:CreateWindow("Tiêu đề", "lucide:settings")                   -- icon ở tiêu đề window
		window:AddFolder("Tên", "lucide:folder")                              -- icon ở folder
		AddLabel / AddToggle / AddButton / AddBind / AddSlider / AddList / AddBox / AddColor({text = "...", icon = "lucide:zap"})
		library:Notify({Title = "", Content = "", Icon = "lucide:bell"})      -- hoặc Type = "success" | "error" | "warning" | "info"
		Tên icon: "gói:tên" (vd "lucide:home", "solar:home-bold"), hoặc chỉ "home" (dùng gói mặc định), hoặc rbxassetid://... / số
		library:SetIconPack("lucide")                                         -- đổi gói mặc định
		library:AddIcons("custom", {logo = 123456})                           -- thêm icon riêng, dùng như "custom:logo"
		library:GetIcon("lucide:home")  /  library:CreateIcon(parent, "lucide:home", 16, Color3)
		library.useIcons = false                                              -- tắt toàn bộ icon (UI quay về dạng vẽ tay)
		Gói icon chỉ tải khi cần (lần đầu dùng). Tải lỗi hoặc không có tên icon thì UI tự quay về dạng không icon.
	Mới trong v4.1 (Toggle & Button) - mọi hàm dùng được cả trước lẫn sau library:Init():
		local tg = window:AddToggle({text = "...", icon = "lucide:zap", state = false, tooltip = "...", disabled = false, visible = true, callback = function(state) end})
			tg:SetState(bool, silent)  tg:GetState()  tg:Toggle()  tg:OnChanged(fn) -> {Disconnect}
			tg:SetText / GetText / SetIcon / SetTooltip / SetCallback / SetDisabled / IsDisabled / SetVisible / Destroy
		local bt = window:AddButton({text = "...", icon = "lucide:play", style = "primary" | "danger" | "success" | "default", color = Color3, disabled = false, visible = true, loading = false})
			bt:Fire() (= bt:Click())  bt:OnClick(fn) -> {Disconnect}
			bt:SetText / GetText / SetIcon / SetTooltip / SetCallback / SetStyle(style, color) / SetDisabled / IsDisabled / SetLoading / IsLoading / SetVisible / Destroy
		tg.Instance / bt.Instance = GuiObject gốc (có sau Init).  silent = true: chỉ đổi giao diện + flag, không gọi callback.
		Trước Init các hàm chỉ đặt dữ liệu ban đầu (SetState trước Init không gọi callback; Fire trước Init thì có). Callback / OnChanged / OnClick lỗi chỉ in cảnh báo, không làm hỏng UI.
		Style: "primary" = nút đặc màu nhấn, "danger" = đỏ, "success" = xanh lá, color = tự chọn màu. Bấm nút có vệt sáng quét qua (tắt khi library.lite = true).
]]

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
	WIDTH = device == "Phone" and 228 or 248
	START_X = (device == "Phone" or device == "Tablet") and 28 or 20
	START_Y = 20
	if TOUCH then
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
			ScrollBarThickness = TOUCH and 4 or 3,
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

local function createLabel(option, parent)
	local holder = library:Create("Frame", {
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundTransparency = 1,
		Parent = parent.content
	})
	local icon = createIcon(holder, option.icon, 14, theme.SubText)
	local shift = icon and 22 or 0
	local main = library:Create("TextLabel", {
		Position = UDim2.new(0, shift, 0, 0),
		Size = UDim2.new(1, -shift, 1, 0),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 12,
		Font = Enum.Font.GothamMedium,
		TextColor3 = theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = icon and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
		TextWrapped = true,
		Parent = holder
	})
	padding(main, 10, 10, icon and 5 or 0, 0)
	if icon then
		icon.holder.AnchorPoint = Vector2.new(0, 0)
		icon.holder.Position = UDim2.new(0, 10, 0, 5)
	end

	local function fit()
		holder.Size = UDim2.new(1, 0, 0, math.max(24, main.TextBounds.Y + (icon and 10 or 8)))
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
	return function()
		if library.lite then return end
		g.Offset = Vector2.new(-1, 0)
		tween(g, 0.55, {Offset = Vector2.new(1, 0)}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	end
end

--Toggle: công tắc dạng viên thuốc, núm trượt có dấu tích, vầng sáng khi bật, vạch nhấn bên trái hàng.
--Cảm ứng: công tắc và vạch nhấn to hơn; cả hàng đều bấm được.
local function createToggle(option, parent)
	local onP, hoverV, pressV, disV = option.state and 1 or 0, 0, 0, 0
	local disabled = option.disabled == true or option.Disabled == true
	option.disabled = disabled
	option.visible = option.visible ~= false and option.Visible ~= false

	local TRACK_W, TRACK_H = TOUCH and 46 or 40, TOUCH and 26 or 22
	local PAD = 3
	local KNOB = TRACK_H - PAD * 2
	local STRETCH = TOUCH and 6 or 5 --núm dãn ra khi đang nhấn
	local PILL_H = TOUCH and 20 or 16

	local main = library:Create("TextButton", {
		Name = "Toggle",
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, ROW_H),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 1,
		Visible = option.visible,
		Parent = parent.content
	})
	corner(main, 8)
	option.Instance = main

	--vạch nhấn bên trái, dài ra khi bật
	local pill = library:Create("Frame", {
		Name = "Pill",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 2, 0.5, 0),
		Size = UDim2.new(0, 3, 0, 0),
		BackgroundColor3 = theme.Accent,
		BackgroundTransparency = 1,
		Parent = main
	})
	corner(pill, 2)

	local icon, shift = rowIcon(option, main, 10, 0.5, 0)
	local label = library:Create("TextLabel", {
		Name = "Label",
		Position = UDim2.new(0, 10 + shift, 0, 0),
		Size = UDim2.new(1, -(TRACK_W + 28 + shift), 1, 0),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = main
	})

	--vầng sáng mờ quanh công tắc khi bật (bỏ ở chế độ lite)
	local glow = library:Create("Frame", {
		Name = "Glow",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -7, 0.5, 0),
		Size = UDim2.new(0, TRACK_W + 6, 0, TRACK_H + 6),
		BackgroundColor3 = theme.Accent,
		BackgroundTransparency = 1,
		Visible = not library.lite,
		Parent = main
	})
	corner(glow, (TRACK_H + 6) / 2)

	local track = library:Create("Frame", {
		Name = "Track",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0, TRACK_W, 0, TRACK_H),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 0.86,
		Parent = main
	})
	corner(track, TRACK_H / 2)
	local trackStroke = stroke(track, theme.Fill, 1, 0.85)

	local fill = library:Create("Frame", {
		Name = "Fill",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		Parent = track
	})
	corner(fill, TRACK_H / 2)
	accentGradient(fill, 0)

	local knob = library:Create("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, PAD, 0.5, 0),
		Size = UDim2.new(0, KNOB, 0, KNOB),
		BackgroundColor3 = theme.SubText,
		Parent = track
	})
	library:Create("UICorner", {CornerRadius = UDim.new(0.5, 0), Parent = knob}) --luôn tròn kể cả khi núm dãn ra
	--dấu tích trong núm: chỉ hiện khi bật. Không có icon thì núm trơn.
	local check = createIcon(knob, {"lucide:check"}, KNOB - 2, theme.Accent)

	local function paint()
		local q = c01(onP)
		local h, p, dis = hoverV, pressV, disV
		local active = c01(math.max(q, h))

		local w = KNOB + STRETCH * p
		knob.Size = UDim2.new(0, w, 0, KNOB)
		knob.Position = UDim2.new(0, mix(PAD, TRACK_W - PAD - w, onP), 0.5, 0)
		knob.BackgroundColor3 = theme.SubText:Lerp(theme.Dim, c01(h)):Lerp(theme.OnAccent, q)
		knob.BackgroundTransparency = fade(0, dis)
		paintIcon(check, theme.Accent)
		setIconTransparency(check, fade(1 - c01((q - 0.35) / 0.65), dis))

		track.BackgroundTransparency = fade(c01(0.86 - 0.06 * h), dis)
		fill.BackgroundTransparency = fade(c01(1 - q + 0.06 * h * q), dis)
		trackStroke.Color = theme.Fill:Lerp(theme.Accent, q)
		trackStroke.Transparency = fade(c01(mix(mix(0.85, 0.7, h), 0, q)), dis)
		glow.BackgroundColor3 = theme.Accent
		glow.BackgroundTransparency = fade(c01(1 - q * (0.16 + 0.06 * h + 0.08 * p)), dis)

		pill.BackgroundColor3 = theme.Accent
		pill.BackgroundTransparency = fade(c01(1 - q), dis)
		pill.Size = UDim2.new(0, 3, 0, math.floor(PILL_H * q + 0.5))

		main.BackgroundTransparency = c01(mix(mix(1, 0.94, h), 0.91, p))
		label.TextColor3 = theme.Dim:Lerp(theme.Text, active)
		label.TextTransparency = 0.55 * dis
		paintIcon(icon, theme.SubText:Lerp(theme.Text, active))
		setIconTransparency(icon, 0.55 * dis)
	end
	local onM = motor(onP, function(v) onP = v; paint() end, 18, 0.8)
	local hoverM = motor(0, function(v) hoverV = v; paint() end, 22, 1)
	local pressM = motor(0, function(v) pressV = v; paint() end, 26, 0.8)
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
		library.flags[self.flag] = state
		self.state = state
		onM:Goal(state and 1 or 0)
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

	--SetIcon(nil) để bỏ icon
	function option:SetIcon(newIcon)
		if self.destroyed then return end
		if icon then icon.holder:Destroy() end
		self.icon = newIcon
		icon, shift = rowIcon(self, main, 10, 0.5, 0)
		label.Position = UDim2.new(0, 10 + shift, 0, 0)
		label.Size = UDim2.new(1, -(TRACK_W + 28 + shift), 1, 0)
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
local function createButton(option, parent)
	local hoverV, pressV, disV, loadV = 0, 0, 0, 0
	local disabled = option.disabled == true or option.Disabled == true
	local loading = false
	option.disabled = disabled
	option.visible = option.visible ~= false and option.Visible ~= false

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

	local face = library:Create("Frame", {
		Name = "Face",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = tint or theme.Fill,
		BackgroundTransparency = theme.FillAlpha,
		Parent = main
	})
	corner(face, 8)
	local line = stroke(face, tint or theme.Fill, 1, theme.LineAlpha)
	--viền sáng ở cạnh trên, mờ dần xuống dưới: tạo cảm giác nổi nhẹ (tắt ở kiểu primary)
	local lineGrad = library:Create("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new(0, 0.55),
		Enabled = not solid,
		Parent = line
	})

	--lớp màu đặc: nút primary dùng làm nền, các kiểu còn lại hiện khi nhấn
	local fill = library:Create("Frame", {
		Name = "Fill",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		Parent = face
	})
	corner(fill, 8)
	local fillGrad = library:Create("UIGradient", {Rotation = 0, Parent = fill})

	--màu theo kiểu nút; tự cập nhật khi đổi accent
	local function applyColors()
		face.BackgroundColor3 = tint or theme.Fill
		line.Color = tint or theme.Fill
		lineGrad.Enabled = not solid
		fillGrad.Color = tint and ColorSequence.new(tint, tint:Lerp(Color3.new(0, 0, 0), 0.22)) or accentSeq()
	end
	applyColors()
	onTheme(applyColors)

	local sheen = createSheen(face, 8)

	local label = library:Create("TextLabel", {
		Name = "Label",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 13,
		Font = Enum.Font.GothamSemibold,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = face
	})

	--icon nằm cạnh chữ, cả cụm (icon + chữ) căn giữa nút. Tính lại khi đổi chữ, đổi icon, đổi độ rộng.
	local ICON_PX, ICON_GAP = 16, 7
	local icon = createIcon(face, option.icon, ICON_PX, theme.Text)
	local spin, spinTried, spinConn --vòng xoay khi loading: tạo lúc cần
	local function layout()
		local useSpin = loading and spin ~= nil
		if icon then icon.holder.Visible = not useSpin end
		if spin then spin.holder.Visible = useSpin end
		local slot = useSpin and spin or icon
		if not slot then
			label.TextXAlignment = Enum.TextXAlignment.Center
			label.Position = UDim2.new(0, 12, 0, 0)
			label.Size = UDim2.new(1, -24, 1, 0)
			return
		end
		local textW = textService:GetTextSize(label.Text, 13, Enum.Font.GothamSemibold, Vector2.new(9e9, 9e9)).X + 2
		local width = main.AbsoluteSize.X > 0 and main.AbsoluteSize.X / library.uiScale or (WIDTH - 16)
		local labelW = math.max(0, math.min(textW, width - 24 - ICON_PX - ICON_GAP))
		local group = ICON_PX + ICON_GAP + labelW
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Position = UDim2.new(0.5, math.floor(-group / 2 + ICON_PX + ICON_GAP + 0.5), 0, 0)
		label.Size = UDim2.new(0, labelW, 1, 0)
		slot.holder.Position = UDim2.new(0.5, math.floor(-group / 2 + ICON_PX / 2 + 0.5), 0.5, 0)
	end
	layout()
	main:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	--khi nhấn, mặt nút lún vào 1.5px; kiểu thường / màu nhạt thì lóe màu nhấn, kiểu primary thì tối đi một chút
	local function paint()
		local onKey = tintOn or theme.OnAccent
		local dis = disV
		local inset = 1.5 * pressV
		face.Position = UDim2.new(0, inset, 0, inset)
		face.Size = UDim2.new(1, -2 * inset, 1, -2 * inset)
		if solid then
			face.BackgroundTransparency = 1
			line.Transparency = 1
			fill.BackgroundTransparency = fade(c01(mix(mix(0, 0.12, hoverV), 0.26, pressV)), dis)
			label.TextColor3 = onKey
		elseif tint then
			face.BackgroundTransparency = fade(c01(mix(0.9, 0.82, hoverV)), dis)
			line.Transparency = fade(c01(mix(0.62, 0.35, hoverV)), dis)
			fill.BackgroundTransparency = c01(1 - pressV)
			label.TextColor3 = tint:Lerp(Color3.new(1, 1, 1), 0.3):Lerp(onKey, c01(pressV))
		else
			face.BackgroundTransparency = fade(c01(mix(theme.FillAlpha, theme.FillHover, hoverV)), dis)
			line.Transparency = fade(c01(mix(theme.LineAlpha, theme.LineHover, hoverV)), dis)
			fill.BackgroundTransparency = c01(1 - pressV)
			label.TextColor3 = theme.Text:Lerp(onKey, c01(pressV))
		end
		--vô hiệu hoá mờ cả nút; đang loading thì chữ mờ nhẹ, vòng xoay giữ rõ
		label.TextTransparency = c01(math.max(0.55 * dis, 0.4 * loadV))
		paintIcon(icon, label.TextColor3)
		setIconTransparency(icon, 0.55 * dis)
		paintIcon(spin, label.TextColor3)
		setIconTransparency(spin, 0.55 * dis)
	end
	local hoverM = motor(0, function(v) hoverV = v; paint() end, 22, 1)
	local pressM = motor(0, function(v) pressV = v; paint() end, 28, 1)
	local disM = motor(disabled and 1 or 0, function(v) disV = v; paint() end, 20, 1)
	local loadM = motor(0, function(v) loadV = v; paint() end, 18, 1)

	interact(main, function(h, d)
		if disabled or loading then h, d = false, false end
		hoverM:Goal(h and 1 or 0)
		pressM:Goal(d and 1 or 0)
	end)

	local function activate()
		sheen()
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
		layout()
	end

	--SetIcon(nil) để bỏ icon
	function option:SetIcon(newIcon)
		if self.destroyed then return end
		if icon then icon.holder:Destroy() end
		self.icon = newIcon
		icon = createIcon(face, newIcon, ICON_PX, theme.Text)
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

	--SetLoading(true): hiện vòng xoay thay icon, chặn bấm. Dùng khi callback chạy lâu / bất đồng bộ.
	local function stopSpin()
		if spinConn then
			spinConn:Disconnect()
			spinConn = nil
		end
		if spin then spin.holder.Rotation = 0 end
	end
	function option:SetLoading(state)
		if self.destroyed then return end
		state = state and true or false
		if state == loading then return end
		loading = state
		self.loading = state
		if state and not spinTried then
			spinTried = true
			spin = createIcon(face, {"lucide:loader-circle", "lucide:loader-2", "lucide:loader"}, ICON_PX, theme.Text)
		end
		if state then
			hoverM:Goal(0)
			pressM:Goal(0)
			if spin and not spinConn then
				spinConn = runService.Heartbeat:Connect(function(dt)
					spin.holder.Rotation = (spin.holder.Rotation + (dt or 1 / 60) * 420) % 360
				end)
			end
		else
			stopSpin()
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
		stopSpin()
		hideTip()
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

local function createSlider(option, parent)
	local sliding, activeInput
	local fracV, hoverV, slideV = 0, 0, 0
	local KNOB, KNOB_BIG = TOUCH and 16 or 12, TOUCH and 22 or 17

	local function getRange()
		local r = option.max - option.min
		return r == 0 and 1 or r
	end

	local function frac(v)
		return (v - option.min) / getRange()
	end

	local main = library:Create("Frame", {
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, SLIDER_H),
		BackgroundTransparency = 1,
		Parent = parent.content
	})

	local icon, shift = rowIcon(option, main, 10, 0, 5 + VALUE_H / 2)
	local title = library:Create("TextLabel", {
		Position = UDim2.new(0, 10 + shift, 0, 5),
		Size = UDim2.new(1, -84 - shift, 0, VALUE_H),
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
		Size = UDim2.new(0, 58, 0, VALUE_H),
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
		Position = UDim2.new(0, 10, 0, SLIDER_H - 14),
		Size = UDim2.new(1, -20, 0, TOUCH and 8 or 6),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 0.88,
		Parent = main
	})
	corner(track, TOUCH and 4 or 3)

	local fill = library:Create("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = track
	})
	corner(fill, TOUCH and 4 or 3)
	accentGradient(fill, 0)

	local knob = library:Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.new(0, KNOB, 0, KNOB),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = track
	})
	corner(knob, 8)
	local knobStroke = stroke(knob, theme.Background, 2, 0)

	local hitH = TOUCH and 30 or 24
	local hit = library:Create("Frame", {
		Position = UDim2.new(0, 0, 0, SLIDER_H - hitH),
		Size = UDim2.new(1, 0, 0, hitH),
		BackgroundTransparency = 1,
		Parent = main
	})

	local function paint()
		local zero = frac(math.clamp(0, option.min, option.max))
		local a, b = math.min(zero, fracV), math.max(zero, fracV)
		fill.Position = UDim2.new(a, 0, 0, 0)
		fill.Size = UDim2.new(b - a, 0, 1, 0)
		local grow = c01(slideV + hoverV * 0.6)
		local sz = mix(KNOB, KNOB_BIG, grow)
		knob.Size = UDim2.new(0, sz, 0, sz)
		knob.Position = UDim2.new(fracV, 0, 0.5, 0)
		knobStroke.Color = theme.Background
		valueStroke.Color = theme.Fill:Lerp(theme.Accent, c01(slideV))
		valueStroke.Transparency = c01(mix(theme.LineAlpha, 0, c01(slideV)))
		paintIcon(icon, theme.SubText:Lerp(theme.Text, c01(math.max(slideV, hoverV))))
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

	bind(inputService.InputChanged, function(input)
		if not sliding then return end
		if input.UserInputType == moveInput or (input.UserInputType == touchInput and input == activeInput) then
			setFromInput(input)
		end
	end)

	bind(inputService.InputEnded, function(input)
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
	local MAX_ITEMS, SEARCH_MIN = 5, 7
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

	local icon, shift = rowIcon(option, main, 12, 0.5, 0)
	local caption = library:Create("TextLabel", {
		Position = UDim2.new(0, 12 + shift, 0, 8),
		Size = UDim2.new(1, -44 - shift, 0, 13),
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
		Position = UDim2.new(0, 12 + shift, 0, 23),
		Size = UDim2.new(1, -44 - shift, 0, 18),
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
		paintIcon(icon, theme.SubText:Lerp(theme.Text, c01(math.max(hoverV, openV))))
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
	local searchIcon = createIcon(searchHolder, {"lucide:search"}, 14, theme.SubText)
	local searchX = 9
	if searchIcon then
		searchIcon.holder.AnchorPoint = Vector2.new(0, 0.5)
		searchIcon.holder.Position = UDim2.new(0, 9, 0.5, 0)
		searchX = 30
	end
	local searchBox = library:Create("TextBox", {
		Position = UDim2.new(0, searchX, 0, 0),
		Size = UDim2.new(1, -(searchX + 9), 1, 0),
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
		ScrollBarThickness = TOUCH and 4 or 3,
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
		--màn hình thấp (điện thoại nằm ngang): giảm số dòng hiện cùng lúc cho popup khỏi tràn
		local cap = math.max(3, math.min(MAX_ITEMS, math.floor((screenSize().Y * 0.5) / (ITEM_H + 2))))
		local h = n == 0 and 36 or (math.min(n, cap) * (ITEM_H + 2) + 6)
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
		local w = main.AbsoluteSize.X / library.uiScale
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
			if item.check then
				paintIcon(item.check, theme.Accent)
				for _, layer in ipairs(item.check.layers) do
					tween(layer, 0.15, {ImageTransparency = selected and 0 or 1})
				end
			else
				item.dot.BackgroundColor3 = theme.Accent
				tween(item.dot, 0.15, {BackgroundTransparency = selected and 0 or 1})
			end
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

		--mục đang chọn: dấu tick (icon); không có icon thì dùng chấm tròn như cũ
		local check = createIcon(btn, {"lucide:check"}, 14, theme.Accent)
		if check then
			check.holder.AnchorPoint = Vector2.new(1, 0.5)
			check.holder.Position = UDim2.new(1, -8, 0.5, 0)
			setIconTransparency(check, 1)
		end

		local dot = library:Create("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0, 6, 0, 6),
			BackgroundColor3 = theme.Accent,
			BackgroundTransparency = 1,
			Visible = check == nil,
			Parent = btn
		})
		corner(dot, 3)

		btn.InputBegan:Connect(function(input)
			if input.UserInputType == moveInput or input.UserInputType == touchInput then
				tween(btn, 0.12, {BackgroundTransparency = 0.92})
			end
		end)
		btn.InputEnded:Connect(function(input)
			if input.UserInputType == moveInput or input.UserInputType == touchInput then
				tween(btn, 0.12, {BackgroundTransparency = 1})
			end
		end)
		btn.Activated:Connect(function()
			self:SetValue(value)
			self:Close()
		end)

		self.items[value] = {button = btn, text = text, dot = dot, check = check}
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

	local icon, shift = rowIcon(option, main, 12, 0.5, 0)
	local caption = library:Create("TextLabel", {
		Position = UDim2.new(0, 12 + shift, 0, 8),
		Size = UDim2.new(1, -24 - shift, 0, 13),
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
		Position = UDim2.new(0, 12 + shift, 0, 23),
		Size = UDim2.new(1, -24 - shift, 0, 18),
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
		paintIcon(icon, theme.SubText:Lerp(theme.Text, c01(math.max(hoverV, focusV))))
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
	local svH = 120
	local hueH = TOUCH and 20 or 14
	local hueY = 10 + svH + 8
	local previewY = hueY + hueH + 12
	local btnH = TOUCH and 32 or 28
	local row1 = previewY + 40
	local row2 = row1 + btnH + 6
	local W, H = WIDTH, row2 + btnH + 10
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
		Size = UDim2.new(0, svW, 0, svH),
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
		Size = UDim2.new(0, TOUCH and 22 or 16, 0, TOUCH and 22 or 16),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.6,
		Parent = option.satval
	})
	corner(option.satvalSlider, 11)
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
		Position = UDim2.new(0, 10, 0, hueY),
		Size = UDim2.new(0, svW, 0, hueH),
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
		Size = UDim2.new(0, 8, 0, hueH + 6),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = option.hue
	})
	corner(option.hueSlider, 4)
	stroke(option.hueSlider, Color3.new(0, 0, 0), 1, 0.5)

	--xem trước + hex
	option.visualize2 = library:Create("Frame", {
		Position = UDim2.new(0, 10, 0, previewY),
		Size = UDim2.new(0, 30, 0, 30),
		BackgroundColor3 = currentColor,
		Parent = body
	})
	corner(option.visualize2, 7)
	stroke(option.visualize2, theme.Fill, 1, 0.8)

	local hexHolder = library:Create("Frame", {
		Position = UDim2.new(0, 48, 0, previewY),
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

	bind(inputService.InputChanged, function(input)
		if not (editingHue or editingSV) then return end
		if input.UserInputType == moveInput or (input.UserInputType == touchInput and input == activeInput) then
			if editingHue then
				updateHue(input)
			else
				updateSV(input)
			end
		end
	end)

	bind(inputService.InputEnded, function(input)
		if isPress(input) then
			editingHue = false
			editingSV = false
			activeInput = nil
		end
	end)

	--nút điều khiển
	local half = (svW - 6) / 2
	local resetBtn = miniButton(body, "Reset", 10, row1, half, btnH, false)
	local undoBtn = miniButton(body, "Undo", 16 + half, row1, half, btnH, false)
	local setBtn = miniButton(body, "Set", 10, row2, half, btnH, true)
	local rainbowBtn = miniButton(body, "Rainbow", 16 + half, row2, half, btnH, false)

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
				local c = chroma()
				option:SetColor(c)
				rainbowBtn.tint = c
				rainbowBtn.label.TextColor3 = c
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

	local icon, shift = rowIcon(option, option.main, 10, 0.5, 0)
	local label = library:Create("TextLabel", {
		Position = UDim2.new(0, 10 + shift, 0, 0),
		Size = UDim2.new(1, -62 - shift, 1, 0),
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
		paintIcon(icon, theme.SubText:Lerp(theme.Text, c01(math.max(hoverV, openV))))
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
		option.icon = option.icon or option.Icon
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
		option.icon = option.icon or option.Icon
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
		option.icon = option.icon or option.Icon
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
		option.icon = option.icon or option.Icon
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

--Thông báo góc phải dưới
function library:Notify(info, duration)
	if type(info) ~= "table" then
		info = {Content = tostring(info), Duration = duration}
	end
	if not self.root then
		self.pendingNotify = self.pendingNotify or {}
		table.insert(self.pendingNotify, info)
		return
	end

	local title = info.Title or info.title
	local content = info.Content or info.Description or info.Text or info.content or ""
	local lifetime = tonumber(info.Duration or info.Time or info.duration) or 4

	--icon thông báo: info.Icon, hoặc info.Type = "success" | "error" | "warning" | "info"
	local kinds = {
		success = {{"lucide:circle-check", "lucide:check-circle"}, Color3.fromRGB(46, 204, 133)},
		error = {{"lucide:circle-x", "lucide:x-circle"}, Color3.fromRGB(255, 65, 65)},
		warning = {{"lucide:triangle-alert", "lucide:alert-triangle"}, Color3.fromRGB(255, 190, 70)},
		info = {{"lucide:info"}, theme.Text},
	}
	local preset = kinds[string.lower(tostring(info.Type or info.type or ""))]
	local iconName = resolveIcon(info.Icon or info.icon or (preset and preset[1]))
	local iconColor = info.IconColor or info.iconColor or (preset and preset[2]) or theme.Text
	local iconShift = iconName and 28 or 0

	--bề rộng thông báo co theo màn hình; cảm ứng đặt ở trên để khỏi đè lên nút nhảy / điều khiển
	local nw = math.max(180, math.min(NOTIFY_W, screenSize().X - 24))
	if not self.notifyHolder then
		local pos = tostring(self.notifyPosition or (TOUCH and "TopRight" or "BottomRight"))
		local atTop = string.find(pos, "Top") ~= nil
		self.notifyHolder = library:Create("Frame", {
			Name = "Notifications",
			AnchorPoint = Vector2.new(1, atTop and 0 or 1),
			Position = atTop and UDim2.new(1, -16, 0, 16) or UDim2.new(1, -16, 1, -16),
			Size = UDim2.new(0, nw, 1, -32),
			BackgroundTransparency = 1,
			ZIndex = POPUP_Z + 20,
			Parent = self.root
		})
		library:Create("UIListLayout", {
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = atTop and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom,
			Parent = self.notifyHolder
		})
		self.notifyCount = 0
		self.activeToasts = {}
	end
	self.notifyHolder.Size = UDim2.new(0, nw, 1, -32)
	self.notifyCount = self.notifyCount + 1

	local innerW = nw - 32 - iconShift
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
			Position = UDim2.new(0, 16 + iconShift, 0, y),
			Size = UDim2.new(1, -32 - iconShift, 0, 18),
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
			Position = UDim2.new(0, 16 + iconShift, 0, y),
			Size = UDim2.new(1, -32 - iconShift, 0, contentH),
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

	if iconName then
		local notifyIcon = createIcon(toast, iconName, title and 18 or 16, iconColor)
		if notifyIcon then
			notifyIcon.holder.AnchorPoint = Vector2.new(0, 0)
			notifyIcon.holder.Position = UDim2.new(0, 16, 0, title and 14 or 13)
		end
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
		for i, fn in ipairs(self.activeToasts or {}) do
			if fn == dismiss then
				table.remove(self.activeToasts, i)
				break
			end
		end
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

	--giới hạn số thông báo hiện cùng lúc (màn hình nhỏ thì ít hơn)
	local list = self.activeToasts
	list[#list + 1] = dismiss
	while #list > (TOUCH and 3 or 6) do
		table.remove(list, 1)()
	end

	return {Close = dismiss}
end

--Nút tròn bật / tắt UI trên điện thoại (kéo được)
local function clampMobileButton()
	local btn = library.mobileGui
	if not btn then return end
	local half = (TOUCH and 48 or 44) / 2
	local screen = screenSize()
	local p = btn.Position
	btn.Position = UDim2.new(0, math.clamp(p.X.Offset, half, math.max(half, screen.X - half)), 0, math.clamp(p.Y.Offset, half, math.max(half, screen.Y - half)))
end

local function createMobileButton()
	if library.mobileGui or not library.root then return end
	local size = TOUCH and 48 or 44
	local btn = library:Create("TextButton", {
		Name = "MobileToggle",
		ZIndex = POPUP_Z - 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, START_X + 16, 0, 90),
		Size = UDim2.new(0, size, 0, size),
		BackgroundColor3 = theme.Header,
		Parent = library.root
	})
	corner(btn, size / 2)
	stroke(btn, theme.Fill, 1, 0.8)
	local menuIcon = createIcon(btn, {"lucide:menu", "lucide:align-justify"}, 22, theme.Text)
	for i = -1, menuIcon and -2 or 1 do --có icon thì bỏ 3 thanh vẽ tay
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
	clampMobileButton()

	local startInput, startMouse, startPosV, moved
	btn.InputBegan:Connect(function(input)
		if isPress(input) then
			startInput = input
			startMouse = input.Position
			startPosV = btn.Position
			moved = false
		end
	end)
	bind(inputService.InputChanged, function(input)
		if not startInput then return end
		if input.UserInputType == moveInput or (input.UserInputType == touchInput and input == startInput) then
			local d = (input.Position - startMouse) / library.uiScale
			if d.Magnitude > (TOUCH and 10 or 6) then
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
			if window.refreshLayout then
				window.refreshLayout()
			end
			if window.moved then
				local p = window.main.Position
				window.main.Position = UDim2.new(p.X.Scale, math.clamp(p.X.Offset, 0, math.max(0, screen.X - WIDTH)), p.Y.Scale, math.clamp(p.Y.Offset, 0, math.max(0, screen.Y - HEADER_H)))
			else
				window.main.Position = UDim2.fromOffset(windowSlot(window.position or 0))
			end
		end
	end
	clampMobileButton()
	avoidKeyboard()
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
	self.mobileGui, self.notifyHolder, self.activePopup = nil, nil, nil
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
