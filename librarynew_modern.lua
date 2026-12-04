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
	Mới trong v4.2 (AddSlider & AddList viết lại) - mọi hàm dùng được cả trước lẫn sau library:Init(), callback / listener lỗi chỉ in cảnh báo:
		local sl = window:AddSlider({text = "Tốc độ", min = 0, max = 100, value = 16, step = 1, default = 16, suffix = " st", icon = "lucide:gauge", tooltip = "...",
			callback = function(value) end})
			dual = true                      -- hai núm: value = đầu dưới, value2 = đầu trên, minGap = khoảng cách tối thiểu; callback(thấp, cao); flag = {thấp, cao}
			decimals = 2, prefix = "$", suffix = "%", thousands = true, format = function(v) return v .. "x" end  (hoặc "%.1f s")
			marks = {0, 25, 50}  hoặc  {[0] = "Tắt", [100] = "Max"}  hoặc  {{value = 50, label = "Giữa"}};  snapToMarks = true;  showRange = true (nhãn min / max)
			buttons = true (nút - / +, giữ để lặp)   editable = false (khoá ô nhập)   resettable = false (ẩn nút đặt lại)   bubble = false (tắt bóng giá trị khi kéo)
			live = false (chỉ gọi callback khi thả tay)   fillFrom = 0 (thanh màu bắt đầu từ giá trị này, hợp với thang âm)   disabled / visible
			Thao tác: kéo / chạm thanh; gõ số vào ô giá trị (dual: "20-80"); giữ Shift khi kéo = chỉnh chậm 10 lần; chuột phải lên thanh hoặc bấm nút xoay = về mặc định
			sl:SetValue(v, silent)  sl:SetValue(thấp, cao, silent)  sl:GetValue()  sl:Reset(silent)  sl:SetDefault  sl:SetRange(min, max)  sl:SetMin / SetMax / SetStep
			sl:SetMarks(marks, snap)  sl:SetShowRange  sl:SetButtons  sl:SetSuffix / SetPrefix / SetDecimals / SetFormat  sl:SetEditable
			sl:SetText / GetText / SetIcon / SetTooltip / SetCallback / SetDisabled / IsDisabled / SetVisible / Destroy   sl:OnChanged(fn)  sl:OnRelease(fn) -> {Disconnect}
		local ls = window:AddList({text = "Chế độ", values = {"A", "B", {name = "C", value = 3, icon = "lucide:zap", description = "mô tả", disabled = false, color = Color3}}, value = "A",
			callback = function(value, key) end})
			multi = true                     -- chọn nhiều: value = {"A", "B"}; callback(danhSách, mụcVừaĐổi, đangChọn); flag = mảng tên mục
			search = true | false (mặc định tự hiện khi > 7 mục)   sort = true   nullable = true (bấm lại mục đang chọn để bỏ chọn)   closeOnSelect   maxVisible = 5
			placeholder, searchPlaceholder, emptyText, selectAllText, clearText   actions = false (ẩn Chọn tất cả / Bỏ chọn)   disabled / visible
			Mục dạng bảng: callback nhận field value nếu có, không thì tên mục. Tên mục là khoá (trùng tên thì thêm field key). Enter trong ô tìm kiếm = chọn mục đầu tiên khớp.
			ls:SetValue(v, silent)  ls:GetValue()  ls:GetSelected()  ls:Select / Deselect / Toggle / IsSelected  ls:SelectAll / ClearSelection
			ls:AddValue(v)  ls:AddValues(list)  ls:RemoveValue(v)  ls:SetValues(list) (= Refresh)  ls:Clear()  ls:GetItems()  ls:HasValue(v)  ls:SetItemDisabled(v, bool)
			ls:SetPlaceholder / SetSearch / SetText / SetIcon / SetTooltip / SetCallback / SetDisabled / SetVisible / Open / Close / Destroy   ls:OnChanged(fn) -> {Disconnect}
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

--[[ ============================================================================
	SLIDER & LIST v4.2  (AddSlider / AddList viết lại)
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
	local function bar(w, h, rot)
		local f = library:Create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.new(0, w, 0, h),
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
--Kéo slider dùng chung một bộ kết nối toàn cục (nhiều slider cũng chỉ tốn 2 kết nối)
local sliderDrag = {}
local function ensureSliderHooks()
	if sliderDrag.hooked then return end
	sliderDrag.hooked = true
	bind(inputService.InputChanged, function(input)
		local a = sliderDrag.active
		if not a then return end
		if input.UserInputType == moveInput or (input.UserInputType == touchInput and input == a.input) then
			a.move(input)
		end
	end)
	bind(inputService.InputEnded, function(input)
		if not isPress(input) then return end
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

--Bóng hiện giá trị nổi phía trên núm khi đang kéo (dùng chung, nằm trên cùng nên không bị cắt)
local bubble = {}
local function ensureBubble()
	if bubble.frame or not library.root then return end
	local frame = library:Create("Frame", {
		Name = "SliderBubble",
		ZIndex = POPUP_Z + 6,
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.new(0, 44, 0, 24),
		BackgroundColor3 = theme.Accent,
		BackgroundTransparency = 1,
		Visible = false,
		Parent = library.root
	})
	corner(frame, 7)
	local scale = library:Create("UIScale", {Scale = 0.82, Parent = frame})
	local arrow = library:Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, -1),
		Size = UDim2.new(0, 9, 0, 9),
		Rotation = 45,
		BackgroundColor3 = theme.Accent,
		BackgroundTransparency = 1,
		Parent = frame
	})
	local label = library:Create("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		TextColor3 = theme.OnAccent,
		TextTransparency = 1,
		Parent = frame
	})
	bubble.frame, bubble.label = frame, label
	bubble.motor = motor(0, function(v)
		frame.Visible = v > 0.02
		local t = c01(1 - v)
		frame.BackgroundTransparency = t
		arrow.BackgroundTransparency = t
		label.TextTransparency = t
		scale.Scale = 0.82 + 0.18 * c01(v)
		frame.BackgroundColor3 = theme.Accent
		arrow.BackgroundColor3 = theme.Accent
		label.TextColor3 = theme.OnAccent
	end, 26, 1)
end

--px, py: toạ độ pixel thật (màn hình) của điểm mà bóng chỉ vào
local function placeBubble(text, px, py)
	ensureBubble()
	if not bubble.frame then return end
	local w = math.max(34, textService:GetTextSize(text, 12, Enum.Font.GothamBold, Vector2.new(9e9, 9e9)).X + 20)
	local origin = library.origin and library.origin.AbsolutePosition or Vector2.new(0, 0)
	local scale = library.uiScale
	local rx, ry = (px - origin.X) / scale, (py - origin.Y) / scale
	local screen = screenSize()
	rx = math.clamp(rx, w / 2 + 4, math.max(w / 2 + 4, screen.X - w / 2 - 4))
	bubble.label.Text = text
	bubble.frame.Size = UDim2.new(0, w, 0, 24)
	bubble.frame.Position = UDim2.fromOffset(rx, ry)
	bubble.motor:Goal(1)
end

local function hideBubble()
	if bubble.motor then bubble.motor:Goal(0) end
end

local function createSlider(option, parent)
	local TRACK_H = TOUCH and 8 or 6
	local KNOB, KNOB_BIG = TOUCH and 16 or 13, TOUCH and 24 or 19
	local LABEL_H = 14
	local BTN = TOUCH and 26 or 22
	local RESET = TOUCH and 24 or 20
	local dual = option.dual == true
	local disabled = option.disabled == true or option.Disabled == true
	option.disabled = disabled
	option.visible = option.visible ~= false and option.Visible ~= false

	local fracA, fracB = 0, 1
	local hoverV, slideV, disV, resetV, focusV = 0, 0, 0, 0, 0
	local sliding, activeThumb = false, 1
	local precise, anchorX, anchorF = false, 0, 0
	local focused, resetShown, buttonsOn = false, false, false
	local holdToken = 0
	local rowH, insetL, insetR = SLIDER_H, 12, 12
	local pillW = dual and 80 or 52
	local tickNodes, labelNodes = {}, {}
	local stepL, stepR
	local paint, endSlide, updateBubble, layoutAll, holdStep, resetM

	local function getRange()
		local r = option.max - option.min
		return r == 0 and 1 or r
	end
	local function frac(v)
		return (v - option.min) / getRange()
	end

	local main = library:Create("Frame", {
		Name = "Slider",
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, SLIDER_H),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 1,
		Visible = option.visible,
		Parent = parent.content
	})
	corner(main, 8)
	option.Instance = main

	local icon, shift = rowIcon(option, main, 10, 0, 5 + VALUE_H / 2)
	local title = library:Create("TextLabel", {
		Position = UDim2.new(0, 10 + shift, 0, 5),
		Size = UDim2.new(1, -90, 0, VALUE_H),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = main
	})

	--nút đặt lại (chỉ hiện khi giá trị khác mặc định)
	local resetBtn = library:Create("TextButton", {
		Name = "Reset",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -(8 + pillW + 6), 0, 5 + (VALUE_H - RESET) / 2),
		Size = UDim2.new(0, RESET, 0, RESET),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 1,
		Visible = false,
		Parent = main
	})
	corner(resetBtn, RESET / 2)
	local resetGlyph = glyph(resetBtn, {"lucide:rotate-ccw", "lucide:undo-2", "lucide:refresh-ccw"}, "x", RESET - 8, theme.SubText)

	--ô giá trị (gõ số trực tiếp)
	local pill = library:Create("Frame", {
		Name = "Value",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 5),
		Size = UDim2.new(0, pillW, 0, VALUE_H),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = theme.FillAlpha,
		Parent = main
	})
	corner(pill, 6)
	local pillStroke = stroke(pill, theme.Fill, 1, theme.LineAlpha)
	local inputvalue = library:Create("TextBox", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		ClearTextOnFocus = false,
		Parent = pill
	})

	local trackY = SLIDER_H - 14
	local track = library:Create("Frame", {
		Name = "Track",
		Position = UDim2.new(0, insetL, 0, trackY),
		Size = UDim2.new(1, -(insetL + insetR), 0, TRACK_H),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 0.88,
		Parent = main
	})
	corner(track, TRACK_H / 2)
	local fill = library:Create("Frame", {
		Name = "Fill",
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = track
	})
	corner(fill, TRACK_H / 2)
	accentGradient(fill, 0)
	local ticks = library:Create("Frame", {
		Name = "Ticks",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Parent = track
	})
	local labels = library:Create("Frame", {
		Name = "Labels",
		Position = UDim2.new(0, insetL, 0, trackY + TRACK_H + 5),
		Size = UDim2.new(1, -(insetL + insetR), 0, 12),
		BackgroundTransparency = 1,
		Parent = main
	})

	local function makeKnob()
		local halo = library:Create("Frame", {
			Name = "Halo",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.new(0, KNOB_BIG + 12, 0, KNOB_BIG + 12),
			BackgroundColor3 = theme.Accent,
			BackgroundTransparency = 1,
			Visible = not library.lite,
			Parent = track
		})
		library:Create("UICorner", {CornerRadius = UDim.new(0.5, 0), Parent = halo})
		local knob = library:Create("Frame", {
			Name = "Knob",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.new(0, KNOB, 0, KNOB),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Parent = track
		})
		library:Create("UICorner", {CornerRadius = UDim.new(0.5, 0), Parent = knob})
		local ring = stroke(knob, theme.Background, 2, 0)
		return {halo = halo, knob = knob, ring = ring}
	end
	local thumbA = makeKnob()
	local thumbB = dual and makeKnob() or nil

	local hit = library:Create("Frame", {
		Name = "Hit",
		BackgroundTransparency = 1,
		Parent = main
	})

	--nút - / + (chỉ khi buttons = true, một núm)
	local function makeStep(kind)
		local b = library:Create("TextButton", {
			Name = kind,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.new(0, BTN, 0, BTN),
			BackgroundColor3 = theme.Fill,
			BackgroundTransparency = theme.FillAlpha,
			Parent = main
		})
		corner(b, BTN / 2)
		local s = stroke(b, theme.Fill, 1, theme.LineAlpha)
		local g = glyph(b, {kind == "minus" and "lucide:minus" or "lucide:plus"}, kind, 12, theme.Dim)
		return {button = b, stroke = s, glyph = g, hover = 0, dir = kind == "minus" and -1 or 1}
	end

	--giá trị hiển thị
	local function editText()
		if dual then return tostring(option.value) .. " - " .. tostring(option.value2) end
		return tostring(option.value)
	end
	local function shownText()
		if dual then return sliderText(option, option.value) .. " – " .. sliderText(option, option.value2) end
		return sliderText(option, option.value)
	end
	local function layoutTitle()
		local right = 8 + pillW + 8 + (resetShown and (RESET + 4) or 0)
		title.Position = UDim2.new(0, 10 + shift, 0, 5)
		title.Size = UDim2.new(1, -(right + 10 + shift), 0, VALUE_H)
		resetBtn.Position = UDim2.new(1, -(8 + pillW + 6), 0, 5 + (VALUE_H - RESET) / 2)
	end
	local function refreshText()
		if focused then return end
		local text = shownText()
		inputvalue.Text = text
		local w = textService:GetTextSize(text, 12, Enum.Font.GothamBold, Vector2.new(9e9, 9e9)).X + 20
		pillW = math.clamp(math.floor(w + 0.5), dual and 80 or 52, math.floor((WIDTH - 16) * 0.6))
		pill.Size = UDim2.new(0, pillW, 0, VALUE_H)
		layoutTitle()
	end
	local function refreshReset()
		local show = option.resettable ~= false and (option.value ~= option.default or (dual and option.value2 ~= option.default2))
		show = show and true or false
		if show ~= resetShown then
			resetShown = show
			resetM:Goal(show and 1 or 0)
			layoutTitle()
		end
	end

	--vạch chia + nhãn dưới thanh
	local function buildMarks()
		for _, n in ipairs(tickNodes) do n.node:Destroy() end
		for _, n in ipairs(labelNodes) do n.node:Destroy() end
		tickNodes, labelNodes = {}, {}
		local anyLabel = false
		for _, m in ipairs(option._marks or {}) do
			local f = frac(m.value)
			if not m.hidden then
				local tickFrame = library:Create("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(f, 0, 0.5, 0),
					Size = UDim2.new(0, 2, 0, TRACK_H + 4),
					BackgroundColor3 = theme.SubText,
					BackgroundTransparency = 0.55,
					Parent = ticks
				})
				corner(tickFrame, 1)
				tickNodes[#tickNodes + 1] = {node = tickFrame, value = m.value, f = f}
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
				labelNodes[#labelNodes + 1] = {node = lab}
			end
		end
		return anyLabel
	end

	local hitH = TOUCH and 34 or 26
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
		if stepL then
			stepL.button.Visible, stepR.button.Visible = buttonsOn, buttonsOn
			local cy = trackY + TRACK_H / 2
			stepL.button.Position = UDim2.new(0, 8 + BTN / 2, 0, cy)
			stepR.button.Position = UDim2.new(1, -(8 + BTN / 2), 0, cy)
		end
		insetL = buttonsOn and (BTN + 18) or (math.ceil(KNOB_BIG / 2) + 4)
		insetR = insetL
		local hasLabels = buildMarks()
		rowH = SLIDER_H + (hasLabels and LABEL_H or 0)
		main.Size = UDim2.new(1, 0, 0, rowH)
		track.Position = UDim2.new(0, insetL, 0, trackY)
		track.Size = UDim2.new(1, -(insetL + insetR), 0, TRACK_H)
		labels.Position = UDim2.new(0, insetL, 0, trackY + TRACK_H + 5)
		labels.Size = UDim2.new(1, -(insetL + insetR), 0, 12)
		hit.Position = UDim2.new(0, insetL - 8, 0, trackY + TRACK_H / 2 - hitH / 2)
		hit.Size = UDim2.new(1, -(insetL + insetR) + 16, 0, hitH)
	end

	paint = function()
		local dis = disV
		local a, b
		if dual then
			a, b = fracA, fracB
		else
			local z = (math.clamp(tonumber(option.fillFrom) or 0, option.min, option.max) - option.min) / getRange()
			a, b = math.min(z, fracA), math.max(z, fracA)
		end
		fill.Position = UDim2.new(a, 0, 0, 0)
		fill.Size = UDim2.new(math.max(0, b - a), 0, 1, 0)
		fill.BackgroundTransparency = fade(0, dis)
		track.BackgroundTransparency = fade(c01(0.88 - 0.05 * hoverV), dis)

		local function place(t, f, active)
			local on = active and slideV or 0
			local sz = mix(KNOB, KNOB_BIG, c01(on + hoverV * 0.5))
			t.knob.Size = UDim2.new(0, sz, 0, sz)
			t.knob.Position = UDim2.new(f, 0, 0.5, 0)
			t.knob.BackgroundTransparency = fade(0, dis)
			t.ring.Color = theme.Background
			t.ring.Transparency = fade(0, dis)
			t.halo.Position = UDim2.new(f, 0, 0.5, 0)
			t.halo.BackgroundColor3 = theme.Accent
			t.halo.BackgroundTransparency = fade(c01(1 - on * 0.22 - hoverV * 0.06), dis)
		end
		place(thumbA, fracA, activeThumb == 1)
		if thumbB then place(thumbB, fracB, activeThumb == 2) end

		for _, t in ipairs(tickNodes) do
			local lit = t.f >= a - 1e-6 and t.f <= b + 1e-6
			t.node.BackgroundColor3 = lit and theme.OnAccent or theme.SubText
			t.node.BackgroundTransparency = fade(lit and 0.35 or 0.55, dis)
		end

		local focusAmt = c01(math.max(slideV, focusV))
		pill.BackgroundTransparency = fade(c01(mix(theme.FillAlpha, theme.FillHover, hoverV)), dis)
		pillStroke.Color = theme.Fill:Lerp(theme.Accent, focusAmt)
		pillStroke.Transparency = fade(c01(mix(mix(theme.LineAlpha, theme.LineHover, hoverV), 0, focusAmt)), dis)
		inputvalue.TextColor3 = theme.Text
		inputvalue.TextTransparency = 0.55 * dis

		local active = c01(math.max(hoverV, slideV))
		title.TextColor3 = theme.Dim:Lerp(theme.Text, active)
		title.TextTransparency = 0.55 * dis
		paintIcon(icon, theme.SubText:Lerp(theme.Text, active))
		setIconTransparency(icon, 0.55 * dis)
		main.BackgroundTransparency = c01(mix(1, 0.965, hoverV * (1 - dis)))

		resetBtn.Visible = resetV > 0.02
		resetGlyph.paint(theme.SubText:Lerp(theme.Text, active))
		resetGlyph.fade(c01(1 - resetV + 0.55 * dis))

		if stepL then
			for _, st in ipairs({stepL, stepR}) do
				local limit = (st.dir < 0 and option.value <= option.min) or (st.dir > 0 and option.value >= option.max)
				st.button.BackgroundTransparency = fade(c01(mix(theme.FillAlpha, theme.FillHover, st.hover)), dis)
				st.stroke.Color = theme.Fill
				st.stroke.Transparency = fade(c01(mix(theme.LineAlpha, theme.LineHover, st.hover)), dis)
				st.glyph.paint(theme.Dim:Lerp(theme.Text, st.hover))
				st.glyph.fade(limit and 0.65 or 0.55 * dis)
			end
		end

		if sliding then updateBubble() end
	end

	local valueA = motor(frac(option.value), function(v) fracA = v; paint() end, 32, 1)
	local valueB = dual and motor(frac(option.value2), function(v) fracB = v; paint() end, 32, 1) or nil
	local hoverM = motor(0, function(v) hoverV = v; paint() end, 22, 1)
	local slideM = motor(0, function(v) slideV = v; paint() end, 26, 0.85)
	local disM = motor(disabled and 1 or 0, function(v) disV = v; paint() end, 20, 1)
	local focusM = motor(0, function(v) focusV = v; paint() end, 22, 1)
	resetM = motor(0, function(v) resetV = v; paint() end, 22, 1)

	updateBubble = function()
		if option.bubble == false then return end
		local useB = dual and activeThumb == 2
		local f = useB and fracB or fracA
		local text = sliderText(option, useB and option.value2 or option.value)
		local lift = (KNOB_BIG / 2 + (TOUCH and 22 or 8)) * library.uiScale
		placeBubble(text, track.AbsolutePosition.X + track.AbsoluteSize.X * f, track.AbsolutePosition.Y - lift)
	end

	--kéo
	local function pointerFrac(input)
		return (input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1)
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
		local w = math.max(track.AbsoluteSize.X, 1)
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
			dragTo((px - track.AbsolutePosition.X) / w)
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

	local function beginSlide(input)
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

	hit.InputBegan:Connect(function(input)
		if disabled then return end
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			if option.resettable ~= false then option:Reset() end
		elseif isPress(input) then
			beginSlide(input)
		end
	end)

	interact(main, function(h)
		if disabled then h = false end
		hoverM:Goal(h and 1 or 0)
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
	resetBtn.Activated:Connect(function()
		if not disabled then option:Reset() end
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
		text = function() title.Text = option.text end,
		icon = function()
			if icon then icon.holder:Destroy() end
			icon, shift = rowIcon(option, main, 10, 0, 5 + VALUE_H / 2)
			layoutTitle()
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
			hideTip()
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
local function createList(option, parent, holder)
	local MAX_ITEMS, SEARCH_MIN = math.max(3, tonumber(option.maxVisible) or 5), 7
	local multi = option.multi == true
	local disabled = option.disabled == true or option.Disabled == true
	option.disabled = disabled
	option.visible = option.visible ~= false and option.Visible ~= false
	local hoverV, openV, disV = 0, 0, 0
	local built, hasValue = false, false
	local clearShown, badgeShown, badgeW = false, false, 18
	local paint, resizePopup, ensureBuilt

	local main = library:Create("TextButton", {
		Name = "List",
		LayoutOrder = option.position,
		Size = UDim2.new(1, 0, 0, FIELD_H),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = theme.FillAlpha,
		Visible = option.visible,
		Parent = parent.content
	})
	corner(main, 8)
	option.Instance = main
	local line = stroke(main, theme.Fill, 1, theme.LineAlpha)

	local icon, shift = rowIcon(option, main, 12, 0.5, 0)
	local caption = library:Create("TextLabel", {
		Position = UDim2.new(0, 12 + shift, 0, 8),
		Size = UDim2.new(1, -(46 + shift), 0, 13),
		BackgroundTransparency = 1,
		Text = option.text,
		TextSize = 11,
		TextColor3 = theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = main
	})
	local listvalue = library:Create("TextLabel", {
		Position = UDim2.new(0, 12 + shift, 0, 23),
		Size = UDim2.new(1, -(46 + shift), 0, 18),
		BackgroundTransparency = 1,
		Text = "",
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

	--nút xoá lựa chọn (chọn nhiều, hoặc nullable)
	local clearBtn = library:Create("TextButton", {
		Name = "Clear",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -34, 0.5, 0),
		Size = UDim2.new(0, 18, 0, 18),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 1,
		Visible = false,
		Parent = main
	})
	corner(clearBtn, 9)
	local clearGlyph = glyph(clearBtn, {"lucide:x"}, "x", 10, theme.SubText)
	local clearHover = false

	--huy hiệu số mục đã chọn (chọn nhiều)
	local badge = library:Create("Frame", {
		Name = "Badge",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -34, 0.5, 0),
		Size = UDim2.new(0, 18, 0, 16),
		BackgroundColor3 = theme.Accent,
		Visible = false,
		Parent = main
	})
	corner(badge, 8)
	local badgeText = library:Create("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		TextSize = 11,
		Font = Enum.Font.GothamBold,
		TextColor3 = theme.OnAccent,
		Parent = badge
	})

	local function selectedNames()
		local names = {}
		for _, e in ipairs(option.entries) do
			if option.selected[e.key] then names[#names + 1] = e.name end
		end
		return names
	end

	local function layoutRight()
		local right = 34
		if clearShown then
			clearBtn.Position = UDim2.new(1, -right, 0.5, 0)
			right = right + 22
		end
		if badgeShown then
			badge.Position = UDim2.new(1, -right, 0.5, 0)
			badge.Size = UDim2.new(0, badgeW, 0, 16)
			right = right + badgeW + 6
		end
		listvalue.Size = UDim2.new(1, -(12 + shift + right), 0, 18)
	end

	local function refreshField()
		local names = selectedNames()
		local count = #names
		local text
		if count == 0 then
			text = nil
		elseif multi then
			text = count <= 2 and table.concat(names, ", ") or (names[1] .. ", " .. names[2] .. ", …")
		else
			text = names[1]
		end
		hasValue = text ~= nil
		listvalue.Text = text or tostring(option.placeholder or "Chọn...")
		clearShown = (multi or option.nullable == true) and count > 0 and not disabled
		badgeShown = multi and count > 0
		clearBtn.Visible = clearShown
		badge.Visible = badgeShown
		if badgeShown then
			badgeText.Text = tostring(count)
			badgeW = math.max(18, textService:GetTextSize(tostring(count), 11, Enum.Font.GothamBold, Vector2.new(9e9, 9e9)).X + 10)
		end
		layoutRight()
		paint()
	end

	paint = function()
		local dis = disV
		main.BackgroundTransparency = fade(c01(mix(theme.FillAlpha, theme.FillHover, hoverV)), dis)
		line.Color = theme.Fill:Lerp(theme.Accent, c01(openV))
		line.Transparency = fade(c01(mix(mix(theme.LineAlpha, theme.LineHover, hoverV), 0, c01(openV))), dis)
		chevron.holder.Rotation = 180 * openV
		paintChevron(chevron, theme.SubText:Lerp(theme.Text, c01(openV)))
		paintIcon(icon, theme.SubText:Lerp(theme.Text, c01(math.max(hoverV, openV))))
		setIconTransparency(icon, 0.55 * dis)
		caption.TextColor3 = theme.SubText
		caption.TextTransparency = 0.55 * dis
		listvalue.TextColor3 = hasValue and theme.Text or theme.Muted
		listvalue.TextTransparency = 0.55 * dis
		badge.BackgroundColor3 = theme.Accent
		badge.BackgroundTransparency = 0.55 * dis
		badgeText.TextColor3 = theme.OnAccent
		clearBtn.BackgroundTransparency = clearHover and 0.88 or 1
		clearGlyph.paint(clearHover and theme.Text or theme.SubText)
	end
	local hoverM = motor(0, function(v) hoverV = v; paint() end, 22, 1)
	local openM = motor(0, function(v) openV = v; paint() end, 20, 0.9)
	local disM = motor(disabled and 1 or 0, function(v) disV = v; paint() end, 20, 1)

	--popup
	local wrapper, body, scale = createPopup(WIDTH - 16, 100)

	--ô tìm kiếm
	local searchHolder = library:Create("Frame", {
		Position = UDim2.new(0, 6, 0, 6),
		Size = UDim2.new(1, -12, 0, 26),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = theme.FillAlpha,
		Visible = false,
		Parent = body
	})
	corner(searchHolder, 6)
	local searchStroke = stroke(searchHolder, theme.Fill, 1, theme.LineAlpha)
	local searchIcon = createIcon(searchHolder, {"lucide:search"}, 14, theme.SubText)
	local searchX = 9
	if searchIcon then
		searchIcon.holder.AnchorPoint = Vector2.new(0, 0.5)
		searchIcon.holder.Position = UDim2.new(0, 9, 0.5, 0)
		searchX = 30
	end
	local searchBox = library:Create("TextBox", {
		Position = UDim2.new(0, searchX, 0, 0),
		Size = UDim2.new(1, -(searchX + 28), 1, 0),
		BackgroundTransparency = 1,
		PlaceholderText = tostring(option.searchPlaceholder or "Tìm kiếm..."),
		PlaceholderColor3 = theme.Muted,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		Parent = searchHolder
	})
	local searchClear = library:Create("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -5, 0.5, 0),
		Size = UDim2.new(0, 18, 0, 18),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = searchHolder
	})
	local searchClearGlyph = glyph(searchClear, {"lucide:x"}, "x", 10, theme.SubText)
	searchClear.Activated:Connect(function()
		searchBox.Text = ""
	end)
	onTheme(function() searchClearGlyph.paint(theme.SubText) end)
	searchBox.Focused:Connect(function()
		tween(searchStroke, 0.15, {Color = theme.Accent, Transparency = 0})
	end)
	searchBox.FocusLost:Connect(function()
		tween(searchStroke, 0.15, {Color = theme.Fill, Transparency = theme.LineAlpha})
	end)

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

	local emptyLabel = library:Create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 44),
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

	--chân popup: Chọn tất cả / Bỏ chọn (chọn nhiều)
	local footer = library:Create("Frame", {
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = body
	})
	library:Create("Frame", {
		Position = UDim2.new(0, 8, 0, 0),
		Size = UDim2.new(1, -16, 0, 1),
		BackgroundColor3 = theme.Fill,
		BackgroundTransparency = 0.92,
		Parent = footer
	})
	local function footerButton(text, position, onClick)
		local b = library:Create("TextButton", {
			Position = position,
			Size = UDim2.new(0.5, -9, 1, -12),
			BackgroundColor3 = theme.Fill,
			BackgroundTransparency = theme.FillAlpha,
			Text = text,
			TextSize = 11,
			Font = Enum.Font.GothamSemibold,
			TextColor3 = theme.Dim,
			Parent = footer
		})
		corner(b, 6)
		b.InputBegan:Connect(function(input)
			if input.UserInputType == moveInput then
				tween(b, 0.12, {BackgroundTransparency = theme.FillHover, TextColor3 = theme.Text})
			end
		end)
		b.InputEnded:Connect(function(input)
			if input.UserInputType == moveInput then
				tween(b, 0.12, {BackgroundTransparency = theme.FillAlpha, TextColor3 = theme.Dim})
			end
		end)
		b.Activated:Connect(onClick)
		return b
	end
	footerButton(tostring(option.selectAllText or "Chọn tất cả"), UDim2.new(0, 6, 0, 7), function()
		if not disabled then option:SelectAll() end
	end)
	footerButton(tostring(option.clearText or "Bỏ chọn"), UDim2.new(0.5, 3, 0, 7), function()
		if not disabled then option:ClearSelection() end
	end)

	--kích thước popup
	local function searchVisible()
		if option.search == true then return true end
		if option.search == false then return false end
		return #option.entries > SEARCH_MIN
	end

	local function visibleItems()
		local out = {}
		for _, e in ipairs(option.entries) do
			local item = option.items[e.key]
			if item and item.button.Visible then out[#out + 1] = item end
		end
		return out
	end

	resizePopup = function()
		local sh = searchVisible() and 38 or 0
		local fh = (multi and option.actions ~= false and #option.entries > 1) and 36 or 0
		local cap = math.max(3, math.min(MAX_ITEMS, math.floor((screenSize().Y * 0.5) / (ITEM_H + 2))))
		local px = cap * (ITEM_H + 2)
		local total, n = 0, 0
		for _, item in next, option.items do
			if item.button.Visible then
				n = n + 1
				total = total + item.h + 2
			end
		end
		local lh = n == 0 and 44 or (math.min(total, px) + 6)
		searchHolder.Visible = sh > 0
		footer.Visible = fh > 0
		content.Visible = n > 0
		content.Position = UDim2.new(0, 0, 0, sh)
		content.Size = UDim2.new(1, 0, 0, lh)
		emptyLabel.Visible = n == 0
		emptyLabel.Text = tostring(#option.entries == 0 and (option.emptyListText or "Danh sách trống") or (option.emptyText or "Không có kết quả"))
		emptyLabel.Position = UDim2.new(0, 0, 0, sh)
		footer.Position = UDim2.new(0, 0, 0, sh + lh)
		wrapper.Size = UDim2.new(0, wrapper.Size.X.Offset, 0, sh + lh + fh)
		content.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 8)
		if option.open then
			local x, y = popupPosition(main, wrapper.Size.X.Offset, sh + lh + fh, 0)
			wrapper.Position = UDim2.fromOffset(x, y)
		end
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		if built then resizePopup() end
	end)

	--các dòng
	local function paintItem(item, instant)
		local e = item.entry
		local selected = option.selected[e.key] == true
		local dim = e.disabled and 0.55 or 0
		local function set(obj, props)
			if instant then
				for k, v in pairs(props) do obj[k] = v end
			else
				tween(obj, 0.14, props)
			end
		end
		set(item.button, {BackgroundTransparency = item.hover and not e.disabled and 0.9 or (selected and 0.945 or 1)})
		set(item.text, {TextColor3 = selected and theme.Text or theme.Dim, TextTransparency = dim})
		if item.desc then set(item.desc, {TextTransparency = dim}) end
		item.bar.BackgroundColor3 = theme.Accent
		set(item.bar, {BackgroundTransparency = selected and 0.1 or 1, Size = UDim2.new(0, 3, 0, selected and math.floor(item.h * 0.5) or 0)})
		if item.lead then
			paintIcon(item.lead, selected and theme.Text or theme.SubText)
			for _, layer in ipairs(item.lead.layers) do set(layer, {ImageTransparency = dim}) end
		end
		if multi then
			item.boxStroke.Color = selected and theme.Accent or theme.Fill
			set(item.boxStroke, {Transparency = selected and 0 or 0.7})
			set(item.box, {BackgroundTransparency = selected and 0 or 1})
			item.box.BackgroundColor3 = theme.Accent
			if item.tick then
				item.tick.paint(theme.OnAccent)
				item.tick.fade(selected and 0 or 1)
			end
		elseif item.check then
			paintIcon(item.check, theme.Accent)
			for _, layer in ipairs(item.check.layers) do
				set(layer, {ImageTransparency = selected and 0 or 1})
			end
		elseif item.dot then
			item.dot.BackgroundColor3 = theme.Accent
			set(item.dot, {BackgroundTransparency = selected and 0 or 1})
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

	local function buildRow(e)
		if option.items[e.key] then return end
		local hasDesc = e.desc ~= nil
		local h = ITEM_H + (hasDesc and 14 or 0)
		local btn = library:Create("TextButton", {
			Name = "Item",
			LayoutOrder = e.order or 0,
			Size = UDim2.new(1, 0, 0, h),
			BackgroundColor3 = theme.Fill,
			BackgroundTransparency = 1,
			Parent = content
		})
		corner(btn, 6)
		local item = {entry = e, button = btn, h = h, hover = false}

		item.bar = library:Create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 2, 0.5, 0),
			Size = UDim2.new(0, 3, 0, 0),
			BackgroundColor3 = theme.Accent,
			BackgroundTransparency = 1,
			Parent = btn
		})
		corner(item.bar, 2)

		local x = 12
		if e.color then
			local dot = library:Create("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, x, 0.5, 0),
				Size = UDim2.new(0, 10, 0, 10),
				BackgroundColor3 = e.color,
				Parent = btn
			})
			corner(dot, 5)
			stroke(dot, theme.Fill, 1, 0.7)
			x = x + 18
		elseif e.icon then
			item.lead = createIcon(btn, e.icon, 16, theme.SubText)
			if item.lead then
				item.lead.holder.AnchorPoint = Vector2.new(0, 0.5)
				item.lead.holder.Position = UDim2.new(0, x, 0.5, 0)
				x = x + 24
			end
		end
		local trail = multi and 34 or 30
		item.text = library:Create("TextLabel", {
			Position = UDim2.new(0, x, 0, hasDesc and 4 or 0),
			Size = UDim2.new(1, -(x + trail), 0, hasDesc and 18 or h),
			BackgroundTransparency = 1,
			Text = e.name,
			TextSize = 13,
			TextColor3 = theme.Dim,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = btn
		})
		if hasDesc then
			item.desc = library:Create("TextLabel", {
				Position = UDim2.new(0, x, 0, 22),
				Size = UDim2.new(1, -(x + trail), 0, 14),
				BackgroundTransparency = 1,
				Text = e.desc,
				TextSize = 11,
				TextColor3 = theme.SubText,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Parent = btn
			})
		end

		if multi then
			item.box = library:Create("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.new(0, 16, 0, 16),
				BackgroundColor3 = theme.Accent,
				BackgroundTransparency = 1,
				Parent = btn
			})
			corner(item.box, 5)
			item.boxStroke = stroke(item.box, theme.Fill, 1, 0.7)
			item.tick = glyph(item.box, {"lucide:check"}, "plus", 12, theme.OnAccent)
			item.tick.fade(1)
		else
			item.check = createIcon(btn, {"lucide:check"}, 14, theme.Accent)
			if item.check then
				item.check.holder.AnchorPoint = Vector2.new(1, 0.5)
				item.check.holder.Position = UDim2.new(1, -8, 0.5, 0)
				setIconTransparency(item.check, 1)
			else
				item.dot = library:Create("Frame", {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -10, 0.5, 0),
					Size = UDim2.new(0, 6, 0, 6),
					BackgroundColor3 = theme.Accent,
					BackgroundTransparency = 1,
					Parent = btn
				})
				corner(item.dot, 3)
			end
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

	ensureBuilt = function()
		if built then return end
		built = true
		for _, e in ipairs(option.entries) do buildRow(e) end
		applyOrder()
	end

	local function clearRows()
		for _, item in next, option.items do
			item.button:Destroy()
		end
		option.items = {}
	end

	local function applyFilter()
		local q = string.lower(searchBox.Text)
		searchClear.Visible = q ~= ""
		for _, item in next, option.items do
			local e = item.entry
			local show = q == ""
				or string.find(string.lower(e.name), q, 1, true) ~= nil
				or (e.desc ~= nil and string.find(string.lower(e.desc), q, 1, true) ~= nil)
			item.button.Visible = show
		end
		resizePopup()
	end
	searchBox:GetPropertyChangedSignal("Text"):Connect(applyFilter)
	searchBox.FocusLost:Connect(function(enter)
		if not enter or disabled or searchBox.Text == "" then return end
		local list = visibleItems()
		table.sort(list, function(a, b) return (a.entry.order or 0) < (b.entry.order or 0) end)
		for _, item in ipairs(list) do
			if not item.entry.disabled then
				onPick(item.entry)
				break
			end
		end
	end)

	setupPopup(option, main, wrapper, scale, function()
		ensureBuilt()
		if searchBox.Text ~= "" then searchBox.Text = "" end
		for _, item in next, option.items do item.button.Visible = true end
		searchClear.Visible = false
		resizePopup()
		local w = main.AbsoluteSize.X / library.uiScale
		wrapper.Size = UDim2.new(0, w, 0, wrapper.Size.Y.Offset)
		--cuộn tới mục đang chọn
		local y, target = 0, nil
		for _, e in ipairs(option.entries) do
			local item = option.items[e.key]
			if item then
				if option.selected[e.key] and not target then target = y end
				y = y + item.h + 2
			end
		end
		content.CanvasPosition = Vector2.new(0, target and math.max(0, target - (ITEM_H + 2)) or 0)
		return w, wrapper.Size.Y.Offset, 0
	end, function(open)
		openM:Goal(open and 1 or 0)
		if open then
			if searchVisible() and not TOUCH then
				task.defer(function()
					if option.open and searchBox.Parent then searchBox:CaptureFocus() end
				end)
			end
		elseif searchBox:IsFocused() then
			searchBox:ReleaseFocus()
		end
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
			if built then
				for _, e in ipairs(option.entries) do buildRow(e) end
				applyOrder()
				resizePopup()
			end
			refreshField()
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
		text = function() caption.Text = option.text end,
		icon = function()
			if icon then icon.holder:Destroy() end
			icon, shift = rowIcon(option, main, 12, 0.5, 0)
			caption.Position = UDim2.new(0, 12 + shift, 0, 8)
			listvalue.Position = UDim2.new(0, 12 + shift, 0, 23)
			caption.Size = UDim2.new(1, -(46 + shift), 0, 13)
			layoutRight()
			paint()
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
