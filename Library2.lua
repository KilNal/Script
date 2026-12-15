--[[
    AURORA UI LIBRARY  v1.0.0
    Biblioteca de UI para Roblox (Luau). Codigo original; a API segue o estilo
    Obsidian/Linoria (Window > Tab > Groupbox > Elementos) para facilitar a migracao.

    Uso rapido:
        local Library = loadstring(game:HttpGet("URL_RAW_DO_Aurora.lua"))()
        local Window  = Library:CreateWindow({ Title = "Meu Hub", Footer = "v1.0" })
        local Tab     = Window:AddTab("Principal")
        local Box     = Tab:AddLeftGroupbox("Exemplo")
        Box:AddToggle("MeuToggle", { Text = "Ativar", Default = false, Callback = function(v) end })

    NAO IMPLEMENTADO (comparado com a Obsidian): Dialog, Loading window, AddViewport/Image/Video,
    UIPassthrough, modificadores (Ctrl/Shift) no KeyPicker, alpha no ColorPicker, cursor customizado.
]]

local cloneref = cloneref or clonereference or function(Object)
    return Object
end
local function GetService(Name)
    return cloneref(game:GetService(Name))
end

local CoreGui = GetService("CoreGui")
local Players = GetService("Players")
local TweenService = GetService("TweenService")
local UserInputService = GetService("UserInputService")
local HttpService = GetService("HttpService")
local Workspace = GetService("Workspace")

local Env = (getgenv and getgenv()) or shared
if typeof(Env.AuroraUI) == "table" and typeof(Env.AuroraUI.Unload) == "function" then
    pcall(function()
        Env.AuroraUI:Unload()
    end)
end

--// Temas \\--
local Themes = {
    Aurora = {
        BackgroundColor = Color3.fromRGB(13, 13, 18),
        MainColor = Color3.fromRGB(20, 20, 27),
        FieldColor = Color3.fromRGB(29, 29, 39),
        OutlineColor = Color3.fromRGB(44, 44, 58),
        AccentColor = Color3.fromRGB(139, 92, 246),
        AccentAltColor = Color3.fromRGB(59, 130, 246),
        FontColor = Color3.fromRGB(236, 236, 245),
        MutedColor = Color3.fromRGB(140, 140, 160),
    },
    Ocean = {
        BackgroundColor = Color3.fromRGB(10, 14, 20),
        MainColor = Color3.fromRGB(16, 22, 31),
        FieldColor = Color3.fromRGB(24, 33, 46),
        OutlineColor = Color3.fromRGB(38, 52, 70),
        AccentColor = Color3.fromRGB(6, 182, 212),
        AccentAltColor = Color3.fromRGB(59, 130, 246),
        FontColor = Color3.fromRGB(232, 240, 248),
        MutedColor = Color3.fromRGB(130, 148, 168),
    },
    Rose = {
        BackgroundColor = Color3.fromRGB(17, 12, 14),
        MainColor = Color3.fromRGB(26, 18, 21),
        FieldColor = Color3.fromRGB(38, 26, 31),
        OutlineColor = Color3.fromRGB(62, 42, 50),
        AccentColor = Color3.fromRGB(244, 63, 94),
        AccentAltColor = Color3.fromRGB(251, 146, 60),
        FontColor = Color3.fromRGB(248, 236, 240),
        MutedColor = Color3.fromRGB(170, 140, 150),
    },
    Emerald = {
        BackgroundColor = Color3.fromRGB(10, 16, 14),
        MainColor = Color3.fromRGB(16, 25, 22),
        FieldColor = Color3.fromRGB(24, 37, 33),
        OutlineColor = Color3.fromRGB(38, 60, 53),
        AccentColor = Color3.fromRGB(16, 185, 129),
        AccentAltColor = Color3.fromRGB(6, 182, 212),
        FontColor = Color3.fromRGB(233, 247, 242),
        MutedColor = Color3.fromRGB(135, 165, 155),
    },
    Mono = {
        BackgroundColor = Color3.fromRGB(12, 12, 12),
        MainColor = Color3.fromRGB(20, 20, 20),
        FieldColor = Color3.fromRGB(30, 30, 30),
        OutlineColor = Color3.fromRGB(48, 48, 48),
        AccentColor = Color3.fromRGB(235, 235, 240),
        AccentAltColor = Color3.fromRGB(150, 150, 165),
        FontColor = Color3.fromRGB(240, 240, 240),
        MutedColor = Color3.fromRGB(150, 150, 150),
    },
}

local Library = {
    Version = "1.0.0",
    Toggled = false,
    Unloaded = false,
    IsPicking = false,

    ToggleKeybind = Enum.KeyCode.RightControl, -- Enum.KeyCode ou um KeyPicker
    UnlockMouseWhileOpen = true,
    NotifyOnError = false,
    NotifySide = "Right",
    CornerRadius = 8,
    ShowToggleFrameInKeybinds = true,

    Toggles = {},
    Options = {},
    Labels = {},
    Buttons = {},

    Window = nil,
    Tabs = {},
    ActiveTab = nil,
    ActivePopup = nil,
    SearchText = "",

    Signals = {},
    UnloadSignals = {},
    DependencyBoxes = {},
    Registry = setmetatable({}, { __mode = "k" }),

    Themes = Themes,
    ThemeName = "Aurora",
    Scheme = {},
}

for Key, Value in Themes.Aurora do
    Library.Scheme[Key] = Value
end
Library.Scheme.RedColor = Color3.fromRGB(239, 68, 68)
Library.Scheme.GreenColor = Color3.fromRGB(34, 197, 94)
Library.Scheme.YellowColor = Color3.fromRGB(245, 158, 11)
Library.Scheme.DarkColor = Color3.new(0, 0, 0)
Library.Scheme.WhiteColor = Color3.new(1, 1, 1)
Library.Scheme.Font = Font.fromEnum(Enum.Font.GothamMedium)
Library.Scheme.FontBold = Font.fromEnum(Enum.Font.GothamBold)

--// Helpers gerais \\--
local function Noop() end

local function Validate(Info, Template)
    if typeof(Info) ~= "table" then
        Info = {}
    end
    for Key, Value in Template do
        if Info[Key] == nil then
            Info[Key] = Value
        end
    end
    return Info
end

local function Round(Value, Decimals)
    local Mult = 10 ^ math.floor(Decimals or 0)
    return math.floor(Value * Mult + 0.5) / Mult
end

local function FormatNumber(Value, Decimals)
    return string.format("%." .. math.floor(Decimals or 0) .. "f", Value)
end

local function Trim(Text)
    return (Text or ""):match("^%s*(.-)%s*$")
end

local function Tween(Object, Time, Props, Style, Direction)
    local Info = TweenInfo.new(Time or 0.15, Style or Enum.EasingStyle.Quad, Direction or Enum.EasingDirection.Out)
    local Created = TweenService:Create(Object, Info, Props)
    Created:Play()
    return Created
end

local function ToHex(Color)
    return string.format(
        "%02X%02X%02X",
        math.floor(Color.R * 255 + 0.5),
        math.floor(Color.G * 255 + 0.5),
        math.floor(Color.B * 255 + 0.5)
    )
end

local function FromHex(Hex)
    Hex = tostring(Hex or ""):gsub("#", "")
    if #Hex ~= 6 then
        return nil
    end
    local R, G, B = tonumber(Hex:sub(1, 2), 16), tonumber(Hex:sub(3, 4), 16), tonumber(Hex:sub(5, 6), 16)
    if not (R and G and B) then
        return nil
    end
    return Color3.fromRGB(R, G, B)
end

local function Shade(Color, Amount)
    return Color:Lerp(Color3.new(1, 1, 1), Amount)
end

--// Criacao de instancias com suporte a tema \\--
local ThemedProps = {
    BackgroundColor3 = true,
    TextColor3 = true,
    ImageColor3 = true,
    BorderColor3 = true,
    ScrollBarImageColor3 = true,
    PlaceholderColor3 = true,
    Color = true,
    FontFace = true,
}

local Templates = {
    Frame = { BorderSizePixel = 0 },
    ScrollingFrame = { BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = "AccentColor" },
    ImageLabel = { BackgroundTransparency = 1, BorderSizePixel = 0 },
    TextLabel = {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        FontFace = "Font",
        TextColor3 = "FontColor",
        TextSize = 14,
        Text = "",
    },
    TextButton = {
        AutoButtonColor = false,
        BorderSizePixel = 0,
        FontFace = "Font",
        TextColor3 = "FontColor",
        TextSize = 14,
        Text = "",
    },
    TextBox = {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        FontFace = "Font",
        TextColor3 = "FontColor",
        PlaceholderColor3 = "MutedColor",
        TextSize = 14,
        Text = "",
        ClearTextOnFocus = false,
    },
    UIListLayout = { SortOrder = Enum.SortOrder.LayoutOrder },
    UIStroke = { ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
}

local function Resolve(Prop, Value)
    local Kind = typeof(Value)
    if Kind == "string" and ThemedProps[Prop] and Library.Scheme[Value] ~= nil then
        return Library.Scheme[Value], Value
    elseif Kind == "function" then
        return Value(), Value
    end
    return Value, nil
end

local function Apply(Inst, Props, Reg)
    for Prop, Value in Props do
        if Prop ~= "Parent" then
            local Resolved, Key = Resolve(Prop, Value)
            Inst[Prop] = Resolved
            Reg[Prop] = Key
        end
    end
end

local function New(ClassName, Props)
    local Inst = Instance.new(ClassName)
    local Reg = {}
    if Templates[ClassName] then
        Apply(Inst, Templates[ClassName], Reg)
    end
    Apply(Inst, Props, Reg)
    if next(Reg) ~= nil then
        Library.Registry[Inst] = Reg
    end
    if Props.Parent then
        Inst.Parent = Props.Parent
    end
    return Inst
end

local function Corner(Inst, Delta)
    return New("UICorner", {
        CornerRadius = UDim.new(0, math.max(0, Library.CornerRadius + (Delta or 0))),
        Parent = Inst,
    })
end

local function Pill(Inst)
    return New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Inst })
end

local function Stroke(Inst, ColorKey, Thickness, Transparency)
    return New("UIStroke", {
        Color = ColorKey or "OutlineColor",
        Thickness = Thickness or 1,
        Transparency = Transparency or 0,
        Parent = Inst,
    })
end

local function Padding(Inst, Top, Right, Bottom, Left)
    return New("UIPadding", {
        PaddingTop = UDim.new(0, Top or 0),
        PaddingRight = UDim.new(0, Right or Top or 0),
        PaddingBottom = UDim.new(0, Bottom or Top or 0),
        PaddingLeft = UDim.new(0, Left or Right or Top or 0),
        Parent = Inst,
    })
end

-- O objeto precisa ter BackgroundColor3 = "WhiteColor" para o gradiente aparecer na cor certa.
local function AccentGradient(Parent, Rotation, Transparency)
    return New("UIGradient", {
        Color = function()
            return ColorSequence.new(Library.Scheme.AccentColor, Library.Scheme.AccentAltColor)
        end,
        Rotation = Rotation or 0,
        Transparency = Transparency or NumberSequence.new(0),
        Parent = Parent,
    })
end

local function MakeIcon(Parent, Icon, Size, Position)
    if Icon == nil or Icon == "" then
        return nil
    end
    local Image = tostring(Icon)
    if tonumber(Image) then
        Image = "rbxassetid://" .. Image
    end
    return New("ImageLabel", {
        Image = Image,
        ImageColor3 = "FontColor",
        AnchorPoint = Vector2.new(0, 0.5),
        Position = Position or UDim2.new(0, 12, 0.5, 0),
        Size = UDim2.fromOffset(Size or 18, Size or 18),
        Parent = Parent,
    })
end

--// Entrada (mouse/toque) \\--
local function MouseLocation()
    return UserInputService:GetMouseLocation()
end

local function IsPointerDown(Input)
    return Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch
end

local function IsPointerMove(Input)
    return Input.UserInputType == Enum.UserInputType.MouseMovement or Input.UserInputType == Enum.UserInputType.Touch
end

local function IsOver(Frame, Pos)
    local AbsPos, AbsSize = Frame.AbsolutePosition, Frame.AbsoluteSize
    return Pos.X >= AbsPos.X and Pos.X <= AbsPos.X + AbsSize.X and Pos.Y >= AbsPos.Y and Pos.Y <= AbsPos.Y + AbsSize.Y
end

local function BindDrag(Target, OnDrag, OnBegin, OnEnd)
    Target.InputBegan:Connect(function(Input)
        if not IsPointerDown(Input) or Library.Unloaded then
            return
        end

        local Moved, Ended
        local function Stop()
            if Moved then
                Moved:Disconnect()
            end
            if Ended then
                Ended:Disconnect()
            end
            if OnEnd then
                OnEnd()
            end
        end

        if OnBegin then
            OnBegin()
        end
        OnDrag(MouseLocation())

        Moved = UserInputService.InputChanged:Connect(function(Changed)
            if IsPointerMove(Changed) then
                OnDrag(MouseLocation())
            end
        end)
        Ended = UserInputService.InputEnded:Connect(function(Changed)
            if IsPointerDown(Changed) then
                Stop()
            end
        end)
    end)
end

local function MakeDraggable(Handle, Target, OnEnd)
    local StartMouse, StartPos = Vector2.zero, Vector2.zero
    BindDrag(Handle, function(Mouse)
        local Delta = Mouse - StartMouse
        local Camera = Workspace.CurrentCamera
        local Viewport = Camera and Camera.ViewportSize or Vector2.new(1920, 1080)
        local Size = Target.AbsoluteSize
        Target.Position = UDim2.fromOffset(
            math.clamp(StartPos.X + Delta.X, -Size.X + 80, Viewport.X - 80),
            math.clamp(StartPos.Y + Delta.Y, 0, Viewport.Y - 40)
        )
    end, function()
        StartMouse = MouseLocation()
        StartPos = Target.AbsolutePosition
    end, OnEnd)
end

--// ScreenGui principal \\--
local ScreenGui = New("ScreenGui", {
    Name = "Aurora_" .. tostring(math.random(100000, 999999)),
    DisplayOrder = 999,
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

do
    pcall(function()
        if protectgui then
            protectgui(ScreenGui)
        elseif syn and syn.protect_gui then
            syn.protect_gui(ScreenGui)
        end
    end)
    local Ok = pcall(function()
        ScreenGui.Parent = (gethui and gethui()) or CoreGui
    end)
    if not Ok or not ScreenGui.Parent then
        ScreenGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
    end
end
Library.ScreenGui = ScreenGui

-- Libera o mouse enquanto o menu esta aberto (util para jogos com shift-lock / primeira pessoa).
local ModalElement = New("TextButton", {
    BackgroundTransparency = 1,
    Modal = false,
    Size = UDim2.fromScale(0, 0),
    Text = "",
    ZIndex = -100,
    Parent = ScreenGui,
})

--// Tooltip \\--
local TooltipLabel = New("TextLabel", {
    Name = "Tooltip",
    BackgroundColor3 = "BackgroundColor",
    BackgroundTransparency = 0,
    AutomaticSize = Enum.AutomaticSize.XY,
    Size = UDim2.fromOffset(0, 0),
    TextSize = 13,
    TextWrapped = true,
    Visible = false,
    ZIndex = 200,
    Parent = ScreenGui,
})
Corner(TooltipLabel, -3)
Stroke(TooltipLabel, "OutlineColor")
Padding(TooltipLabel, 5, 8, 5, 8)
New("UISizeConstraint", { MaxSize = Vector2.new(260, math.huge), Parent = TooltipLabel })

function Library:AddTooltip(Inst, Text)
    if typeof(Text) ~= "string" or Text == "" then
        return
    end
    local function Place()
        local Mouse = MouseLocation()
        TooltipLabel.Position = UDim2.fromOffset(Mouse.X + 14, Mouse.Y + 16)
    end
    Inst.MouseEnter:Connect(function()
        if Library.ActivePopup then
            return
        end
        TooltipLabel.Text = Text
        Place()
        TooltipLabel.Visible = true
    end)
    Inst.MouseMoved:Connect(function()
        if TooltipLabel.Visible then
            Place()
        end
    end)
    Inst.MouseLeave:Connect(function()
        TooltipLabel.Visible = false
    end)
end

--// Notificacoes \\--
local NotificationArea = New("Frame", {
    Name = "Notifications",
    BackgroundTransparency = 1,
    AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, -16, 1, -16),
    Size = UDim2.new(0, 300, 1, -32),
    ZIndex = 100,
    Parent = ScreenGui,
})
New("UIListLayout", {
    Padding = UDim.new(0, 8),
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
    Parent = NotificationArea,
})

function Library:SetNotifySide(Side)
    Library.NotifySide = (string.lower(tostring(Side)) == "left") and "Left" or "Right"
    if Library.NotifySide == "Left" then
        NotificationArea.AnchorPoint = Vector2.new(0, 1)
        NotificationArea.Position = UDim2.new(0, 16, 1, -16)
    else
        NotificationArea.AnchorPoint = Vector2.new(1, 1)
        NotificationArea.Position = UDim2.new(1, -16, 1, -16)
    end
end

--// Sinais, callbacks, tema \\--
function Library:GiveSignal(Connection)
    table.insert(Library.Signals, Connection)
    return Connection
end

function Library:OnUnload(Callback)
    table.insert(Library.UnloadSignals, Callback)
end

function Library:SafeCallback(Func, ...)
    if typeof(Func) ~= "function" then
        return nil
    end
    local Result = table.pack(xpcall(Func, function(Err)
        return debug.traceback(tostring(Err), 2)
    end, ...))
    if not Result[1] then
        warn("[Aurora] erro em callback: " .. tostring(Result[2]))
        if Library.NotifyOnError and Library.Notify then
            Library:Notify({ Title = "Erro em callback", Description = tostring(Result[2]):sub(1, 140), Type = "Error" })
        end
        return nil
    end
    return table.unpack(Result, 2, Result.n)
end

function Library:UpdateTheme()
    for Inst, Reg in Library.Registry do
        for Prop, Key in Reg do
            local Value
            if typeof(Key) == "function" then
                Value = Key()
            else
                Value = Library.Scheme[Key]
            end
            if Value ~= nil then
                pcall(function()
                    Inst[Prop] = Value
                end)
            end
        end
    end
end

function Library:SetTheme(Theme)
    local Data = (typeof(Theme) == "string") and Themes[Theme] or Theme
    if typeof(Data) ~= "table" then
        return false
    end
    if typeof(Theme) == "string" then
        Library.ThemeName = Theme
    end
    for Key, Value in Data do
        Library.Scheme[Key] = Value
    end
    Library:UpdateTheme()

    local Accent, AccentAlt = Library.Options.Aurora_Accent, Library.Options.Aurora_AccentAlt
    if Accent then
        Accent:SetValue(Library.Scheme.AccentColor, true)
    end
    if AccentAlt then
        AccentAlt:SetValue(Library.Scheme.AccentAltColor, true)
    end
    return true
end

function Library:SetAccent(Color, ColorAlt)
    if Color then
        Library.Scheme.AccentColor = Color
        if not ColorAlt then
            local H, S, V = Color:ToHSV()
            ColorAlt = Color3.fromHSV((H + 0.07) % 1, S, V)
        end
    end
    if ColorAlt then
        Library.Scheme.AccentAltColor = ColorAlt
    end
    Library:UpdateTheme()

    local AccentAlt = Library.Options.Aurora_AccentAlt
    if Color and AccentAlt then
        AccentAlt:SetValue(Library.Scheme.AccentAltColor, true)
    end
end

--// Popups (dropdown, keypicker, colorpicker) \\--
function Library:ClosePopup()
    if Library.ActivePopup then
        Library.ActivePopup:Hide()
    end
end

local function MakePopup(Anchor)
    local Frame = New("Frame", {
        Name = "Popup",
        BackgroundColor3 = "BackgroundColor",
        Visible = false,
        ZIndex = 50,
        Parent = ScreenGui,
    })
    Corner(Frame, 0)
    Stroke(Frame, "OutlineColor")

    local Popup = { Frame = Frame, Anchor = Anchor, Open = false, Size = Vector2.new(160, 100) }

    function Popup:Reposition()
        local Pos, Size = Anchor.AbsolutePosition, Anchor.AbsoluteSize
        local Camera = Workspace.CurrentCamera
        local Viewport = Camera and Camera.ViewportSize or Vector2.new(1920, 1080)
        local X = math.clamp(Pos.X, 4, math.max(4, Viewport.X - Popup.Size.X - 4))
        local Y = Pos.Y + Size.Y + 4
        if Y + Popup.Size.Y > Viewport.Y - 4 then
            Y = Pos.Y - Popup.Size.Y - 4
        end
        Frame.Position = UDim2.fromOffset(X, math.max(4, Y))
        Frame.Size = UDim2.fromOffset(Popup.Size.X, Popup.Size.Y)
    end

    function Popup:Show(SizeVec)
        if SizeVec then
            Popup.Size = SizeVec
        end
        if Library.ActivePopup and Library.ActivePopup ~= Popup then
            Library.ActivePopup:Hide()
        end
        Library.ActivePopup = Popup
        Popup.Open = true
        Popup:Reposition()
        Frame.Visible = true
        TooltipLabel.Visible = false
        if Popup.OnShow then
            Popup.OnShow()
        end
    end

    function Popup:Hide()
        if not Popup.Open then
            return
        end
        Popup.Open = false
        Frame.Visible = false
        if Library.ActivePopup == Popup then
            Library.ActivePopup = nil
        end
        if Popup.OnHide then
            Popup.OnHide()
        end
    end

    function Popup:Toggle(SizeVec)
        if Popup.Open then
            Popup:Hide()
        else
            Popup:Show(SizeVec)
        end
    end

    Anchor:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
        if Popup.Open then
            Popup:Reposition()
        end
    end)

    return Popup
end

Library:GiveSignal(UserInputService.InputBegan:Connect(function(Input)
    if Library.Unloaded or not Library.ActivePopup or not IsPointerDown(Input) then
        return
    end
    local Popup = Library.ActivePopup
    local Mouse = MouseLocation()
    if not IsOver(Popup.Frame, Mouse) and not IsOver(Popup.Anchor, Mouse) then
        Popup:Hide()
    end
end))

--// Abrir/fechar a janela \\--
function Library:Toggle(State)
    if Library.Unloaded then
        return
    end
    if State == nil then
        State = not Library.Toggled
    end
    State = State and true or false
    if State == Library.Toggled then
        return
    end
    Library.Toggled = State

    local Window = Library.Window
    ModalElement.Modal = State and Library.UnlockMouseWhileOpen or false
    if not Window then
        return
    end

    Library.ToggleToken = (Library.ToggleToken or 0) + 1
    local Token = Library.ToggleToken
    local Main, Rest = Window.Main, Window.RestPos

    if State then
        Main.Position = UDim2.new(Rest.X.Scale, Rest.X.Offset, Rest.Y.Scale, Rest.Y.Offset + 16)
        Main.Visible = true
        Tween(Main, 0.24, { Position = Rest }, Enum.EasingStyle.Quint)
    else
        Library:ClosePopup()
        TooltipLabel.Visible = false
        Tween(Main, 0.14, { Position = UDim2.new(Rest.X.Scale, Rest.X.Offset, Rest.Y.Scale, Rest.Y.Offset + 10) })
        task.delay(0.15, function()
            if Library.ToggleToken == Token and not Library.Toggled then
                Main.Visible = false
                Main.Position = Rest
            end
        end)
    end
end

function Library:GetToggleKeyName()
    local Key = Library.ToggleKeybind
    if typeof(Key) == "EnumItem" then
        return Key.Name
    elseif typeof(Key) == "table" and Key.Value then
        return tostring(Key.Value)
    end
    return "?"
end

function Library:UpdateFooter()
    local Window = Library.Window
    if Window and Window.FooterHint then
        Window.FooterHint.Text = string.format("[%s] mostrar/esconder", Library:GetToggleKeyName())
    end
end

function Library:SetToggleKey(Key)
    Library.ToggleKeybind = Key
    Library:UpdateFooter()
end

Library:GiveSignal(UserInputService.InputBegan:Connect(function(Input)
    if Library.Unloaded or UserInputService:GetFocusedTextBox() then
        return
    end
    if typeof(Library.ToggleKeybind) == "EnumItem" and Input.KeyCode == Library.ToggleKeybind then
        Library:Toggle()
    end
end))

--// Notify \\--
function Library:Notify(Info, Time)
    if Library.Unloaded then
        return nil
    end
    if typeof(Info) == "string" then
        Info = { Description = Info, Time = Time }
    end
    Info = Validate(Info, { Title = "", Description = "", Time = 4, Type = "Info", SoundId = nil, Persist = false })
    if Info.Duration then
        Info.Time = Info.Duration
    end

    local KeyByType = { Info = "AccentColor", Success = "GreenColor", Warning = "YellowColor", Error = "RedColor" }
    local StripeKey = KeyByType[Info.Type] or "AccentColor"
    local Side = Library.NotifySide
    local Hidden = UDim2.new(Side == "Left" and -1.2 or 1.2, 0, 0, 0)

    local Wrapper = New("Frame", {
        BackgroundTransparency = 1,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.new(1, 0, 0, 0),
        Parent = NotificationArea,
    })
    local Card = New("Frame", {
        BackgroundColor3 = "MainColor",
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.new(1, 0, 0, 0),
        Position = Hidden,
        Parent = Wrapper,
    })
    Corner(Card, 0)
    Stroke(Card, "OutlineColor")

    local Stripe = New("Frame", {
        BackgroundColor3 = StripeKey,
        Position = UDim2.fromOffset(8, 10),
        Size = UDim2.new(0, 3, 1, -20),
        Parent = Card,
    })
    Pill(Stripe)

    local Content = New("Frame", {
        BackgroundTransparency = 1,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.new(1, 0, 0, 0),
        Parent = Card,
    })
    New("UIListLayout", { Padding = UDim.new(0, 2), Parent = Content })
    Padding(Content, 11, 12, 13, 22)

    local Order = 0
    if Info.Title ~= "" then
        Order += 1
        New("TextLabel", {
            Text = Info.Title,
            FontFace = "FontBold",
            TextSize = 14,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.new(1, 0, 0, 16),
            LayoutOrder = Order,
            Parent = Content,
        })
    end
    if Info.Description ~= "" then
        Order += 1
        New("TextLabel", {
            Text = Info.Description,
            TextColor3 = (Info.Title ~= "") and "MutedColor" or "FontColor",
            TextSize = 13,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.new(1, 0, 0, 16),
            LayoutOrder = Order,
            Parent = Content,
        })
    end

    local Track = New("Frame", {
        BackgroundColor3 = "OutlineColor",
        BackgroundTransparency = 0.4,
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 22, 1, -5),
        Size = UDim2.new(1, -34, 0, 2),
        Visible = not Info.Persist,
        Parent = Card,
    })
    Pill(Track)
    local Fill = New("Frame", { BackgroundColor3 = StripeKey, Size = UDim2.fromScale(1, 1), Parent = Track })
    Pill(Fill)

    if Info.SoundId then
        local Sound = New("Sound", { SoundId = tostring(Info.SoundId), Volume = 0.5, Parent = ScreenGui })
        Sound:Play()
        task.delay(4, function()
            Sound:Destroy()
        end)
    end

    local Notification = {}
    local Closed = false
    function Notification:Destroy()
        if Closed then
            return
        end
        Closed = true
        Tween(Card, 0.25, { Position = Hidden })
        task.delay(0.28, function()
            Wrapper:Destroy()
        end)
    end

    Tween(Card, 0.3, { Position = UDim2.new(0, 0, 0, 0) }, Enum.EasingStyle.Back)
    if not Info.Persist then
        Tween(Fill, math.max(Info.Time, 0.1), { Size = UDim2.new(0, 0, 1, 0) }, Enum.EasingStyle.Linear)
        task.delay(Info.Time, function()
            Notification:Destroy()
        end)
    end
    return Notification
end

--// Lista de keybinds \\--
local KeybindFrame, KeybindContainer
local function EnsureKeybindFrame()
    if KeybindFrame then
        return
    end
    KeybindFrame = New("Frame", {
        Name = "Keybinds",
        BackgroundColor3 = "BackgroundColor",
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromOffset(180, 0),
        Position = UDim2.fromOffset(16, 220),
        Visible = false,
        ZIndex = 20,
        Parent = ScreenGui,
    })
    Corner(KeybindFrame, 0)
    Stroke(KeybindFrame, "OutlineColor")
    New("UIListLayout", { Parent = KeybindFrame })

    local Header = New("TextLabel", {
        Text = "Keybinds",
        FontFace = "FontBold",
        TextSize = 13,
        Size = UDim2.new(1, 0, 0, 28),
        LayoutOrder = 0,
        Parent = KeybindFrame,
    })
    local Line = New("Frame", {
        BackgroundColor3 = "WhiteColor",
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, 0),
        Size = UDim2.new(1, -16, 0, 2),
        Parent = Header,
    })
    Pill(Line)
    AccentGradient(Line, 0)

    KeybindContainer = New("Frame", {
        BackgroundTransparency = 1,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.new(1, 0, 0, 0),
        LayoutOrder = 1,
        Parent = KeybindFrame,
    })
    New("UIListLayout", { Padding = UDim.new(0, 3), Parent = KeybindContainer })
    Padding(KeybindContainer, 8, 10, 8, 10)
    MakeDraggable(Header, KeybindFrame)
end

function Library:SetKeybindListVisible(Visible)
    EnsureKeybindFrame()
    KeybindFrame.Visible = Visible and true or false
end

--// Busca \\--
local function ElementMatches(El, Search)
    if Search == "" then
        return true
    end
    if El.Text and El.Text ~= "" and string.find(string.lower(tostring(El.Text)), Search, 1, true) then
        return true
    end
    if El.Sub and El.Sub.Text and string.find(string.lower(tostring(El.Sub.Text)), Search, 1, true) then
        return true
    end
    return false
end

local function ApplyVisibility(El)
    local Search = string.lower(Trim(Library.SearchText))
    El.Holder.Visible = (El.Visible ~= false) and ElementMatches(El, Search)
end

function Library:UpdateSearch(Text)
    Library.SearchText = Text or ""
    local Search = string.lower(Trim(Library.SearchText))

    local FirstMatch, ActiveHas = nil, false
    for _, Tab in Library.Tabs do
        local Counts, TabHas = {}, false
        for _, El in Tab.Elements do
            local Match = ElementMatches(El, Search)
            El.Holder.Visible = (El.Visible ~= false) and Match
            if Match and El.Visible ~= false and El.Type ~= "Divider" and Search ~= "" then
                TabHas = true
                if El.Group then
                    Counts[El.Group] = (Counts[El.Group] or 0) + 1
                end
            end
        end
        for _, Group in Tab.Groupboxes do
            Group.Holder.Visible = (Search == "") or ((Counts[Group] or 0) > 0)
        end
        if TabHas then
            FirstMatch = FirstMatch or Tab
            if Tab == Library.ActiveTab then
                ActiveHas = true
            end
        end
    end

    if Search ~= "" and not ActiveHas and FirstMatch then
        FirstMatch:Show()
    end
end

function Library:UpdateDependencyBoxes()
    for _, Box in Library.DependencyBoxes do
        Box:Update()
    end
end

--// Elementos \\--
local Elements = {}
local Addons = {}

local function ApplyMixin(Target)
    for Name, Func in Elements do
        Target[Name] = Func
    end
    return Target
end

local function NextOrder(Owner)
    Owner.Order = (Owner.Order or 0) + 1
    return Owner.Order
end

local function Register(Owner, El, Idx)
    El.Visible = true
    El.Idx = Idx
    El.Owner = Owner
    table.insert(Owner.Tab.Elements, El)
    if Owner.Group then
        El.Group = Owner.Group
        table.insert(Owner.Group.Elements, El)
    end

    function El:SetVisible(Visible)
        El.Visible = Visible and true or false
        ApplyVisibility(El)
    end

    function El:Destroy()
        local function Remove(List)
            local Index = table.find(List, El)
            if Index then
                table.remove(List, Index)
            end
        end
        Remove(Owner.Tab.Elements)
        if El.Group then
            Remove(El.Group.Elements)
        end
        if Idx ~= nil then
            if Library.Toggles[Idx] == El then
                Library.Toggles[Idx] = nil
            end
            if Library.Options[Idx] == El then
                Library.Options[Idx] = nil
            end
        end
        El.Holder:Destroy()
        Library:UpdateDependencyBoxes()
    end

    ApplyVisibility(El)
    return El
end

local function MakeAddonsHolder(Parent, OffsetX)
    local Holder = New("Frame", {
        Name = "Addons",
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, OffsetX, 0.5, 0),
        Size = UDim2.fromOffset(0, 22),
        AutomaticSize = Enum.AutomaticSize.X,
        Parent = Parent,
    })
    New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 6),
        Parent = Holder,
    })
    return Holder
end

local function MakeChevron(Parent, Position)
    local Chevron = New("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = Position,
        Size = UDim2.fromOffset(12, 12),
        Parent = Parent,
    })
    for _, Sign in { -1, 1 } do
        local Arm = New("Frame", {
            BackgroundColor3 = "MutedColor",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, Sign * 2.5, 0.5, 0),
            Size = UDim2.fromOffset(7, 2),
            Rotation = -Sign * 40,
            Parent = Chevron,
        })
        Pill(Arm)
    end
    return Chevron
end

-- Reserva espaco do texto para nao ficar embaixo dos addons (keypicker/colorpicker).
local function ReserveForAddons(TextLabel, AddonsHolder, Base)
    local function Update()
        TextLabel.Size = UDim2.new(1, -(Base + AddonsHolder.AbsoluteSize.X + 6), TextLabel.Size.Y.Scale, TextLabel.Size.Y.Offset)
    end
    AddonsHolder:GetPropertyChangedSignal("AbsoluteSize"):Connect(Update)
end

--// Label \\--
function Elements:AddLabel(...)
    local Args = { ... }
    local Idx, Info
    if typeof(Args[1]) == "table" then
        Info = Args[1]
    elseif typeof(Args[2]) == "table" then
        Idx, Info = Args[1], Args[2]
    elseif typeof(Args[2]) == "string" then
        Idx, Info = Args[1], { Text = Args[2], DoesWrap = Args[3] }
    else
        Info = { Text = Args[1], DoesWrap = Args[2] }
    end
    Info = Validate(Info, { Text = "Label", DoesWrap = true, Visible = true, Size = 14, Tooltip = nil })

    local Label = { Type = "Label", Text = Info.Text, Addons = {} }
    local Holder = New("Frame", {
        Name = "Label",
        BackgroundTransparency = 1,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.new(1, 0, 0, 22),
        LayoutOrder = NextOrder(self),
        Parent = self.Container,
    })
    local TextLabel = New("TextLabel", {
        Text = Info.Text,
        TextSize = Info.Size,
        TextWrapped = Info.DoesWrap,
        TextXAlignment = Enum.TextXAlignment.Left,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.new(1, 0, 0, 22),
        Parent = Holder,
    })
    Label.Holder, Label.TextLabel = Holder, TextLabel
    Label.AddonsHolder = MakeAddonsHolder(Holder, 0)
    ReserveForAddons(TextLabel, Label.AddonsHolder, 0)

    function Label:SetText(Text)
        Label.Text = Text
        TextLabel.Text = Text
    end

    Label.AddKeyPicker = Addons.AddKeyPicker
    Label.AddColorPicker = Addons.AddColorPicker
    Library:AddTooltip(Holder, Info.Tooltip)

    Register(self, Label, Idx)
    Label:SetVisible(Info.Visible)
    if Idx ~= nil then
        Library.Labels[Idx] = Label
    end
    return Label
end

--// Divider \\--
function Elements:AddDivider(Text)
    local HasText = typeof(Text) == "string" and Text ~= ""
    local Holder = New("Frame", {
        Name = "Divider",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, HasText and 22 or 10),
        LayoutOrder = NextOrder(self),
        Parent = self.Container,
    })
    if HasText then
        New("TextLabel", {
            Text = string.upper(Text),
            FontFace = "FontBold",
            TextSize = 11,
            TextColor3 = "MutedColor",
            TextXAlignment = Enum.TextXAlignment.Left,
            Size = UDim2.new(1, 0, 0, 18),
            Parent = Holder,
        })
    end
    New("Frame", {
        BackgroundColor3 = "OutlineColor",
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, HasText and 1 or 0.5, HasText and -2 or 0),
        Size = UDim2.new(1, 0, 0, 1),
        Parent = Holder,
    })
    return Register(self, { Type = "Divider", Holder = Holder, Text = HasText and Text or nil })
end

--// Button \\--
local function BuildButton(RowHolder, Button, Tooltip)
    local Base = New("TextButton", {
        Name = "Button",
        BackgroundColor3 = "FieldColor",
        Text = Button.Text,
        Size = UDim2.fromScale(1, 1),
        Parent = RowHolder,
    })
    Corner(Base, -1)
    local BaseStroke = Stroke(Base, "OutlineColor")
    Button.Base = Base

    local function SetDisabledLook()
        Base.TextTransparency = Button.Disabled and 0.55 or 0
    end
    SetDisabledLook()

    Base.MouseEnter:Connect(function()
        if Button.Disabled then
            return
        end
        Tween(Base, 0.12, { BackgroundColor3 = Shade(Library.Scheme.FieldColor, 0.06) })
        Tween(BaseStroke, 0.12, { Color = Library.Scheme.AccentColor })
    end)
    Base.MouseLeave:Connect(function()
        Tween(Base, 0.12, { BackgroundColor3 = Library.Scheme.FieldColor })
        Tween(BaseStroke, 0.12, { Color = Library.Scheme.OutlineColor })
    end)
    Base.MouseButton1Down:Connect(function()
        if not Button.Disabled then
            Tween(Base, 0.06, { BackgroundColor3 = Shade(Library.Scheme.FieldColor, 0.12) })
        end
    end)
    Base.MouseButton1Click:Connect(function()
        if Button.Disabled then
            return
        end
        Tween(Base, 0.12, { BackgroundColor3 = Shade(Library.Scheme.FieldColor, 0.06) })
        if Button.DoubleClick then
            if not Button.Armed then
                Button.Armed = true
                Base.Text = "Clique de novo"
                task.delay(2.5, function()
                    if Button.Armed then
                        Button.Armed = false
                        Base.Text = Button.Text
                    end
                end)
                return
            end
            Button.Armed = false
            Base.Text = Button.Text
        end
        Library:SafeCallback(Button.Func)
    end)

    function Button:SetText(Text)
        Button.Text = Text
        Base.Text = Text
    end
    function Button:SetDisabled(Disabled)
        Button.Disabled = Disabled and true or false
        SetDisabledLook()
    end
    Library:AddTooltip(Base, Tooltip)
end

function Elements:AddButton(...)
    local Args = { ... }
    local Info
    if typeof(Args[1]) == "table" then
        Info = Args[1]
    else
        Info = { Text = Args[1], Func = Args[2] }
    end
    Info = Validate(Info, { Text = "Button", Func = Noop, DoubleClick = false, Tooltip = nil, Disabled = false, Visible = true })
    if Info.Callback and Info.Func == Noop then
        Info.Func = Info.Callback
    end

    local Button = {
        Type = "Button",
        Text = Info.Text,
        Func = Info.Func,
        DoubleClick = Info.DoubleClick,
        Disabled = Info.Disabled,
    }
    local RowHolder = New("Frame", {
        Name = "ButtonRow",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 32),
        LayoutOrder = NextOrder(self),
        Parent = self.Container,
    })
    New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), Parent = RowHolder })
    Button.Holder = RowHolder
    BuildButton(RowHolder, Button, Info.Tooltip)

    function Button:AddButton(...)
        local SubArgs = { ... }
        local SubInfo
        if typeof(SubArgs[1]) == "table" then
            SubInfo = SubArgs[1]
        else
            SubInfo = { Text = SubArgs[1], Func = SubArgs[2] }
        end
        SubInfo = Validate(SubInfo, { Text = "Button", Func = Noop, DoubleClick = false, Tooltip = nil, Disabled = false })

        local Sub = {
            Type = "SubButton",
            Text = SubInfo.Text,
            Func = SubInfo.Func,
            DoubleClick = SubInfo.DoubleClick,
            Disabled = SubInfo.Disabled,
            Holder = RowHolder,
        }
        BuildButton(RowHolder, Sub, SubInfo.Tooltip)
        Button.Base.Size = UDim2.new(0.5, -4, 1, 0)
        Sub.Base.Size = UDim2.new(0.5, -4, 1, 0)
        Button.Sub = Sub
        return Sub
    end

    Register(self, Button)
    Button:SetVisible(Info.Visible)
    return Button
end

--// Toggle \\--
function Elements:AddToggle(Idx, Info)
    Info = Validate(Info, {
        Text = "Toggle",
        Default = false,
        Callback = Noop,
        Changed = Noop,
        Risky = false,
        Disabled = false,
        Visible = true,
        Tooltip = nil,
    })
    local Toggle = {
        Type = "Toggle",
        Text = Info.Text,
        Value = Info.Default and true or false,
        Disabled = Info.Disabled,
        Risky = Info.Risky,
        Callback = Info.Callback,
        Changed = Info.Changed,
        Addons = {},
    }

    local Row = New("TextButton", {
        Name = "Toggle",
        BackgroundColor3 = "FieldColor",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 28),
        LayoutOrder = NextOrder(self),
        Parent = self.Container,
    })
    Corner(Row, -2)

    local Label = New("TextLabel", {
        Text = Info.Text,
        TextColor3 = Info.Risky and "RedColor" or "FontColor",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.fromOffset(8, 0),
        Size = UDim2.new(1, -56, 1, 0),
        Parent = Row,
    })

    local Track = New("Frame", {
        BackgroundColor3 = "OutlineColor",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -6, 0.5, 0),
        Size = UDim2.fromOffset(36, 18),
        Parent = Row,
    })
    Pill(Track)
    local Fill = New("Frame", {
        BackgroundColor3 = "WhiteColor",
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Parent = Track,
    })
    Pill(Fill)
    AccentGradient(Fill, 0)
    local Knob = New("Frame", {
        BackgroundColor3 = "WhiteColor",
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 3, 0.5, 0),
        Size = UDim2.fromOffset(12, 12),
        Parent = Track,
    })
    Pill(Knob)

    Toggle.Holder, Toggle.TextLabel, Toggle.Row = Row, Label, Row
    Toggle.AddonsHolder = MakeAddonsHolder(Row, -50)
    ReserveForAddons(Label, Toggle.AddonsHolder, 8 + 48)

    function Toggle:Display(Instant)
        local Time = Instant and 0 or 0.16
        Tween(Fill, Time, { BackgroundTransparency = Toggle.Value and 0 or 1 })
        Tween(Knob, Time, {
            Position = Toggle.Value and UDim2.new(1, -15, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
        }, Enum.EasingStyle.Quint)
        Label.TextTransparency = Toggle.Disabled and 0.55 or 0
    end

    function Toggle:SetValue(Value)
        if Toggle.Disabled then
            return
        end
        Value = Value and true or false
        if Toggle.Value == Value then
            return
        end
        Toggle.Value = Value
        Toggle:Display()
        for _, Addon in Toggle.Addons do
            if Addon.Type == "KeyPicker" and Addon.SyncToggleState then
                Addon.Toggled = Value
                Addon:Update()
            end
        end
        Library:SafeCallback(Toggle.Callback, Value)
        Library:SafeCallback(Toggle.Changed, Value)
        Library:UpdateDependencyBoxes()
    end

    function Toggle:OnChanged(Func)
        Toggle.Changed = Func
    end

    function Toggle:SetText(Text)
        Toggle.Text = Text
        Label.Text = Text
    end

    function Toggle:SetDisabled(Disabled)
        Toggle.Disabled = Disabled and true or false
        Toggle:Display(true)
    end

    Toggle.AddKeyPicker = Addons.AddKeyPicker
    Toggle.AddColorPicker = Addons.AddColorPicker

    Row.MouseButton1Click:Connect(function()
        Toggle:SetValue(not Toggle.Value)
    end)
    Row.MouseEnter:Connect(function()
        if not Toggle.Disabled then
            Tween(Row, 0.1, { BackgroundTransparency = 0.55 })
        end
    end)
    Row.MouseLeave:Connect(function()
        Tween(Row, 0.1, { BackgroundTransparency = 1 })
    end)
    Library:AddTooltip(Row, Info.Tooltip)

    Toggle:Display(true)
    Register(self, Toggle, Idx)
    Toggle:SetVisible(Info.Visible)
    if Idx ~= nil then
        Library.Toggles[Idx] = Toggle
    end
    Library:UpdateDependencyBoxes()
    return Toggle
end

--// Slider \\--
function Elements:AddSlider(Idx, Info)
    Info = Validate(Info, {
        Text = "Slider",
        Default = 0,
        Min = 0,
        Max = 100,
        Rounding = 0,
        Prefix = "",
        Suffix = "",
        Callback = Noop,
        Changed = Noop,
        Disabled = false,
        Visible = true,
        Tooltip = nil,
        AllowRightClickInput = true,
    })
    assert(Info.Max > Info.Min, "[Aurora] Slider.Max precisa ser maior que Slider.Min")

    local Slider = {
        Type = "Slider",
        Text = Info.Text,
        Min = Info.Min,
        Max = Info.Max,
        Rounding = Info.Rounding,
        Prefix = Info.Prefix,
        Suffix = Info.Suffix,
        Callback = Info.Callback,
        Changed = Info.Changed,
        Disabled = Info.Disabled,
    }
    Slider.Value = math.clamp(Round(Info.Default, Info.Rounding), Info.Min, Info.Max)

    local Holder = New("Frame", {
        Name = "Slider",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 46),
        LayoutOrder = NextOrder(self),
        Parent = self.Container,
    })
    local Title = New("TextLabel", {
        Text = Info.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Size = UDim2.new(1, -90, 0, 18),
        Parent = Holder,
    })
    local ValueLabel = New("TextLabel", {
        TextColor3 = "MutedColor",
        TextXAlignment = Enum.TextXAlignment.Right,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 0, 0, 0),
        Size = UDim2.fromOffset(84, 18),
        Parent = Holder,
    })
    local ValueBox = New("TextBox", {
        BackgroundColor3 = "FieldColor",
        BackgroundTransparency = 0,
        TextXAlignment = Enum.TextXAlignment.Center,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 0, 0, -1),
        Size = UDim2.fromOffset(70, 20),
        Visible = false,
        Parent = Holder,
    })
    Corner(ValueBox, -4)
    Stroke(ValueBox, "AccentColor")

    local Track = New("Frame", {
        BackgroundColor3 = "OutlineColor",
        Position = UDim2.fromOffset(0, 30),
        Size = UDim2.new(1, 0, 0, 6),
        Parent = Holder,
    })
    Pill(Track)
    local Fill = New("Frame", { BackgroundColor3 = "WhiteColor", Size = UDim2.fromScale(0, 1), Parent = Track })
    Pill(Fill)
    AccentGradient(Fill, 0)
    local Knob = New("Frame", {
        BackgroundColor3 = "WhiteColor",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.fromOffset(14, 14),
        Parent = Track,
    })
    Pill(Knob)
    Stroke(Knob, "AccentColor", 2)

    local Hit = New("TextButton", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 18),
        Size = UDim2.new(1, 0, 0, 26),
        Parent = Holder,
    })

    Slider.Holder = Holder

    function Slider:Display()
        local Alpha = (Slider.Value - Slider.Min) / (Slider.Max - Slider.Min)
        Fill.Size = UDim2.new(Alpha, 0, 1, 0)
        Knob.Position = UDim2.new(Alpha, 0, 0.5, 0)
        ValueLabel.Text = Slider.Prefix .. FormatNumber(Slider.Value, Slider.Rounding) .. Slider.Suffix
        Title.TextTransparency = Slider.Disabled and 0.55 or 0
    end

    function Slider:SetValue(Value)
        Value = tonumber(Value)
        if not Value or Slider.Disabled then
            return
        end
        Value = math.clamp(Round(Value, Slider.Rounding), Slider.Min, Slider.Max)
        if Value == Slider.Value then
            return
        end
        Slider.Value = Value
        Slider:Display()
        Library:SafeCallback(Slider.Callback, Value)
        Library:SafeCallback(Slider.Changed, Value)
    end

    function Slider:OnChanged(Func)
        Slider.Changed = Func
    end
    function Slider:SetMin(Min)
        Slider.Min = Min
        Slider.Value = math.clamp(Slider.Value, Slider.Min, Slider.Max)
        Slider:Display()
    end
    function Slider:SetMax(Max)
        Slider.Max = Max
        Slider.Value = math.clamp(Slider.Value, Slider.Min, Slider.Max)
        Slider:Display()
    end
    function Slider:SetText(Text)
        Slider.Text = Text
        Title.Text = Text
    end
    function Slider:SetDisabled(Disabled)
        Slider.Disabled = Disabled and true or false
        Slider:Display()
    end

    BindDrag(Hit, function(Mouse)
        if Slider.Disabled then
            return
        end
        local Alpha = math.clamp((Mouse.X - Track.AbsolutePosition.X) / math.max(Track.AbsoluteSize.X, 1), 0, 1)
        Slider:SetValue(Slider.Min + (Slider.Max - Slider.Min) * Alpha)
    end)
    Hit.MouseEnter:Connect(function()
        Tween(Knob, 0.1, { Size = UDim2.fromOffset(17, 17) })
    end)
    Hit.MouseLeave:Connect(function()
        Tween(Knob, 0.1, { Size = UDim2.fromOffset(14, 14) })
    end)

    if Info.AllowRightClickInput then
        Hit.MouseButton2Click:Connect(function()
            if Slider.Disabled then
                return
            end
            ValueLabel.Visible = false
            ValueBox.Text = tostring(Slider.Value)
            ValueBox.Visible = true
            ValueBox:CaptureFocus()
        end)
        ValueBox.FocusLost:Connect(function()
            Slider:SetValue(ValueBox.Text)
            ValueBox.Visible = false
            ValueLabel.Visible = true
        end)
    end
    Library:AddTooltip(Holder, Info.Tooltip)

    Slider:Display()
    Register(self, Slider, Idx)
    Slider:SetVisible(Info.Visible)
    if Idx ~= nil then
        Library.Options[Idx] = Slider
    end
    return Slider
end

--// Input \\--
function Elements:AddInput(Idx, Info)
    Info = Validate(Info, {
        Text = "",
        Default = "",
        Placeholder = "",
        Numeric = false,
        Finished = false,
        ClearTextOnFocus = false,
        Callback = Noop,
        Changed = Noop,
        Disabled = false,
        Visible = true,
        Tooltip = nil,
    })
    local HasTitle = Info.Text ~= ""
    local Input = {
        Type = "Input",
        Text = Info.Text,
        Value = tostring(Info.Default),
        Numeric = Info.Numeric,
        Finished = Info.Finished,
        Callback = Info.Callback,
        Changed = Info.Changed,
        Disabled = Info.Disabled,
    }

    local Holder = New("Frame", {
        Name = "Input",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, HasTitle and 56 or 32),
        LayoutOrder = NextOrder(self),
        Parent = self.Container,
    })
    local Title
    if HasTitle then
        Title = New("TextLabel", {
            Text = Info.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            Size = UDim2.new(1, 0, 0, 18),
            Parent = Holder,
        })
    end
    local Field = New("Frame", {
        BackgroundColor3 = "FieldColor",
        Position = UDim2.fromOffset(0, HasTitle and 22 or 0),
        Size = UDim2.new(1, 0, 0, 32),
        Parent = Holder,
    })
    Corner(Field, -1)
    local FieldStroke = Stroke(Field, "OutlineColor")
    local Box = New("TextBox", {
        Text = Input.Value,
        PlaceholderText = Info.Placeholder,
        ClearTextOnFocus = Info.ClearTextOnFocus,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClipsDescendants = true,
        Position = UDim2.fromOffset(10, 0),
        Size = UDim2.new(1, -20, 1, 0),
        Parent = Field,
    })
    Input.Holder = Holder

    function Input:SetValue(Text)
        Text = tostring(Text or "")
        if Input.Numeric then
            Text = Text:gsub("[^%d%.%-]", "")
        end
        Box.Text = Text
        if Input.Value == Text then
            return
        end
        Input.Value = Text
        Library:SafeCallback(Input.Callback, Text)
        Library:SafeCallback(Input.Changed, Text)
    end
    function Input:OnChanged(Func)
        Input.Changed = Func
    end
    function Input:SetText(Text)
        Input.Text = Text
        if Title then
            Title.Text = Text
        end
    end
    function Input:SetDisabled(Disabled)
        Input.Disabled = Disabled and true or false
        Box.TextEditable = not Input.Disabled
        Box.TextTransparency = Input.Disabled and 0.55 or 0
    end

    Box:GetPropertyChangedSignal("Text"):Connect(function()
        if Input.Numeric then
            local Clean = Box.Text:gsub("[^%d%.%-]", "")
            if Clean ~= Box.Text then
                Box.Text = Clean
                return
            end
        end
        if not Input.Finished and Box.Text ~= Input.Value then
            Input.Value = Box.Text
            Library:SafeCallback(Input.Callback, Input.Value)
            Library:SafeCallback(Input.Changed, Input.Value)
        end
    end)
    Box.Focused:Connect(function()
        Tween(FieldStroke, 0.12, { Color = Library.Scheme.AccentColor })
    end)
    Box.FocusLost:Connect(function(Enter)
        Tween(FieldStroke, 0.12, { Color = Library.Scheme.OutlineColor })
        if Input.Finished and Enter then
            Input:SetValue(Box.Text)
        end
    end)
    Library:AddTooltip(Holder, Info.Tooltip)

    Input:SetDisabled(Info.Disabled)
    Register(self, Input, Idx)
    Input:SetVisible(Info.Visible)
    if Idx ~= nil then
        Library.Options[Idx] = Input
    end
    return Input
end

--// Dropdown \\--
local function PlayerNames(ExcludeLocal, Leaving)
    local Names = {}
    for _, Player in Players:GetPlayers() do
        if Player ~= Leaving and not (ExcludeLocal and Player == Players.LocalPlayer) then
            table.insert(Names, Player.Name)
        end
    end
    table.sort(Names, function(A, B)
        return A:lower() < B:lower()
    end)
    return Names
end

function Elements:AddDropdown(Idx, Info)
    Info = Validate(Info, {
        Text = "",
        Values = {},
        Default = nil,
        Multi = false,
        AllowNull = false,
        Searchable = false,
        SpecialType = nil,
        ExcludeLocalPlayer = false,
        MaxVisibleItems = 7,
        Placeholder = "---",
        Callback = Noop,
        Changed = Noop,
        Disabled = false,
        Visible = true,
        Tooltip = nil,
    })
    local HasTitle = Info.Text ~= ""
    local Dropdown = {
        Type = "Dropdown",
        Text = Info.Text,
        Values = Info.Values,
        Multi = Info.Multi,
        AllowNull = Info.AllowNull,
        SpecialType = Info.SpecialType,
        Callback = Info.Callback,
        Changed = Info.Changed,
        Disabled = Info.Disabled,
        Value = Info.Multi and {} or nil,
    }
    if Info.SpecialType == "Player" then
        Dropdown.Values = PlayerNames(Info.ExcludeLocalPlayer)
    end

    local Holder = New("Frame", {
        Name = "Dropdown",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, HasTitle and 58 or 34),
        LayoutOrder = NextOrder(self),
        Parent = self.Container,
    })
    local Title
    if HasTitle then
        Title = New("TextLabel", {
            Text = Info.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            Size = UDim2.new(1, 0, 0, 18),
            Parent = Holder,
        })
    end
    local Field = New("TextButton", {
        BackgroundColor3 = "FieldColor",
        Position = UDim2.fromOffset(0, HasTitle and 22 or 0),
        Size = UDim2.new(1, 0, 0, 34),
        Parent = Holder,
    })
    Corner(Field, -1)
    local FieldStroke = Stroke(Field, "OutlineColor")
    local ValueLabel = New("TextLabel", {
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.fromOffset(10, 0),
        Size = UDim2.new(1, -34, 1, 0),
        Parent = Field,
    })
    local Chevron = MakeChevron(Field, UDim2.new(1, -16, 0.5, 0))
    Dropdown.Holder = Holder

    -- Popup
    local SearchH = Info.Searchable and 32 or 0
    local Popup = MakePopup(Field)
    local Searchbox
    if Info.Searchable then
        local SearchField = New("Frame", {
            BackgroundColor3 = "FieldColor",
            Position = UDim2.fromOffset(4, 4),
            Size = UDim2.new(1, -8, 0, 26),
            Parent = Popup.Frame,
        })
        Corner(SearchField, -3)
        Searchbox = New("TextBox", {
            PlaceholderText = "Pesquisar...",
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(8, 0),
            Size = UDim2.new(1, -16, 1, 0),
            Parent = SearchField,
        })
    end
    local List = New("ScrollingFrame", {
        BackgroundTransparency = 1,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Position = UDim2.fromOffset(4, 4 + SearchH),
        Size = UDim2.new(1, -8, 1, -8 - SearchH),
        Parent = Popup.Frame,
    })
    New("UIListLayout", { Padding = UDim.new(0, 2), Parent = List })

    local function IsSelected(Name)
        if Dropdown.Multi then
            return Dropdown.Value[Name] == true
        end
        return Dropdown.Value == Name
    end

    local function BuildItems()
        for _, Child in List:GetChildren() do
            if Child:IsA("GuiObject") then
                Child:Destroy()
            end
        end
        local Search = Searchbox and string.lower(Searchbox.Text) or ""
        local Count = 0
        for Order, Value in Dropdown.Values do
            local Name = tostring(Value)
            if Search ~= "" and not string.find(string.lower(Name), Search, 1, true) then
                continue
            end
            Count += 1
            local Selected = IsSelected(Name)
            local Item = New("TextButton", {
                Name = "Item",
                BackgroundColor3 = "AccentColor",
                BackgroundTransparency = Selected and 0.85 or 1,
                Size = UDim2.new(1, 0, 0, 26),
                LayoutOrder = Order,
                Parent = List,
            })
            Corner(Item, -3)
            local Bar = New("Frame", {
                BackgroundColor3 = "AccentColor",
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 3, 0.5, 0),
                Size = UDim2.fromOffset(3, Selected and 12 or 0),
                Parent = Item,
            })
            Pill(Bar)
            New("TextLabel", {
                Text = Name,
                TextSize = 13,
                TextTransparency = Selected and 0 or 0.3,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Position = UDim2.fromOffset(14, 0),
                Size = UDim2.new(1, -18, 1, 0),
                Parent = Item,
            })
            Item.MouseEnter:Connect(function()
                if not IsSelected(Name) then
                    Tween(Item, 0.08, { BackgroundTransparency = 0.93 })
                end
            end)
            Item.MouseLeave:Connect(function()
                if not IsSelected(Name) then
                    Tween(Item, 0.08, { BackgroundTransparency = 1 })
                end
            end)
            Item.MouseButton1Click:Connect(function()
                Dropdown:Pick(Name)
            end)
        end
        local Visible = math.min(math.max(Count, 1), Info.MaxVisibleItems)
        Popup.Size = Vector2.new(Field.AbsoluteSize.X, Visible * 28 + 8 + SearchH)
        if Popup.Open then
            Popup:Reposition()
        end
    end

    function Dropdown:Display()
        local Text
        if Dropdown.Multi then
            local Names = {}
            for _, Value in Dropdown.Values do
                if Dropdown.Value[tostring(Value)] then
                    table.insert(Names, tostring(Value))
                end
            end
            Text = #Names > 0 and table.concat(Names, ", ") or nil
        else
            Text = Dropdown.Value
        end
        ValueLabel.Text = Text or Info.Placeholder
        ValueLabel.TextTransparency = Text and 0 or 0.5
        if Title then
            Title.TextTransparency = Dropdown.Disabled and 0.55 or 0
        end
        Field.BackgroundTransparency = Dropdown.Disabled and 0.5 or 0
    end

    local function Fire()
        Dropdown:Display()
        BuildItems()
        Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
        Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
        Library:UpdateDependencyBoxes()
    end

    local function Contains(Name)
        for _, Value in Dropdown.Values do
            if tostring(Value) == Name then
                return true
            end
        end
        return false
    end

    function Dropdown:SetValue(Value)
        if Dropdown.Multi then
            local Map = {}
            if typeof(Value) == "table" then
                for Key, Flag in Value do
                    if typeof(Key) == "number" then
                        Map[tostring(Flag)] = true
                    elseif Flag then
                        Map[tostring(Key)] = true
                    end
                end
            end
            for Key in Map do
                if not Contains(Key) then
                    Map[Key] = nil
                end
            end
            Dropdown.Value = Map
        else
            if Value ~= nil then
                Value = tostring(Value)
                if not Contains(Value) then
                    Value = nil
                end
            end
            Dropdown.Value = Value
        end
        Fire()
    end

    function Dropdown:Pick(Name)
        if Dropdown.Disabled then
            return
        end
        if Dropdown.Multi then
            local Map = table.clone(Dropdown.Value)
            Map[Name] = (not Map[Name]) and true or nil
            Dropdown:SetValue(Map)
        else
            if Dropdown.Value == Name then
                if Dropdown.AllowNull then
                    Dropdown:SetValue(nil)
                end
            else
                Dropdown:SetValue(Name)
            end
            Popup:Hide()
        end
    end

    function Dropdown:SetValues(Values)
        Dropdown.Values = Values or {}
        local Invalid = false
        if Dropdown.Multi then
            for Key in Dropdown.Value do
                if not Contains(Key) then
                    Invalid = true
                end
            end
        elseif Dropdown.Value ~= nil and not Contains(Dropdown.Value) then
            Invalid = true
        end
        if Invalid then
            Dropdown:SetValue(Dropdown.Value)
        else
            Dropdown:Display()
            BuildItems()
        end
    end

    function Dropdown:GetActiveValues()
        local Active = {}
        if Dropdown.Multi then
            for _, Value in Dropdown.Values do
                if Dropdown.Value[tostring(Value)] then
                    table.insert(Active, tostring(Value))
                end
            end
        elseif Dropdown.Value ~= nil then
            table.insert(Active, Dropdown.Value)
        end
        return Active
    end

    function Dropdown:OnChanged(Func)
        Dropdown.Changed = Func
    end
    function Dropdown:SetText(Text)
        Dropdown.Text = Text
        if Title then
            Title.Text = Text
        end
    end
    function Dropdown:SetDisabled(Disabled)
        Dropdown.Disabled = Disabled and true or false
        if Dropdown.Disabled then
            Popup:Hide()
        end
        Dropdown:Display()
    end

    Popup.OnShow = function()
        Tween(Chevron, 0.2, { Rotation = 180 })
        Tween(FieldStroke, 0.12, { Color = Library.Scheme.AccentColor })
        BuildItems()
    end
    Popup.OnHide = function()
        Tween(Chevron, 0.2, { Rotation = 0 })
        Tween(FieldStroke, 0.12, { Color = Library.Scheme.OutlineColor })
    end
    Field.MouseButton1Click:Connect(function()
        if not Dropdown.Disabled then
            BuildItems()
            Popup:Toggle()
        end
    end)
    if Searchbox then
        Searchbox:GetPropertyChangedSignal("Text"):Connect(BuildItems)
    end
    Library:AddTooltip(Holder, Info.Tooltip)

    if Info.SpecialType == "Player" then
        Library:GiveSignal(Players.PlayerAdded:Connect(function()
            Dropdown:SetValues(PlayerNames(Info.ExcludeLocalPlayer))
        end))
        Library:GiveSignal(Players.PlayerRemoving:Connect(function(Leaving)
            Dropdown:SetValues(PlayerNames(Info.ExcludeLocalPlayer, Leaving))
        end))
    end

    -- Default (indice, nome, lista ou mapa)
    local Default = Info.Default
    if Dropdown.Multi then
        local Map = {}
        if typeof(Default) == "table" then
            for Key, Flag in Default do
                if typeof(Key) == "number" then
                    local Named = Dropdown.Values[Flag]
                    Map[tostring(Named ~= nil and Named or Flag)] = true
                elseif Flag then
                    Map[tostring(Key)] = true
                end
            end
        end
        for Key in Map do
            if not Contains(Key) then
                Map[Key] = nil
            end
        end
        Dropdown.Value = Map
    else
        if typeof(Default) == "number" then
            Default = Dropdown.Values[Default]
        end
        if Default ~= nil and Contains(tostring(Default)) then
            Dropdown.Value = tostring(Default)
        end
    end
    Dropdown:Display()
    BuildItems()

    Register(self, Dropdown, Idx)
    Dropdown:SetVisible(Info.Visible)
    if Idx ~= nil then
        Library.Options[Idx] = Dropdown
    end
    return Dropdown
end

--// Dependency box \\--
function Elements:AddDependencyBox()
    local Depbox = { Type = "Depbox", Tab = self.Tab, Group = self.Group, Dependencies = {} }
    local Holder = New("Frame", {
        Name = "DependencyBox",
        BackgroundTransparency = 1,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.new(1, 0, 0, 0),
        Visible = false,
        LayoutOrder = NextOrder(self),
        Parent = self.Container,
    })
    New("UIListLayout", { Padding = UDim.new(0, 8), Parent = Holder })
    Depbox.Holder, Depbox.Container = Holder, Holder
    ApplyMixin(Depbox)

    function Depbox:Update()
        local Show = true
        for _, Dependency in Depbox.Dependencies do
            local Element, Expected = Dependency[1], Dependency[2]
            local Matches
            if Element.Type == "Dropdown" and Element.Multi then
                Matches = Element.Value[Expected] == true
            else
                Matches = Element.Value == Expected
            end
            if not Matches then
                Show = false
                break
            end
        end
        Holder.Visible = Show
    end

    function Depbox:SetupDependencies(Dependencies)
        Depbox.Dependencies = Dependencies or {}
        Depbox:Update()
    end

    table.insert(Library.DependencyBoxes, Depbox)
    return Depbox
end

--// KeyPicker (addon de Toggle/Label) \\--
local function IsValidKey(Key)
    if Key == "MB3" then
        return true
    end
    local Ok, Code = pcall(function()
        return Enum.KeyCode[Key]
    end)
    return Ok and Code ~= nil
end

local function InputMatchesKey(Input, Key)
    if Key == "MB3" then
        return Input.UserInputType == Enum.UserInputType.MouseButton3
    end
    return Input.UserInputType == Enum.UserInputType.Keyboard and Input.KeyCode.Name == Key
end

function Addons:AddKeyPicker(Idx, Info)
    local Parent = self
    Info = Validate(Info, {
        Text = "Keybind",
        Default = "None",
        Mode = "Toggle",
        Modes = { "Always", "Toggle", "Hold" },
        SyncToggleState = false,
        NoUI = false,
        Callback = Noop,
        ChangedCallback = Noop,
        Changed = Noop,
        Clicked = Noop,
    })
    if typeof(Info.Default) == "EnumItem" then
        Info.Default = Info.Default.Name
    end
    if Info.Mode == "Press" then
        assert(Parent.Type == "Label", "[Aurora] KeyPicker no modo 'Press' so pode ser aplicado em Labels")
        Info.Modes = { "Press" }
        Info.SyncToggleState = false
    end
    if Info.SyncToggleState and Parent.Type == "Toggle" then
        Info.Modes = { "Toggle", "Hold" }
        if not table.find(Info.Modes, Info.Mode) then
            Info.Mode = "Toggle"
        end
    end

    local KeyPicker = {
        Type = "KeyPicker",
        Text = Info.Text,
        Value = IsValidKey(Info.Default) and Info.Default or "None",
        Mode = Info.Mode,
        Modes = Info.Modes,
        Toggled = false,
        SyncToggleState = Info.SyncToggleState,
        NoUI = Info.NoUI,
        Callback = Info.Callback,
        ChangedCallback = Info.ChangedCallback,
        Changed = Info.Changed,
        Clicked = Info.Clicked,
        Connections = {},
    }
    local Picking = false
    local Row

    local Picker = New("TextButton", {
        Name = "KeyPicker",
        BackgroundColor3 = "FieldColor",
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 20),
        Text = KeyPicker.Value,
        TextSize = 12,
        TextColor3 = "MutedColor",
        Parent = Parent.AddonsHolder,
    })
    Corner(Picker, -4)
    Stroke(Picker, "OutlineColor")
    Padding(Picker, 0, 8, 0, 8)

    -- Menu de modos
    local ModePopup = MakePopup(Picker)
    ModePopup.Size = Vector2.new(96, #KeyPicker.Modes * 26 + 8)
    New("UIListLayout", { Padding = UDim.new(0, 2), Parent = ModePopup.Frame })
    Padding(ModePopup.Frame, 4)
    local ModeButtons = {}
    local function RefreshModes()
        for Mode, Button in ModeButtons do
            Button.TextTransparency = (Mode == KeyPicker.Mode) and 0 or 0.4
            Button.BackgroundTransparency = (Mode == KeyPicker.Mode) and 0.85 or 1
        end
    end

    function KeyPicker:GetState()
        if KeyPicker.Mode == "Always" then
            return true
        end
        return KeyPicker.Toggled
    end

    function KeyPicker:GetKeyCode()
        if KeyPicker.Value == "None" then
            return nil
        elseif KeyPicker.Value == "MB3" then
            return Enum.UserInputType.MouseButton3
        end
        return Enum.KeyCode[KeyPicker.Value]
    end

    function KeyPicker:Update()
        Picker.Text = Picking and "..." or KeyPicker.Value
        if Row then
            Row.Text = string.format("[%s] %s (%s)", KeyPicker.Value, KeyPicker.Text, KeyPicker.Mode)
            Row.TextColor3 = KeyPicker:GetState() and Library.Scheme.AccentColor or Library.Scheme.MutedColor
        end
    end

    function KeyPicker:DoClick()
        local State = (KeyPicker.Mode == "Press") and true or KeyPicker:GetState()
        KeyPicker:Update()
        if KeyPicker.SyncToggleState and Parent.Type == "Toggle" then
            Parent:SetValue(KeyPicker.Toggled)
        end
        Library:SafeCallback(KeyPicker.Callback, State)
        Library:SafeCallback(KeyPicker.Clicked, State)
        if Library.ToggleKeybind == KeyPicker then
            Library:Toggle()
        end
    end

    function KeyPicker:SetValue(Data)
        local Key, Mode = Data[1], Data[2]
        if Key == nil or Key == "None" or not IsValidKey(Key) then
            Key = "None"
            KeyPicker.Toggled = false
        end
        KeyPicker.Value = Key
        if Mode and table.find(KeyPicker.Modes, Mode) then
            KeyPicker.Mode = Mode
        end
        RefreshModes()
        KeyPicker:Update()
        if Library.ToggleKeybind == KeyPicker then
            Library:UpdateFooter()
        end
        local Code = KeyPicker:GetKeyCode()
        Library:SafeCallback(KeyPicker.ChangedCallback, Code)
        Library:SafeCallback(KeyPicker.Changed, Code)
    end

    function KeyPicker:OnChanged(Func)
        KeyPicker.Changed = Func
    end
    function KeyPicker:OnClick(Func)
        KeyPicker.Clicked = Func
    end
    function KeyPicker:SetText(Text)
        KeyPicker.Text = Text
        KeyPicker:Update()
    end

    for _, Mode in KeyPicker.Modes do
        local Button = New("TextButton", {
            BackgroundColor3 = "AccentColor",
            BackgroundTransparency = 1,
            Text = Mode,
            TextSize = 13,
            Size = UDim2.new(1, 0, 0, 24),
            Parent = ModePopup.Frame,
        })
        Corner(Button, -3)
        ModeButtons[Mode] = Button
        Button.MouseButton1Click:Connect(function()
            KeyPicker.Mode = Mode
            if Mode ~= "Always" then
                KeyPicker.Toggled = false
            end
            RefreshModes()
            ModePopup:Hide()
            KeyPicker:DoClickSilent()
        end)
    end
    function KeyPicker:DoClickSilent()
        KeyPicker:Update()
        if KeyPicker.SyncToggleState and Parent.Type == "Toggle" then
            Parent:SetValue(KeyPicker.Toggled)
        end
    end
    RefreshModes()

    Picker.MouseButton1Click:Connect(function()
        if Picking or Library.IsPicking then
            return
        end
        Picking, Library.IsPicking = true, true
        Picker.Text = "..."
        local Connection
        Connection = UserInputService.InputBegan:Connect(function(Input)
            local Key
            if Input.UserInputType == Enum.UserInputType.Keyboard then
                Key = (Input.KeyCode == Enum.KeyCode.Escape) and "None" or Input.KeyCode.Name
            elseif Input.UserInputType == Enum.UserInputType.MouseButton3 then
                Key = "MB3"
            end
            if not Key then
                return
            end
            Connection:Disconnect()
            KeyPicker:SetValue({ Key, KeyPicker.Mode })
            task.defer(function()
                Picking, Library.IsPicking = false, false
                KeyPicker:Update()
            end)
        end)
    end)
    if #KeyPicker.Modes > 1 then
        Picker.MouseButton2Click:Connect(function()
            ModePopup:Toggle()
        end)
    end

    table.insert(KeyPicker.Connections, Library:GiveSignal(UserInputService.InputBegan:Connect(function(Input)
        if Library.Unloaded or Picking or Library.IsPicking or UserInputService:GetFocusedTextBox() then
            return
        end
        if KeyPicker.Mode == "Always" or KeyPicker.Value == "None" or not InputMatchesKey(Input, KeyPicker.Value) then
            return
        end
        if KeyPicker.Value == "MB3" and Library.Toggled then
            return
        end
        if KeyPicker.Mode == "Toggle" then
            KeyPicker.Toggled = not KeyPicker.Toggled
        elseif KeyPicker.Mode == "Hold" then
            KeyPicker.Toggled = true
        end
        KeyPicker:DoClick()
    end)))
    table.insert(KeyPicker.Connections, Library:GiveSignal(UserInputService.InputEnded:Connect(function(Input)
        if Library.Unloaded or Picking or KeyPicker.Mode ~= "Hold" or not KeyPicker.Toggled then
            return
        end
        if InputMatchesKey(Input, KeyPicker.Value) then
            KeyPicker.Toggled = false
            KeyPicker:DoClick()
        end
    end)))

    if not KeyPicker.NoUI then
        EnsureKeybindFrame()
        Row = New("TextLabel", {
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = function()
                return KeyPicker:GetState() and Library.Scheme.AccentColor or Library.Scheme.MutedColor
            end,
            Size = UDim2.new(1, 0, 0, 16),
            Parent = KeybindContainer,
        })
    end
    KeyPicker:Update()

    function KeyPicker:Destroy()
        for _, Connection in KeyPicker.Connections do
            Connection:Disconnect()
        end
        if Row then
            Row:Destroy()
        end
        ModePopup.Frame:Destroy()
        Picker:Destroy()
        local Index = table.find(Parent.Addons, KeyPicker)
        if Index then
            table.remove(Parent.Addons, Index)
        end
        if Idx ~= nil and Library.Options[Idx] == KeyPicker then
            Library.Options[Idx] = nil
        end
    end

    table.insert(Parent.Addons, KeyPicker)
    if Idx ~= nil then
        Library.Options[Idx] = KeyPicker
    end
    return Parent
end

--// ColorPicker (addon de Toggle/Label) \\--
function Addons:AddColorPicker(Idx, Info)
    local Parent = self
    Info = Validate(Info, { Default = Color3.new(1, 1, 1), Title = "Cor", Callback = Noop, Changed = Noop })
    local ColorPicker = {
        Type = "ColorPicker",
        Value = Info.Default,
        Title = Info.Title,
        Callback = Info.Callback,
        Changed = Info.Changed,
    }
    ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = Info.Default:ToHSV()

    local Swatch = New("TextButton", {
        Name = "ColorPicker",
        BackgroundColor3 = Info.Default,
        Size = UDim2.fromOffset(26, 18),
        Parent = Parent.AddonsHolder,
    })
    Corner(Swatch, -4)
    Stroke(Swatch, "OutlineColor")

    local Popup = MakePopup(Swatch)
    Popup.Size = Vector2.new(214, 204)
    New("TextLabel", {
        Text = Info.Title,
        FontFace = "FontBold",
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.fromOffset(10, 6),
        Size = UDim2.new(1, -20, 0, 20),
        Parent = Popup.Frame,
    })

    local SV = New("Frame", {
        BackgroundColor3 = Color3.fromHSV(ColorPicker.Hue, 1, 1),
        Position = UDim2.fromOffset(10, 32),
        Size = UDim2.fromOffset(194, 110),
        Parent = Popup.Frame,
    })
    Corner(SV, -4)
    local White = New("Frame", { BackgroundColor3 = "WhiteColor", Size = UDim2.fromScale(1, 1), Parent = SV })
    Corner(White, -4)
    New("UIGradient", { Transparency = NumberSequence.new(0, 1), Parent = White })
    local Black = New("Frame", { BackgroundColor3 = "DarkColor", Size = UDim2.fromScale(1, 1), Parent = SV })
    Corner(Black, -4)
    New("UIGradient", { Transparency = NumberSequence.new(1, 0), Rotation = 90, Parent = Black })
    local SVCursor = New("Frame", {
        BackgroundColor3 = "WhiteColor",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(10, 10),
        Parent = SV,
    })
    Pill(SVCursor)
    Stroke(SVCursor, "DarkColor", 1.5)
    local SVHit = New("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = SV })

    local HueSequence = {}
    for Step = 0, 6 do
        table.insert(HueSequence, ColorSequenceKeypoint.new(Step / 6, Color3.fromHSV(Step / 6, 1, 1)))
    end
    local HueBar = New("Frame", {
        BackgroundColor3 = "WhiteColor",
        Position = UDim2.fromOffset(10, 148),
        Size = UDim2.fromOffset(194, 12),
        Parent = Popup.Frame,
    })
    Pill(HueBar)
    New("UIGradient", { Color = ColorSequence.new(HueSequence), Parent = HueBar })
    local HueCursor = New("Frame", {
        BackgroundColor3 = "WhiteColor",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(6, 18),
        Parent = HueBar,
    })
    Corner(HueCursor, -5)
    Stroke(HueCursor, "DarkColor", 1.5)
    local HueHit = New("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = HueBar })

    local HexField = New("Frame", {
        BackgroundColor3 = "FieldColor",
        Position = UDim2.fromOffset(10, 170),
        Size = UDim2.fromOffset(194, 26),
        Parent = Popup.Frame,
    })
    Corner(HexField, -3)
    local HexBox = New("TextBox", {
        TextSize = 13,
        PlaceholderText = "#RRGGBB",
        Size = UDim2.fromScale(1, 1),
        Parent = HexField,
    })

    local function Fire(Silent)
        if Silent then
            return
        end
        Library:SafeCallback(ColorPicker.Callback, ColorPicker.Value)
        Library:SafeCallback(ColorPicker.Changed, ColorPicker.Value)
    end

    function ColorPicker:Display()
        ColorPicker.Value = Color3.fromHSV(ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib)
        Swatch.BackgroundColor3 = ColorPicker.Value
        SV.BackgroundColor3 = Color3.fromHSV(ColorPicker.Hue, 1, 1)
        SVCursor.Position = UDim2.fromScale(ColorPicker.Sat, 1 - ColorPicker.Vib)
        HueCursor.Position = UDim2.fromScale(ColorPicker.Hue, 0.5)
        HexBox.Text = "#" .. ToHex(ColorPicker.Value)
    end

    function ColorPicker:SetValue(Color, Silent)
        if typeof(Color) ~= "Color3" then
            return
        end
        ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = Color:ToHSV()
        ColorPicker:Display()
        Fire(Silent)
    end
    ColorPicker.SetValueRGB = ColorPicker.SetValue

    function ColorPicker:OnChanged(Func)
        ColorPicker.Changed = Func
    end

    BindDrag(SVHit, function(Mouse)
        local Pos, Size = SV.AbsolutePosition, SV.AbsoluteSize
        ColorPicker.Sat = math.clamp((Mouse.X - Pos.X) / math.max(Size.X, 1), 0, 1)
        ColorPicker.Vib = 1 - math.clamp((Mouse.Y - Pos.Y) / math.max(Size.Y, 1), 0, 1)
        ColorPicker:Display()
        Fire(false)
    end)
    BindDrag(HueHit, function(Mouse)
        local Pos, Size = HueBar.AbsolutePosition, HueBar.AbsoluteSize
        ColorPicker.Hue = math.clamp((Mouse.X - Pos.X) / math.max(Size.X, 1), 0, 1)
        ColorPicker:Display()
        Fire(false)
    end)
    HexBox.FocusLost:Connect(function()
        local Color = FromHex(HexBox.Text)
        if Color then
            ColorPicker:SetValue(Color)
        else
            ColorPicker:Display()
        end
    end)
    Swatch.MouseButton1Click:Connect(function()
        Popup:Toggle()
    end)

    ColorPicker:Display()
    if Parent.Addons then
        table.insert(Parent.Addons, ColorPicker)
    end
    if Idx ~= nil then
        Library.Options[Idx] = ColorPicker
    end
    return Parent
end

--// Groupbox / Tabbox \\--
local function CreateGroupbox(Tab, Column, Name, Icon)
    local Groupbox = { Type = "Groupbox", Tab = Tab, Name = Name, Elements = {} }
    Groupbox.Group = Groupbox

    local BoxHolder = New("Frame", {
        Name = Name,
        BackgroundColor3 = "MainColor",
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.new(1, 0, 0, 0),
        LayoutOrder = #Tab.Groupboxes + 1,
        Parent = Column,
    })
    Corner(BoxHolder, 2)
    Stroke(BoxHolder, "OutlineColor")
    New("UIListLayout", { Parent = BoxHolder })

    local Header = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 38), LayoutOrder = 1, Parent = BoxHolder })
    local Mark = New("Frame", {
        BackgroundColor3 = "WhiteColor",
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 12, 0.5, 0),
        Size = UDim2.fromOffset(3, 16),
        Parent = Header,
    })
    Pill(Mark)
    AccentGradient(Mark, 90)
    local TitleX = 24
    if Icon then
        MakeIcon(Header, Icon, 16, UDim2.new(0, 22, 0.5, 0))
        TitleX = 44
    end
    New("TextLabel", {
        Text = Name,
        FontFace = "FontBold",
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.fromOffset(TitleX, 0),
        Size = UDim2.new(1, -(TitleX + 8), 1, 0),
        Parent = Header,
    })
    New("Frame", {
        BackgroundColor3 = "OutlineColor",
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, 0),
        Size = UDim2.new(1, -24, 0, 1),
        Parent = Header,
    })

    local Container = New("Frame", {
        BackgroundTransparency = 1,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.new(1, 0, 0, 0),
        LayoutOrder = 2,
        Parent = BoxHolder,
    })
    New("UIListLayout", { Padding = UDim.new(0, 8), Parent = Container })
    Padding(Container, 10, 12, 12, 12)

    Groupbox.Holder, Groupbox.Container = BoxHolder, Container
    ApplyMixin(Groupbox)
    table.insert(Tab.Groupboxes, Groupbox)
    return Groupbox
end

local function CreateTabbox(Tab, Column)
    local Tabbox = { Type = "Tabbox", Tabs = {}, ActiveTab = nil }
    local BoxHolder = New("Frame", {
        Name = "Tabbox",
        BackgroundColor3 = "MainColor",
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.new(1, 0, 0, 0),
        LayoutOrder = #Tab.Groupboxes + #Tab.Tabboxes + 1,
        Parent = Column,
    })
    Corner(BoxHolder, 2)
    Stroke(BoxHolder, "OutlineColor")
    New("UIListLayout", { Parent = BoxHolder })

    local Header = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 38), LayoutOrder = 1, Parent = BoxHolder })
    New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Parent = Header })
    New("Frame", {
        BackgroundColor3 = "OutlineColor",
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, 0),
        Size = UDim2.new(1, -24, 0, 1),
        Parent = Header,
    })
    local Content = New("Frame", {
        BackgroundTransparency = 1,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.new(1, 0, 0, 0),
        LayoutOrder = 2,
        Parent = BoxHolder,
    })
    Tabbox.Holder = BoxHolder
    table.insert(Tab.Tabboxes, Tabbox)

    function Tabbox:AddTab(Name)
        local SubTab = { Type = "TabboxTab", Tab = Tab, Group = nil, Name = Name }
        local Container = New("Frame", {
            BackgroundTransparency = 1,
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.new(1, 0, 0, 0),
            Visible = false,
            Parent = Content,
        })
        New("UIListLayout", { Padding = UDim.new(0, 8), Parent = Container })
        Padding(Container, 10, 12, 12, 12)

        local Button = New("TextButton", {
            Text = Name,
            FontFace = "FontBold",
            TextSize = 13,
            TextTransparency = 0.45,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Parent = Header,
        })
        local Underline = New("Frame", {
            BackgroundColor3 = "WhiteColor",
            AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.new(0.5, 0, 1, 0),
            Size = UDim2.new(0, 0, 0, 2),
            Parent = Button,
        })
        Pill(Underline)
        AccentGradient(Underline, 0)

        SubTab.Container, SubTab.Holder = Container, Container
        ApplyMixin(SubTab)

        function SubTab:Show()
            if Tabbox.ActiveTab == SubTab then
                return
            end
            Library:ClosePopup()
            if Tabbox.ActiveTab then
                Tabbox.ActiveTab:Hide()
            end
            Tabbox.ActiveTab = SubTab
            Container.Visible = true
            Tween(Button, 0.15, { TextTransparency = 0 })
            Tween(Underline, 0.2, { Size = UDim2.new(0.6, 0, 0, 2) }, Enum.EasingStyle.Quint)
        end
        function SubTab:Hide()
            Container.Visible = false
            Tween(Button, 0.15, { TextTransparency = 0.45 })
            Tween(Underline, 0.15, { Size = UDim2.new(0, 0, 0, 2) })
        end
        Button.MouseButton1Click:Connect(function()
            SubTab:Show()
        end)

        table.insert(Tabbox.Tabs, SubTab)
        for _, Other in Tabbox.Tabs do
            Other.TabButton = Other.TabButton
        end
        local Count = #Tabbox.Tabs
        for _, Child in Header:GetChildren() do
            if Child:IsA("TextButton") then
                Child.Size = UDim2.new(1 / Count, 0, 1, 0)
            end
        end
        SubTab.TabButton = Button
        if Count == 1 then
            SubTab:Show()
        end
        return SubTab
    end

    return Tabbox
end

--// Janela \\--
function Library:CreateWindow(Info)
    assert(not Library.Window, "[Aurora] ja existe uma janela criada")
    Info = Validate(Info, {
        Title = "Aurora",
        Subtitle = "",
        Footer = "",
        Icon = nil,
        Size = UDim2.fromOffset(700, 500),
        Position = nil,
        Center = true,
        AutoShow = true,
        Resizable = true,
        SidebarWidth = 170,
        ShowSearch = true,
        ToggleKeybind = Library.ToggleKeybind,
        UnlockMouseWhileOpen = true,
        NotifySide = "Right",
        CornerRadius = 8,
        MinSize = Vector2.new(560, 380),
        ShowMobileButton = true,
    })
    Library.CornerRadius = Info.CornerRadius
    Library.ToggleKeybind = Info.ToggleKeybind
    Library.UnlockMouseWhileOpen = Info.UnlockMouseWhileOpen
    Library:SetNotifySide(Info.NotifySide)

    local Width, Height = Info.Size.X.Offset, Info.Size.Y.Offset
    local StartPos = Info.Position or UDim2.fromOffset(60, 60)
    if Info.Center then
        StartPos = UDim2.new(0.5, -Width / 2, 0.5, -Height / 2)
    end

    local Main = New("Frame", {
        Name = "Main",
        BackgroundColor3 = "BackgroundColor",
        Size = Info.Size,
        Position = StartPos,
        Visible = false,
        Parent = ScreenGui,
    })
    Corner(Main, 4)
    Stroke(Main, "OutlineColor")
    New("UIGradient", {
        Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(218, 218, 228)),
        Rotation = 90,
        Parent = Main,
    })

    local Window = {
        Main = Main,
        RestPos = StartPos,
        Tabs = Library.Tabs,
        Info = Info,
    }
    Library.Window = Window

    --// Topbar
    local Topbar = New("Frame", { Name = "Topbar", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52), Parent = Main })
    local Logo = New("Frame", {
        BackgroundColor3 = "WhiteColor",
        Position = UDim2.fromOffset(14, 11),
        Size = UDim2.fromOffset(30, 30),
        Parent = Topbar,
    })
    Corner(Logo, 0)
    AccentGradient(Logo, 45)
    if Info.Icon then
        local Image = MakeIcon(Logo, Info.Icon, 20, UDim2.new(0.5, -10, 0.5, 0))
        if Image then
            Image.ImageColor3 = "WhiteColor"
        end
    else
        New("TextLabel", {
            Text = string.upper(string.sub(Info.Title, 1, 1)),
            FontFace = "FontBold",
            TextSize = 16,
            TextColor3 = "WhiteColor",
            Size = UDim2.fromScale(1, 1),
            Parent = Logo,
        })
    end

    local HasSubtitle = Info.Subtitle ~= ""
    New("TextLabel", {
        Text = Info.Title,
        FontFace = "FontBold",
        TextSize = 16,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.fromOffset(54, HasSubtitle and 8 or 0),
        Size = UDim2.new(0.5, -60, 0, HasSubtitle and 20 or 52),
        Parent = Topbar,
    })
    if HasSubtitle then
        New("TextLabel", {
            Text = Info.Subtitle,
            TextSize = 12,
            TextColor3 = "MutedColor",
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Position = UDim2.fromOffset(54, 27),
            Size = UDim2.new(0.5, -60, 0, 16),
            Parent = Topbar,
        })
    end

    local Close = New("TextButton", {
        BackgroundColor3 = "FieldColor",
        Text = "×",
        TextSize = 22,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -14, 0.5, 0),
        Size = UDim2.fromOffset(28, 28),
        Parent = Topbar,
    })
    Corner(Close, -2)
    Close.MouseEnter:Connect(function()
        Tween(Close, 0.12, { BackgroundColor3 = Library.Scheme.RedColor })
    end)
    Close.MouseLeave:Connect(function()
        Tween(Close, 0.12, { BackgroundColor3 = Library.Scheme.FieldColor })
    end)
    Close.MouseButton1Click:Connect(function()
        Library:Toggle(false)
    end)

    if Info.ShowSearch then
        local SearchField = New("Frame", {
            BackgroundColor3 = "FieldColor",
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -52, 0.5, 0),
            Size = UDim2.fromOffset(180, 28),
            Parent = Topbar,
        })
        Corner(SearchField, -2)
        local SearchStroke = Stroke(SearchField, "OutlineColor")
        local SearchBox = New("TextBox", {
            PlaceholderText = "Pesquisar...",
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(10, 0),
            Size = UDim2.new(1, -20, 1, 0),
            Parent = SearchField,
        })
        SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
            Library:UpdateSearch(SearchBox.Text)
        end)
        SearchBox.Focused:Connect(function()
            Tween(SearchStroke, 0.12, { Color = Library.Scheme.AccentColor })
        end)
        SearchBox.FocusLost:Connect(function()
            Tween(SearchStroke, 0.12, { Color = Library.Scheme.OutlineColor })
        end)
        Window.SearchBox = SearchBox
    end

    local Line = New("Frame", {
        BackgroundColor3 = "WhiteColor",
        Position = UDim2.fromOffset(14, 52),
        Size = UDim2.new(1, -28, 0, 1),
        Parent = Main,
    })
    AccentGradient(Line, 0, NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.1),
        NumberSequenceKeypoint.new(0.6, 0.65),
        NumberSequenceKeypoint.new(1, 1),
    }))

    MakeDraggable(Topbar, Main, function()
        Window.RestPos = Main.Position
    end)

    --// Corpo
    local Body = New("Frame", {
        Name = "Body",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 60),
        Size = UDim2.new(1, 0, 1, -60 - 34),
        Parent = Main,
    })
    local Sidebar = New("Frame", {
        BackgroundColor3 = "MainColor",
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(0, Info.SidebarWidth, 1, 0),
        Parent = Body,
    })
    Corner(Sidebar, 2)
    Stroke(Sidebar, "OutlineColor")
    local TabList = New("ScrollingFrame", {
        BackgroundTransparency = 1,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 0,
        Size = UDim2.fromScale(1, 1),
        Parent = Sidebar,
    })
    New("UIListLayout", { Padding = UDim.new(0, 4), Parent = TabList })
    Padding(TabList, 8)

    local Content = New("Frame", {
        Name = "Content",
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        Position = UDim2.fromOffset(Info.SidebarWidth + 24, 0),
        Size = UDim2.new(1, -(Info.SidebarWidth + 36), 1, 0),
        Parent = Body,
    })
    Window.TabList, Window.Content = TabList, Content

    --// Rodape
    local Footer = New("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.fromScale(0, 1),
        Size = UDim2.new(1, 0, 0, 30),
        Parent = Main,
    })
    New("TextLabel", {
        Text = Info.Footer,
        TextSize = 12,
        TextColor3 = "MutedColor",
        TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.fromOffset(16, 0),
        Size = UDim2.new(0.5, -16, 1, 0),
        Parent = Footer,
    })
    Window.FooterHint = New("TextLabel", {
        TextSize = 12,
        TextColor3 = "MutedColor",
        TextXAlignment = Enum.TextXAlignment.Right,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -34, 0, 0),
        Size = UDim2.new(0.5, -34, 1, 0),
        Parent = Footer,
    })
    Library:UpdateFooter()

    if Info.Resizable then
        local Grip = New("TextButton", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(1, 1),
            Position = UDim2.new(1, -4, 1, -4),
            Size = UDim2.fromOffset(18, 18),
            Parent = Main,
        })
        for _, Dot in { { 12, 12 }, { 7, 12 }, { 12, 7 } } do
            local Piece = New("Frame", {
                BackgroundColor3 = "MutedColor",
                Position = UDim2.fromOffset(Dot[1], Dot[2]),
                Size = UDim2.fromOffset(2, 2),
                Parent = Grip,
            })
            Pill(Piece)
        end
        local StartSize, StartMouse = Vector2.zero, Vector2.zero
        BindDrag(Grip, function(Mouse)
            local Camera = Workspace.CurrentCamera
            local Viewport = Camera and Camera.ViewportSize or Vector2.new(1920, 1080)
            local Delta = Mouse - StartMouse
            Main.Size = UDim2.fromOffset(
                math.clamp(StartSize.X + Delta.X, Info.MinSize.X, math.max(Info.MinSize.X, Viewport.X - 20)),
                math.clamp(StartSize.Y + Delta.Y, Info.MinSize.Y, math.max(Info.MinSize.Y, Viewport.Y - 20))
            )
        end, function()
            StartSize, StartMouse = Main.AbsoluteSize, MouseLocation()
        end)
    end

    --// Botao para celular
    if Info.ShowMobileButton and UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
        local Mobile = New("TextButton", {
            BackgroundColor3 = "AccentColor",
            Text = "UI",
            FontFace = "FontBold",
            TextColor3 = "WhiteColor",
            Position = UDim2.fromOffset(16, 16),
            Size = UDim2.fromOffset(44, 44),
            ZIndex = 30,
            Parent = ScreenGui,
        })
        Pill(Mobile)
        Mobile.MouseButton1Click:Connect(function()
            Library:Toggle()
        end)
    end

    --// Abas
    function Window:AddTab(Name, Icon, Description)
        local Tab = { Type = "Tab", Name = Name, Elements = {}, Groupboxes = {}, Tabboxes = {} }

        local Button = New("TextButton", {
            Name = Name,
            BackgroundColor3 = "AccentColor",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 36),
            LayoutOrder = #Library.Tabs + 1,
            Parent = TabList,
        })
        Corner(Button, -1)
        local Indicator = New("Frame", {
            BackgroundColor3 = "WhiteColor",
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.fromOffset(3, 0),
            Parent = Button,
        })
        Pill(Indicator)
        AccentGradient(Indicator, 90)
        local IconImage = MakeIcon(Button, Icon, 18, UDim2.new(0, 14, 0.5, 0))
        if IconImage then
            IconImage.ImageTransparency = 0.4
        end
        local TextX = IconImage and 40 or 16
        local Label = New("TextLabel", {
            Text = Name,
            TextTransparency = 0.4,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Position = UDim2.fromOffset(TextX, 0),
            Size = UDim2.new(1, -(TextX + 6), 1, 0),
            Parent = Button,
        })
        Library:AddTooltip(Button, Description)

        local Page = New("ScrollingFrame", {
            Name = Name,
            BackgroundTransparency = 1,
            CanvasSize = UDim2.new(),
            Visible = false,
            Size = UDim2.fromScale(1, 1),
            Parent = Content,
        })
        Padding(Page, 0, 8, 4, 0)
        Tab.Left = New("Frame", {
            BackgroundTransparency = 1,
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.new(0.5, -6, 0, 0),
            Parent = Page,
        })
        New("UIListLayout", { Padding = UDim.new(0, 12), Parent = Tab.Left })
        Tab.Right = New("Frame", {
            BackgroundTransparency = 1,
            AutomaticSize = Enum.AutomaticSize.Y,
            Position = UDim2.new(0.5, 6, 0, 0),
            Size = UDim2.new(0.5, -6, 0, 0),
            Parent = Page,
        })
        New("UIListLayout", { Padding = UDim.new(0, 12), Parent = Tab.Right })

        local function UpdateCanvas()
            Page.CanvasSize = UDim2.fromOffset(0, math.max(Tab.Left.AbsoluteSize.Y, Tab.Right.AbsoluteSize.Y) + 8)
        end
        Tab.Left:GetPropertyChangedSignal("AbsoluteSize"):Connect(UpdateCanvas)
        Tab.Right:GetPropertyChangedSignal("AbsoluteSize"):Connect(UpdateCanvas)

        Tab.Button, Tab.Page = Button, Page

        function Tab:Show()
            if Library.ActiveTab == Tab then
                return
            end
            Library:ClosePopup()
            if Library.ActiveTab then
                Library.ActiveTab:Hide()
            end
            Library.ActiveTab = Tab
            Page.Position = UDim2.fromOffset(0, 12)
            Page.Visible = true
            Tween(Page, 0.22, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quint)
            Tween(Button, 0.15, { BackgroundTransparency = 0.84 })
            Tween(Label, 0.15, { TextTransparency = 0 })
            Tween(Indicator, 0.2, { Size = UDim2.fromOffset(3, 18) }, Enum.EasingStyle.Quint)
            if IconImage then
                Tween(IconImage, 0.15, { ImageTransparency = 0 })
            end
        end

        function Tab:Hide()
            Page.Visible = false
            Tween(Button, 0.15, { BackgroundTransparency = 1 })
            Tween(Label, 0.15, { TextTransparency = 0.4 })
            Tween(Indicator, 0.15, { Size = UDim2.fromOffset(3, 0) })
            if IconImage then
                Tween(IconImage, 0.15, { ImageTransparency = 0.4 })
            end
        end

        Button.MouseButton1Click:Connect(function()
            Tab:Show()
        end)
        Button.MouseEnter:Connect(function()
            if Library.ActiveTab ~= Tab then
                Tween(Button, 0.1, { BackgroundTransparency = 0.93 })
            end
        end)
        Button.MouseLeave:Connect(function()
            if Library.ActiveTab ~= Tab then
                Tween(Button, 0.1, { BackgroundTransparency = 1 })
            end
        end)

        function Tab:AddLeftGroupbox(BoxName, BoxIcon)
            return CreateGroupbox(Tab, Tab.Left, BoxName, BoxIcon)
        end
        function Tab:AddRightGroupbox(BoxName, BoxIcon)
            return CreateGroupbox(Tab, Tab.Right, BoxName, BoxIcon)
        end
        function Tab:AddGroupbox(BoxInfo)
            BoxInfo = Validate(BoxInfo, { Name = "Groupbox", Side = 1, Icon = nil })
            local Right = BoxInfo.Side == 2 or string.lower(tostring(BoxInfo.Side)) == "right"
            return CreateGroupbox(Tab, Right and Tab.Right or Tab.Left, BoxInfo.Name, BoxInfo.Icon)
        end
        function Tab:AddLeftTabbox()
            return CreateTabbox(Tab, Tab.Left)
        end
        function Tab:AddRightTabbox()
            return CreateTabbox(Tab, Tab.Right)
        end

        table.insert(Library.Tabs, Tab)
        if #Library.Tabs == 1 then
            Tab:Show()
        end
        return Tab
    end

    function Window:SelectTab(Name)
        for _, Tab in Library.Tabs do
            if Tab.Name == Name then
                Tab:Show()
                return true
            end
        end
        return false
    end

    function Window:SetTitle(Text)
        Info.Title = Text
    end

    if Info.AutoShow then
        Library:Toggle(true)
    end
    return Window
end

--// Configs (salvar/carregar valores) \\--
Library.Config = { Folder = "Aurora/configs" }

local function CanUseFiles()
    return typeof(writefile) == "function"
        and typeof(readfile) == "function"
        and typeof(isfile) == "function"
        and typeof(makefolder) == "function"
        and typeof(isfolder) == "function"
end

local function EnsureFolder(Path)
    local Built = ""
    for Part in string.gmatch(Path, "[^/]+") do
        Built = (Built == "") and Part or (Built .. "/" .. Part)
        if not isfolder(Built) then
            makefolder(Built)
        end
    end
end

function Library.Config:Serialize()
    local Data = {}
    local function Add(Idx, Element)
        local Key = tostring(Idx)
        if string.sub(Key, 1, 7) == "Aurora_" then
            return
        end
        if Element.Type == "Toggle" or Element.Type == "Slider" or Element.Type == "Input" or Element.Type == "Dropdown" then
            Data[Key] = { Type = Element.Type, Value = Element.Value }
        elseif Element.Type == "ColorPicker" then
            Data[Key] = { Type = "ColorPicker", Value = ToHex(Element.Value) }
        elseif Element.Type == "KeyPicker" then
            Data[Key] = { Type = "KeyPicker", Value = { Element.Value, Element.Mode } }
        end
    end
    for Idx, Element in Library.Toggles do
        Add(Idx, Element)
    end
    for Idx, Element in Library.Options do
        Add(Idx, Element)
    end
    return Data
end

function Library.Config:Save(Name)
    if not CanUseFiles() then
        return false, "executor sem funcoes de arquivo (writefile/readfile/isfile/makefolder/isfolder)"
    end
    Name = Trim(tostring(Name or ""))
    if Name == "" or Name:find("[^%w%-%_ ]") then
        return false, "nome invalido (use letras, numeros, espaco, - e _)"
    end
    local Ok, Err = pcall(function()
        EnsureFolder(Library.Config.Folder)
        writefile(Library.Config.Folder .. "/" .. Name .. ".json", HttpService:JSONEncode(Library.Config:Serialize()))
    end)
    return Ok, Err
end

function Library.Config:Load(Name)
    if not CanUseFiles() then
        return false, "executor sem funcoes de arquivo"
    end
    local Path = Library.Config.Folder .. "/" .. tostring(Name) .. ".json"
    if not isfile(Path) then
        return false, "arquivo nao encontrado"
    end
    local Ok, Data = pcall(function()
        return HttpService:JSONDecode(readfile(Path))
    end)
    if not Ok or typeof(Data) ~= "table" then
        return false, "JSON invalido"
    end
    for Key, Entry in Data do
        local Element = Library.Toggles[Key] or Library.Options[Key]
        if Element and Element.Type == Entry.Type then
            pcall(function()
                if Entry.Type == "ColorPicker" then
                    local Color = FromHex(Entry.Value)
                    if Color then
                        Element:SetValue(Color)
                    end
                else
                    Element:SetValue(Entry.Value)
                end
            end)
        end
    end
    return true
end

function Library.Config:List()
    if not CanUseFiles() or typeof(listfiles) ~= "function" or not isfolder(Library.Config.Folder) then
        return {}
    end
    local Names = {}
    local Ok, Files = pcall(listfiles, Library.Config.Folder)
    if Ok then
        for _, File in Files do
            local Name = tostring(File):match("([^/\\]+)%.json$")
            if Name then
                table.insert(Names, Name)
            end
        end
    end
    table.sort(Names)
    return Names
end

function Library.Config:Delete(Name)
    if typeof(delfile) ~= "function" then
        return false, "executor sem delfile"
    end
    local Path = Library.Config.Folder .. "/" .. tostring(Name) .. ".json"
    if not (CanUseFiles() and isfile(Path)) then
        return false, "arquivo nao encontrado"
    end
    return pcall(delfile, Path)
end

--// Groupboxes prontos: Tema e Config \\--
function Library:BuildThemeGroupbox(Tab, Side)
    local Box = (Side == "Left") and Tab:AddLeftGroupbox("Tema") or Tab:AddRightGroupbox("Tema")
    local Names = {}
    for Name in Library.Themes do
        table.insert(Names, Name)
    end
    table.sort(Names)

    Box:AddDropdown("Aurora_Theme", {
        Text = "Preset",
        Values = Names,
        Default = Library.ThemeName,
        Callback = function(Value)
            if Value then
                Library:SetTheme(Value)
            end
        end,
    })
    Box:AddLabel("Cor principal"):AddColorPicker("Aurora_Accent", {
        Default = Library.Scheme.AccentColor,
        Title = "Cor principal",
        Callback = function(Color)
            Library:SetAccent(Color)
        end,
    })
    Box:AddLabel("Cor secundaria"):AddColorPicker("Aurora_AccentAlt", {
        Default = Library.Scheme.AccentAltColor,
        Title = "Cor secundaria",
        Callback = function(Color)
            Library:SetAccent(nil, Color)
        end,
    })
    Box:AddToggle("Aurora_KeybindList", {
        Text = "Mostrar lista de keybinds",
        Default = false,
        Callback = function(Value)
            Library:SetKeybindListVisible(Value)
        end,
    })
    Box:AddLabel("Tecla do menu"):AddKeyPicker("Aurora_MenuKey", {
        Default = Library:GetToggleKeyName(),
        Mode = "Press",
        NoUI = true,
        Text = "Menu",
    })
    Library:SetToggleKey(Library.Options.Aurora_MenuKey)
    return Box
end

function Library:BuildConfigGroupbox(Tab, Side)
    local Box = (Side == "Left") and Tab:AddLeftGroupbox("Configuracoes") or Tab:AddRightGroupbox("Configuracoes")
    local Options = Library.Options

    Box:AddInput("Aurora_ConfigName", { Text = "Nome da config", Placeholder = "minha-config" })
    Box:AddDropdown("Aurora_ConfigList", { Text = "Configs salvas", Values = Library.Config:List(), AllowNull = true })

    local function Refresh()
        Options.Aurora_ConfigList:SetValues(Library.Config:List())
    end

    Box:AddButton({
        Text = "Salvar",
        Func = function()
            local Name = Options.Aurora_ConfigName.Value
            if Name == "" then
                Name = Options.Aurora_ConfigList.Value or ""
            end
            local Ok, Err = Library.Config:Save(Name)
            Library:Notify({
                Title = Ok and "Config salva" or "Falha ao salvar",
                Description = Ok and Name or tostring(Err),
                Type = Ok and "Success" or "Error",
            })
            Refresh()
        end,
    }):AddButton({
        Text = "Carregar",
        Func = function()
            local Name = Options.Aurora_ConfigList.Value or Options.Aurora_ConfigName.Value
            local Ok, Err = Library.Config:Load(Name)
            Library:Notify({
                Title = Ok and "Config carregada" or "Falha ao carregar",
                Description = Ok and tostring(Name) or tostring(Err),
                Type = Ok and "Success" or "Error",
            })
        end,
    })
    Box:AddButton({
        Text = "Apagar selecionada",
        DoubleClick = true,
        Func = function()
            local Name = Options.Aurora_ConfigList.Value
            if Name then
                local Ok, Err = Library.Config:Delete(Name)
                Library:Notify({
                    Title = Ok and "Config apagada" or "Falha ao apagar",
                    Description = Ok and Name or tostring(Err),
                    Type = Ok and "Success" or "Error",
                })
                Options.Aurora_ConfigList:SetValue(nil)
                Refresh()
            end
        end,
    }):AddButton({ Text = "Atualizar lista", Func = Refresh })
    return Box
end

--// Descarregar \\--
function Library:Unload()
    if Library.Unloaded then
        return
    end
    Library.Unloaded = true
    for _, Callback in Library.UnloadSignals do
        pcall(Callback)
    end
    for _, Connection in Library.Signals do
        pcall(function()
            Connection:Disconnect()
        end)
    end
    ModalElement.Modal = false
    Library.Toggled = false
    if ScreenGui then
        ScreenGui:Destroy()
    end
    if Env.AuroraUI == Library then
        Env.AuroraUI = nil
    end
end

Env.AuroraUI = Library
return Library
