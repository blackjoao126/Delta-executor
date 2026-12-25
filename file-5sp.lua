--[[════════════════════════════════════════════════════════════════════
  ENTRENCHED • VENICE SUITE  v1.9
  Place: 3678761576

  • Time detectado por Team / TeamColor / atributos / valores do personagem
  • Aimbot e ESP só em INIMIGO (aliado vermelho→verde, filtro opcional)
  • ESP: inimigo VERMELHO, aliado VERDE
  • Munição infinita (experimental, com leitura do que foi encontrado)
  • Controle: D-pad navega item por item, A ativa, L1/R1 ajusta
════════════════════════════════════════════════════════════════════]]

if not game:IsLoaded() then game.Loaded:Wait() end

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local UIS          = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local GuiService   = game:GetService("GuiService")
local CAS          = game:GetService("ContextActionService")
local Lighting     = game:GetService("Lighting")
local VIM          = game:GetService("VirtualInputManager")
local VirtualUser  = game:GetService("VirtualUser")
local HttpService  = game:GetService("HttpService")

local lp, camera = Players.LocalPlayer, workspace.CurrentCamera

local S = {
  Aimbot = false, SilentAim = false, AutoFire = false,
  FOV = 160, Smooth = 0.22, Prediction = 0.12,
  TeamCheck = true, StrictEnemies = false, InvertTeam = false,
  WallCheck = true, HitboxAim = true, HoldToAim = false,
  TargetMode = "Nearest", LockMode = "Hold", LockDist = 300, LockCone = 180,
  AutoSwitch = true, LockHeld = false,
  ESP = false, ESPName = true, ESPHealth = true, ESPDist = true, ESPGlow = false,
  ESPTeamColor = false, ESPShowAllies = false, ESPMaxDist = 600,
  InfiniteAmmo = false, NoReload = false,
  Fullbright = false, FOVZoom = 70,
  Speed = 22, Jump = 60, Fly = false, FlySpeed = 55, Noclip = false,
  Hitbox = false, Spin = false, AntiAFK = true,
  Mode = "touch", ShowLegend = true, MenuOpen = false, Aiming = false,
}
local BASE = { Speed = 16, Jump = 50, FOVZoom = 70 }
local focusedSlider, focusIdx = nil, 0
local refPoint = Vector2.new(camera.ViewportSize.X/2, camera.ViewportSize.Y/2)
local lockedPart, lockedChar, lockGlow

local function mk(c, p, par)
  local o = Instance.new(c)
  for k, v in pairs(p or {}) do o[k] = v end
  if par then o.Parent = par end
  return o
end
local function tween(o, t, p) TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad), p):Play() end
local function corner(o, r) return mk("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o) end
local function stroke(o, c, w) return mk("UIStroke", { Color = c or Color3.fromRGB(70,70,80), Thickness = w or 1 }, o) end
local function hum() local c = lp.Character; return c and c:FindFirstChildOfClass("Humanoid") end
local function alive() local h = hum(); return h and h.Health > 0 end

local nHold
local function notify(txt)
  if nHold then nHold:Destroy() end
  local f = mk("Frame", { Size = UDim2.fromOffset(0,32), Position = UDim2.new(0.5,0,0,64), AnchorPoint = Vector2.new(0.5,0),
    BackgroundColor3 = Color3.fromRGB(18,18,22), BackgroundTransparency = 0.08, BorderSizePixel = 0, ZIndex = 5000 }, gui)
  corner(f, 8); stroke(f, Color3.fromRGB(90,140,255))
  local t = mk("TextLabel", { Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Font = Enum.Font.GothamMedium,
    TextSize = 12, TextColor3 = Color3.fromRGB(235,235,240), Text = txt, ZIndex = 5001 }, f)
  tween(f, 0.18, { Size = UDim2.fromOffset(t.TextBounds.X + 30, 32) })
  nHold = f
  task.delay(2, function()
    if f.Parent then tween(f, 0.2, { BackgroundTransparency = 1 }); tween(t, 0.2, { TextTransparency = 1 }); task.wait(0.25); f:Destroy() end
  end)
end

local gui = mk("ScreenGui", { Name = "VeniceSuite", ResetOnSpawn = false, IgnoreGuiInset = true,
  DisplayOrder = 999999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
local okHui, hui = pcall(function() return gethui and gethui() or nil end)
gui.Parent = (okHui and hui) or lp:WaitForChild("PlayerGui")

local ACCENT = Color3.fromRGB(88,140,255)
local LOCKC  = Color3.fromRGB(255,150,60)
local RED, GREEN = Color3.fromRGB(255,70,70), Color3.fromRGB(90,240,120)
local BG, BG2 = Color3.fromRGB(14,14,18), Color3.fromRGB(22,22,28)
local TXT, DIM = Color3.fromRGB(232,232,238), Color3.fromRGB(150,150,162)

local espLayer = mk("Frame", { Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, ZIndex = 1 }, gui)

--══════ TIME ══════
local function teamKey(plr)
  if plr.Team then return "t:" .. plr.Team.Name end
  if plr.TeamColor then return "c:" .. tostring(plr.TeamColor) end
  local char = plr.Character
  if char then
    local attr = char:GetAttribute("Team")
    if attr then return "a:" .. tostring(attr) end
    for _, n in ipairs({"Team","TeamName","TeamId","Faction","Side"}) do
      local o = char:FindFirstChild(n)
      if o and (o:IsA("StringValue") or o:IsA("NumberValue") or o:IsA("IntValue") or o:IsA("BoolValue")) then
        return "v:" .. tostring(o.Value)
      end
    end
  end
  return nil
end

local function isAlly(plr)
  if not S.TeamCheck then return false end
  local a, b = teamKey(lp), teamKey(plr)
  if not a or not b then return S.StrictEnemies end
  local same = (a == b)
  if S.InvertTeam then same = not same end
  return same
end

local function isEnemy(plr) return plr ~= lp and not isAlly(plr) end

--══════ LEGENDA ══════
local legend = mk("Frame", { AnchorPoint = Vector2.new(0,1), Position = UDim2.new(0,10,1,-10),
  Size = UDim2.fromOffset(300,0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = BG,
  BackgroundTransparency = 0.25, BorderSizePixel = 0, Visible = false, ZIndex = 40 }, gui)
corner(legend, 8); stroke(legend, Color3.fromRGB(60,60,72))
mk("UIPadding", { PaddingTop = UDim.new(0,6), PaddingBottom = UDim.new(0,6), PaddingLeft = UDim.new(0,8), PaddingRight = UDim.new(0,8) }, legend)
local legendTitle = mk("TextLabel", { Size = UDim2.new(1,0,0,12), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
  TextSize = 9, TextColor3 = ACCENT, TextXAlignment = Enum.TextXAlignment.Left, Text = "CONTROLES" }, legend)
local legendGrid = mk("Frame", { Size = UDim2.new(1,0,0,0), AutomaticSize = Enum.AutomaticSize.Y,
  BackgroundTransparency = 1, Position = UDim2.fromOffset(0,14) }, legend)
mk("UIGridLayout", { CellSize = UDim2.fromOffset(142,12), CellPadding = UDim2.fromOffset(4,2) }, legendGrid)

local LEGENDS = {
  gamepad = {
    {"R2", "TRAVAR mais próximo"}, {"L2", "mira livre"}, {"Y", "menu"}, {"X", "aimbot"},
    {"D-pad", "navegar item"}, {"A", "ativar"}, {"B", "fechar"}, {"L1/R1", "ajustar"},
    {"L3", "fly"}, {"R3", "ESP"}, {"Select", "PANIC"}, {"Start", "legenda"},
  },
  touch = { {"TRAVAR", "segurar = gruda"}, {"MIRAR", "mira livre"}, {"≡", "menu"}, {"?", "legenda"} },
  kbm = { {"Botão dir.", "TRAVAR"}, {"RightShift", "menu"}, {"Z", "aimbot"}, {"X", "silent"},
    {"C", "ESP"}, {"V", "fly"}, {"G", "hitbox"}, {"F", "luz"}, {"H", "PANIC"} },
}
local function buildLegend(mode)
  for _, c in ipairs(legendGrid:GetChildren()) do if c:IsA("TextLabel") then c:Destroy() end end
  legendTitle.Text = "CONTROLES • " .. mode:upper()
  for _, pair in ipairs(LEGENDS[mode] or {}) do
    local l = mk("TextLabel", { Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Font = Enum.Font.Gotham,
      TextSize = 9, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Left, Text = pair[1] .. " " }, legendGrid)
    mk("TextLabel", { Size = UDim2.fromScale(1,1), Position = UDim2.fromOffset(36,0), BackgroundTransparency = 1,
      Font = Enum.Font.GothamMedium, TextSize = 9, TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Left, Text = pair[2] }, l)
  end
end

--══════ BOTÕES ══════
local openBtn = mk("TextButton", { Size = UDim2.fromOffset(54,54), Position = UDim2.new(0,12,0.5,-27), BackgroundColor3 = BG,
  BackgroundTransparency = 0.05, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 22, TextColor3 = ACCENT, Text = "≡", AutoButtonColor = false, ZIndex = 45 }, gui)
corner(openBtn, 27); stroke(openBtn, ACCENT, 2)
local helpBtn = mk("TextButton", { Size = UDim2.fromOffset(28,28), Position = UDim2.new(0,12,0.5,-64), BackgroundColor3 = BG,
  BackgroundTransparency = 0.1, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = DIM, Text = "?", AutoButtonColor = false, ZIndex = 45 }, gui)
corner(helpBtn, 14); stroke(helpBtn, Color3.fromRGB(60,60,72))

do
  local drag, ds, sp
  openBtn.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then drag, ds, sp = true, i.Position, openBtn.Position end
  end)
  UIS.InputChanged:Connect(function(i)
    if drag and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
      local d = i.Position - ds
      openBtn.Position = UDim2.new(sp.X.Scale, sp.X.Offset+d.X, sp.Y.Scale, sp.Y.Offset+d.Y)
      helpBtn.Position = UDim2.new(sp.X.Scale, sp.X.Offset+d.X, sp.Y.Scale, sp.Y.Offset+d.Y-37)
    end
  end)
  UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then drag = false end
  end)
end

local lockBtn = mk("TextButton", { Size = UDim2.fromOffset(92,92), AnchorPoint = Vector2.new(1,1), Position = UDim2.new(1,-20,1,-250),
  BackgroundColor3 = BG, BackgroundTransparency = 0.1, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 12,
  TextColor3 = LOCKC, Text = "TRAVAR", Visible = false, AutoButtonColor = false, ZIndex = 45 }, gui)
corner(lockBtn, 46); stroke(lockBtn, LOCKC, 2)
local aimBtn = mk("TextButton", { Size = UDim2.fromOffset(72,72), AnchorPoint = Vector2.new(1,1), Position = UDim2.new(1,-30,1,-148),
  BackgroundColor3 = BG, BackgroundTransparency = 0.15, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 11,
  TextColor3 = TXT, Text = "MIRAR", Visible = false, ZIndex = 45 }, gui)
corner(aimBtn, 36); stroke(aimBtn, ACCENT, 2)
local flyUp = mk("TextButton", { Size = UDim2.fromOffset(54,54), AnchorPoint = Vector2.new(1,1), Position = UDim2.new(1,-128,1,-40),
  BackgroundColor3 = BG, BackgroundTransparency = 0.15, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 18,
  TextColor3 = TXT, Text = "▲", Visible = false, ZIndex = 45 }, gui)
corner(flyUp, 27); stroke(flyUp, ACCENT)
local flyDown = mk("TextButton", { Size = UDim2.fromOffset(54,54), AnchorPoint = Vector2.new(1,1), Position = UDim2.new(1,-128,1,-100),
  BackgroundColor3 = BG, BackgroundTransparency = 0.15, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 18,
  TextColor3 = TXT, Text = "▼", Visible = false, ZIndex = 45 }, gui)
corner(flyDown, 27); stroke(flyDown, ACCENT)

aimBtn.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then S.Aiming = true end end)
aimBtn.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then S.Aiming = false end end)
flyUp.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then S.FlyUp = true end end)
flyUp.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then S.FlyUp = false end end)
flyDown.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then S.FlyDown = true end end)
flyDown.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then S.FlyDown = false end end)

local fovCircle = mk("Frame", { AnchorPoint = Vector2.new(0.5,0.5), BackgroundTransparency = 1, BorderSizePixel = 0,
  Size = UDim2.fromOffset(240,240), Visible = false, ZIndex = 2 }, gui)
corner(fovCircle, 9999); stroke(fovCircle, ACCENT, 1)
local crossDot = mk("Frame", { AnchorPoint = Vector2.new(0.5,0.5), Size = UDim2.fromOffset(5,5),
  BackgroundColor3 = LOCKC, BorderSizePixel = 0, Visible = false, ZIndex = 3 }, gui)
corner(crossDot, 3)

--══════ PAINEL ══════
local panel = mk("Frame", { AnchorPoint = Vector2.new(1,0), Position = UDim2.new(1,-12,0,12), Size = UDim2.fromOffset(330,520),
  BackgroundColor3 = BG, BackgroundTransparency = 0.03, BorderSizePixel = 0, Visible = false, ClipsDescendants = true, ZIndex = 50 }, gui)
corner(panel, 12); stroke(panel, Color3.fromRGB(58,58,68))
local header = mk("Frame", { Size = UDim2.new(1,0,0,44), BackgroundColor3 = BG2, BorderSizePixel = 0, ZIndex = 51 }, panel)
corner(header, 12)
mk("TextLabel", { Size = UDim2.new(1,-80,1,0), Position = UDim2.fromOffset(12,0), BackgroundTransparency = 1,
  Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Left, Text = "ENTRENCHED • SUITE", ZIndex = 52 }, header)
local infoLbl = mk("TextLabel", { Size = UDim2.new(1,-80,0,12), Position = UDim2.fromOffset(12,27), BackgroundTransparency = 1,
  Font = Enum.Font.Gotham, TextSize = 9, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Left, Text = "modo: --", ZIndex = 52 }, header)
local closeBtn = mk("TextButton", { Size = UDim2.fromOffset(28,28), Position = UDim2.new(1,-36,0,8), BackgroundColor3 = BG,
  BackgroundTransparency = 0.2, Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = TXT, Text = "✕", BorderSizePixel = 0, ZIndex = 52 }, header)
corner(closeBtn, 8)

local scroll = mk("ScrollingFrame", { Size = UDim2.new(1,-18,1,-54), Position = UDim2.fromOffset(9,48), BackgroundTransparency = 1,
  BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = ACCENT, CanvasSize = UDim2.new(),
  AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 51 }, panel)
mk("UIListLayout", { Padding = UDim.new(0,5), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)

local allControls = {}
local function section(n)
  mk("TextLabel", { Size = UDim2.new(1,0,0,18), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
    TextSize = 10, TextColor3 = ACCENT, TextXAlignment = Enum.TextXAlignment.Left, Text = n:upper(), ZIndex = 52 }, scroll)
end

local function toggle(label, key, cb)
  local row = mk("TextButton", { Size = UDim2.new(1,0,0,36), BackgroundColor3 = BG2, BackgroundTransparency = 0.35,
    Text = "", BorderSizePixel = 0, AutoButtonColor = false, Selectable = true, ZIndex = 52 }, scroll)
  corner(row, 7)
  local hl = mk("UIStroke", { Color = ACCENT, Thickness = 2, Transparency = 1 }, row)
  mk("TextLabel", { Size = UDim2.new(1,-56,1,0), Position = UDim2.fromOffset(10,0), BackgroundTransparency = 1,
    Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Left, Text = label, ZIndex = 53 }, row)
  local pill = mk("Frame", { Size = UDim2.fromOffset(36,20), Position = UDim2.new(1,-46,0.5,-10), BackgroundColor3 = Color3.fromRGB(48,48,58), BorderSizePixel = 0, ZIndex = 53 }, row)
  corner(pill, 10)
  local dot = mk("Frame", { Size = UDim2.fromOffset(14,14), Position = UDim2.fromOffset(3,3), BackgroundColor3 = Color3.fromRGB(130,130,140), BorderSizePixel = 0, ZIndex = 54 }, pill)
  corner(dot, 7)
  local function paint()
    tween(pill, 0.13, { BackgroundColor3 = S[key] and ACCENT or Color3.fromRGB(48,48,58) })
    tween(dot, 0.13, { Position = UDim2.fromOffset(S[key] and 19 or 3, 3) })
  end
  local function fire() S[key] = not S[key]; paint(); if cb then cb(S[key]) end; save() end
  row.MouseButton1Click:Connect(fire); row.Activated:Connect(fire)
  paint()
  table.insert(allControls, { kind = "toggle", row = row, key = key, fire = fire,
    focus = function(on) hl.Transparency = on and 0 or 1 end })
end

local function slider(label, key, mn, mx, st, cb)
  local row = mk("Frame", { Size = UDim2.new(1,0,0,42), BackgroundColor3 = BG2, BackgroundTransparency = 0.35, BorderSizePixel = 0, Selectable = true, ZIndex = 52 }, scroll)
  corner(row, 7)
  local hl = mk("UIStroke", { Color = ACCENT, Thickness = 2, Transparency = 1 }, row)
  mk("TextLabel", { Size = UDim2.new(1,-64,0,16), Position = UDim2.fromOffset(10,4), BackgroundTransparency = 1,
    Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Left, Text = label, ZIndex = 53 }, row)
  local vl = mk("TextLabel", { Size = UDim2.fromOffset(56,16), Position = UDim2.new(1,-64,0,4), BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = ACCENT, TextXAlignment = Enum.TextXAlignment.Right, Text = tostring(S[key]), ZIndex = 53 }, row)
  local track = mk("Frame", { Size = UDim2.new(1,-20,0,6), Position = UDim2.fromOffset(10,27), BackgroundColor3 = Color3.fromRGB(45,45,55), BorderSizePixel = 0, ZIndex = 53 }, row)
  corner(track, 3)
  local fill = mk("Frame", { Size = UDim2.fromScale((S[key]-mn)/(mx-mn),1), BackgroundColor3 = ACCENT, BorderSizePixel = 0, ZIndex = 54 }, track)
  corner(fill, 3)
  local function paint()
    fill.Size = UDim2.fromScale((S[key]-mn)/(mx-mn),1)
    vl.Text = st < 1 and string.format("%.2f", S[key]) or tostring(math.floor(S[key]))
  end
  local function set(v)
    S[key] = math.clamp(math.floor(v/st+0.5)*st, mn, mx); paint(); if cb then cb(S[key]) end; save()
  end
  local drag
  track.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
      drag = true; set(mn + (i.Position.X - track.AbsolutePosition.X)/track.AbsoluteSize.X*(mx-mn))
    end
  end)
  UIS.InputChanged:Connect(function(i)
    if drag and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
      set(mn + math.clamp((i.Position.X - track.AbsolutePosition.X)/track.AbsoluteSize.X,0,1)*(mx-mn))
    end
  end)
  UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then drag = false end
  end)
  paint()
  table.insert(allControls, { kind = "slider", row = row, set = set, mn = mn, mx = mx, st = st, key = key,
    focus = function(on) hl.Transparency = on and 0 or 1 end })
end

local function button(label, cb)
  local row = mk("TextButton", { Size = UDim2.new(1,0,0,34), BackgroundColor3 = BG2, BackgroundTransparency = 0.35, BorderSizePixel = 0,
    Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = TXT, Text = label, AutoButtonColor = false, Selectable = true, ZIndex = 52 }, scroll)
  corner(row, 7)
  local hl = mk("UIStroke", { Color = ACCENT, Thickness = 2, Transparency = 1 }, row)
  row.MouseButton1Click:Connect(cb); row.Activated:Connect(cb)
  table.insert(allControls, { kind = "button", row = row, fire = cb, focus = function(on) hl.Transparency = on and 0 or 1 end })
  return row
end

--══════ FOCO POR CONTROLE ══════
local function setFocus(i)
  if #allControls == 0 then return end
  focusIdx = math.clamp(i, 1, #allControls)
  for n, c in ipairs(allControls) do c.focus(n == focusIdx) end
  local c = allControls[focusIdx]
  if c then
    GuiService.SelectedObject = c.row
    local rel = c.row.AbsolutePosition.Y - scroll.AbsolutePosition.Y
    local h, vis = c.row.AbsoluteSize.Y, scroll.AbsoluteSize.Y
    if rel < 6 then scroll.CanvasPosition = Vector2.new(0, math.max(scroll.CanvasPosition.Y + rel - 6, 0))
    elseif rel + h > vis - 6 then scroll.CanvasPosition = Vector2.new(0, scroll.CanvasPosition.Y + (rel + h - vis) + 6) end
  end
end

--══════ FEATURES ══════
local function applySpeed() local h = hum(); if h then h.WalkSpeed = S.Speed end end
local function applyJump() local h = hum(); if h then h.UseJumpPower = true; h.JumpPower = S.Jump end end

local flyBV, flyBG
local function setFly(on)
  local h, hrp = hum(), lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
  if on and hrp and h then
    flyBV = mk("BodyVelocity", { Velocity = Vector3.zero, MaxForce = Vector3.new(1e5,1e5,1e5), P = 1500 }, hrp)
    flyBG = mk("BodyGyro", { MaxTorque = Vector3.new(1e5,1e5,1e5), P = 1200, CFrame = hrp.CFrame }, hrp)
    h.PlatformStand = true
  else
    if flyBV then flyBV:Destroy() end; if flyBG then flyBG:Destroy() end
    if h then h.PlatformStand = false end
  end
  applyMode()
end

local fbS = {}
local function setFullbright(on)
  if on then
    fbS = { Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, Ambient = Lighting.Ambient,
      OutdoorAmbient = Lighting.OutdoorAmbient, FogEnd = Lighting.FogEnd, GlobalShadows = Lighting.GlobalShadows }
    Lighting.Brightness = 3; Lighting.ClockTime = 14
    Lighting.Ambient = Color3.fromRGB(190,190,190); Lighting.OutdoorAmbient = Color3.fromRGB(190,190,190)
    Lighting.FogEnd = 1e6; Lighting.GlobalShadows = false
  else
    for k, v in pairs(fbS) do pcall(function() Lighting[k] = v end) end
  end
end

local function setHitbox(on)
  for _, p in ipairs(Players:GetPlayers()) do
    local c = p.Character
    if c then
      local old = c:FindFirstChild("VeniceHitbox"); if old then old:Destroy() end
      if on then
        local hrp, h = c:FindFirstChild("HumanoidRootPart"), c:FindFirstChildOfClass("Humanoid")
        if hrp and h and h.Health > 0 then
          local hb = mk("Part", { Name = "VeniceHitbox", Size = Vector3.new(6,8,6), Transparency = 0.82, CanCollide = false,
            CanTouch = false, CanQuery = true, Massless = true, Color = ACCENT, Material = Enum.Material.ForceField }, c)
          hb.CFrame = hrp.CFrame
          mk("WeldConstraint", { Part0 = hrp, Part1 = hb }, hb)
        end
      end
    end
  end
  if not on then lockedPart = nil end
end

--══════ MUNIÇÃO ══════
local ammoSet, maxAmmo, ammoFound = {}, {}, 0
local ammoWords = {"ammo","mag","clip","bullet","reserve","round","shell","cartridge","shoot"}

local function ammoName(n)
  n = n:lower()
  for _, w in ipairs(ammoWords) do if n:find(w) then return true end end
  return false
end

local function scanAmmo()
  ammoFound = 0
  local roots = {}
  if lp.Character then table.insert(roots, lp.Character) end
  local bp = lp:FindFirstChild("Backpack"); if bp then table.insert(roots, bp) end
  for _, r in ipairs(roots) do
    for _, d in ipairs(r:GetDescendants()) do
      if (d:IsA("IntValue") or d:IsA("NumberValue")) and ammoName(d.Name) then
        ammoFound += 1
        if maxAmmo[d] == nil or d.Value > maxAmmo[d] then maxAmmo[d] = math.max(d.Value, 1) end
      end
      if d:IsA("BoolValue") and d.Name:lower():find("reload") and d.Value then d.Value = false end
    end
  end
  for _, t in ipairs(roots) do
    for _, d in ipairs(t:GetDescendants()) do
      if d:IsA("Tool") then
        for _, a in ipairs(d:GetAttributes()) do
          if type(a) == "string" and ammoName(a) then ammoFound += 1 end
        end
      end
    end
  end
end

task.spawn(function()
  while gui.Parent do
    if S.InfiniteAmmo then
      scanAmmo()
      for v, mx in pairs(maxAmmo) do
        if v.Parent then
          pcall(function() if v.Value < mx then v.Value = mx end end)
        else
          maxAmmo[v] = nil
        end
      end
    end
    task.wait(S.InfiniteAmmo and 0.18 or 0.6)
  end
end)

--══════ ESP ══════
local esp = {}
local function destroyESP(p)
  local e = esp[p]
  if e then
    if e.root then e.root:Destroy() end
    if e.glow then e.glow:Destroy() end
    esp[p] = nil
  end
end

local function createESP(p)
  local enemy = not isAlly(p)
  local color = enemy and RED or GREEN
  if S.ESPTeamColor then color = (p.Team and p.Team.TeamColor.Color) or color end
  local root = mk("Frame", { Size = UDim2.fromOffset(1,1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 5 }, espLayer)
  local box = mk("Frame", { Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 6 }, root)
  mk("UIStroke", { Color = color, Thickness = 1.4, Transparency = 0.12 }, box)
  local nameL = mk("TextLabel", { Size = UDim2.new(1,44,0,11), Position = UDim2.new(0,-22,-14,0), BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = color, TextStrokeTransparency = 0.45, Text = p.Name, ZIndex = 7 }, root)
  local hpBG = mk("Frame", { Size = UDim2.new(1,0,0,3), Position = UDim2.new(0,0,1,2), BackgroundColor3 = Color3.fromRGB(20,20,20),
    BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 7 }, root)
  local hpF = mk("Frame", { Size = UDim2.fromScale(1,1), BackgroundColor3 = GREEN, BorderSizePixel = 0, ZIndex = 8 }, hpBG)
  local glow
  if S.ESPGlow then
    glow = mk("Highlight", { Adornee = p.Character, FillColor = color, FillTransparency = 0.85,
      OutlineColor = color, OutlineTransparency = 0.45, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop }, p.Character)
  end
  esp[p] = { root = root, nameL = nameL, hpF = hpF, hpBG = hpBG, glow = glow, enemy = enemy }
end

local function updateESP()
  for _, p in ipairs(Players:GetPlayers()) do
    local char = p.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local h = char and char:FindFirstChildOfClass("Humanoid")
    local dist = hrp and (hrp.Position - camera.CFrame.Position).Magnitude or 0
    local enemy = p ~= lp and not isAlly(p)
    local show = S.ESP and hrp and h and h.Health > 0 and dist <= S.ESPMaxDist and p ~= lp and (enemy or S.ESPShowAllies)
    if show then
      local e = esp[p]
      if not e or not e.root.Parent or (e.glow and e.glow.Adornee ~= char) then destroyESP(p); createESP(p); e = esp[p] end
      local top, on1 = camera:WorldToViewportPoint(hrp.Position + Vector3.new(0,3,0))
      local bot, on2 = camera:WorldToViewportPoint(hrp.Position - Vector3.new(0,2.6,0))
      if on1 and on2 and top.Z > 0 then
        local height = math.max(bot.Y - top.Y, 8)
        local width = math.clamp(height*0.48, 10, 260)
        e.root.Visible = true
        e.root.Position = UDim2.fromOffset(top.X - width/2, top.Y)
        e.root.Size = UDim2.fromOffset(width, height)
        e.nameL.Text = S.ESPName and (S.ESPDist and ("%s [%dm]"):format(p.Name, math.floor(dist)) or p.Name) or ""
        local pct = h.Health / math.max(h.MaxHealth, 1)
        e.hpBG.Visible = S.ESPHealth
        e.hpF.Size = UDim2.fromScale(pct, 1)
        e.hpF.BackgroundColor3 = pct > 0.5 and GREEN or pct > 0.25 and Color3.fromRGB(240,200,80) or RED
      else
        e.root.Visible = false
      end
    elseif esp[p] then
      destroyESP(p)
    end
  end
  for p in pairs(esp) do if not p.Parent or not p.Character then destroyESP(p) end end
end

--══════ ALVO ══════
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
rp.IgnoreWater = true

local function visibleTo(pos, ign)
  if not S.WallCheck then return true end
  local f = { lp.Character }
  if ign then table.insert(f, ign) end
  rp.FilterDescendantsInstances = f
  local r = workspace:Raycast(camera.CFrame.Position, pos - camera.CFrame.Position, rp)
  return r == nil or (ign and r.Instance:IsDescendantOf(ign)) or r.Instance:IsDescendantOf(lp.Character)
end

local function aimPoint(char, hrp)
  if S.HitboxAim then local hb = char:FindFirstChild("VeniceHitbox"); if hb then return hb end end
  return char:FindFirstChild("Head") or hrp
end

local function valid(char, part)
  if not part or not part.Parent or part.Parent ~= char then return false end
  local h, hrp = char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart")
  if not h or not hrp or h.Health <= 0 then return false end
  local plr = Players:GetPlayerFromCharacter(char)
  if plr and isAlly(plr) then return false end
  if (part.Position - camera.CFrame.Position).Magnitude > S.LockDist then return false end
  return visibleTo(part.Position, char)
end

local function setLockGlow(char)
  if lockGlow then lockGlow:Destroy(); lockGlow = nil end
  if char then
    lockGlow = mk("Highlight", { Adornee = char, FillColor = LOCKC, FillTransparency = 0.8,
      OutlineColor = LOCKC, OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop }, char)
  end
end

local function score(char, part)
  local pos = part.Position
  local sp, on = camera:WorldToViewportPoint(pos)
  if not on or sp.Z <= 0 then return nil end
  if S.TargetMode == "Center" then
    local d = (Vector2.new(sp.X, sp.Y) - refPoint).Magnitude
    return d <= S.FOV and d or nil
  end
  local me = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
  local my = me and me.Position or camera.CFrame.Position
  local dist = (pos - my).Magnitude
  if dist > S.LockDist then return nil end
  local dir = pos - camera.CFrame.Position
  if dir.Magnitude > 0.1 then
    local ang = math.deg(math.acos(math.clamp(camera.CFrame.LookVector:Dot(dir.Unit), -1, 1)))
    if ang > S.LockCone/2 then return nil end
  end
  return dist
end

local function findTarget()
  if lockedChar and lockedPart then
    if valid(lockedChar, lockedPart) then return lockedPart end
    lockedChar, lockedPart = nil, nil; setLockGlow(nil)
    if S.LockHeld and not S.AutoSwitch then S.LockHeld = false; updateLockUI() end
  end
  local best, bs, bc, bp
  for _, p in ipairs(Players:GetPlayers()) do
    if p ~= lp and not isAlly(p) and p.Character then
      local char = p.Character
      local h, hrp = char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart")
      if h and hrp and h.Health > 0 then
        local part = aimPoint(char, hrp)
        if part and visibleTo(part.Position, char) then
          local sc = score(char, part)
          if sc and (not bs or sc < bs) then best, bs, bc, bp = p, sc, char, part end
        end
      end
    end
  end
  if bp then
    lockedChar, lockedPart = bc, bp; setLockGlow(bc)
    if S.LockHeld then notify("Travado: " .. best.Name) end
    return bp
  end
end

local function updateLockUI()
  lockBtn.Text = S.LockHeld and "TRAVADO" or "TRAVAR"
  tween(lockBtn, 0.13, { BackgroundColor3 = S.LockHeld and LOCKC or BG, TextColor3 = S.LockHeld and Color3.fromRGB(20,20,24) or LOCKC })
end

local function pressLock()
  S.LockHeld = (S.LockMode == "Toggle") and not S.LockHeld or true
  if not S.LockHeld then lockedPart, lockedChar = nil, nil; setLockGlow(nil) end
  updateLockUI()
end
local function releaseLock()
  if S.LockMode == "Hold" then
    S.LockHeld = false; lockedPart, lockedChar = nil, nil; setLockGlow(nil); updateLockUI()
  end
end

lockBtn.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then pressLock() end end)
lockBtn.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then releaseLock() end end)

local silentOK, origRay
do
  local hf = rawget(getfenv(0), "hookfunction")
  if hf then
    local ok = pcall(function()
      origRay = workspace.Raycast
      hf(workspace.Raycast, function(self, o, d, p)
        if S.SilentAim and lockedPart and lockedPart.Parent then
          local dd = lockedPart.Position - o
          return origRay(self, o, dd.Unit * d.Magnitude, p)
        end
        return origRay(self, o, d, p)
      end)
    end)
    silentOK = ok
  end
end

local function fire()
  local pos = UIS:GetMouseLocation()
  pcall(function()
    VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 0); task.wait(0.03)
    VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 0)
  end)
end

--══════ MENU ══════
section("TIME")
toggle("Só inimigos (team check)", "TeamCheck", function() lockedPart = nil; setLockGlow(nil) end)
toggle("Rígido (sem time = aliado)", "StrictEnemies")
toggle("Inverter time", "InvertTeam", function() lockedPart = nil; setLockGlow(nil) end)

section("TRAVA")
local modeBtn = button("Alvo: MAIS PRÓXIMO DE MIM", function()
  S.TargetMode = (S.TargetMode == "Nearest") and "Center" or "Nearest"
  modeBtn.Text = "Alvo: " .. (S.TargetMode == "Nearest" and "MAIS PRÓXIMO DE MIM" or "MAIS PERTO DA MIRA")
end)
button("Trava: SEGURAR (toque p/ alternar)", function()
  S.LockMode = (S.LockMode == "Hold") and "Toggle" or "Hold"
end)
slider("Distância de trava", "LockDist", 20, 800, 5)
slider("Cone (graus)", "LockCone", 30, 180, 5)
toggle("Trocar de alvo ao morrer", "AutoSwitch")

section("AIMBOT")
toggle("Aimbot", "Aimbot", function(v) if not v then lockedPart = nil; setLockGlow(nil) end; notify(v and "Aimbot ON" or "Aimbot OFF") end)
toggle("Silent Aim", "SilentAim", function(v) if v and not silentOK then notify("Sem suporte a hook"); S.SilentAim = false end end)
toggle("Auto Fire", "AutoFire")
toggle("Só mirar segurando", "HoldToAim")
toggle("Wall Check", "WallCheck")
toggle("Mirar na hitbox", "HitboxAim")
slider("FOV (modo mira)", "FOV", 20, 400, 5)
slider("Suavização", "Smooth", 0.05, 1, 0.01)
slider("Predição", "Prediction", 0, 0.5, 0.01)

section("ESP")
toggle("ESP", "ESP", function(v) if not v then for p in pairs(esp) do destroyESP(p) end end end)
toggle("Nome", "ESPName")
toggle("Distância", "ESPDist")
toggle("Barra de vida", "ESPHealth")
toggle("Mostrar aliados (verde)", "ESPShowAllies")
toggle("Cor do time em vez de vermelho", "ESPTeamColor", function() for p in pairs(esp) do destroyESP(p) end end)
toggle("Glow (pesado)", "ESPGlow", function() for p in pairs(esp) do destroyESP(p) end end)
slider("Distância máx. do ESP", "ESPMaxDist", 100, 1500, 25)
toggle("Fullbright", "Fullbright", setFullbright)
slider("FOV da câmera", "FOVZoom", 40, 120, 1, function(v) camera.FieldOfView = v end)

section("ARMA")
toggle("Munição infinita (experimental)", "InfiniteAmmo", function(v)
  ammoSet = {}
  if v then task.wait(0.4); notify(ammoFound > 0 and ("Achei " .. ammoFound .. " valor(es) de munição") or "Não achei valor de munição") end
end)
toggle("Sem recarga", "NoReload")

section("MOVIMENTO")
slider("Velocidade", "Speed", 16, 200, 1, applySpeed)
slider("Pulo", "Jump", 50, 300, 1, applyJump)
toggle("Fly", "Fly", setFly)
slider("Velocidade do Fly", "FlySpeed", 10, 200, 1)
toggle("Noclip", "Noclip")
toggle("Hitbox expander", "Hitbox", setHitbox)
toggle("Spinbot", "Spin")
toggle("Anti-AFK", "AntiAFK")

section("AÇÕES")
button("Restaurar padrões", function()
  S.Speed, S.Jump, S.FOVZoom, S.FOV, S.Smooth, S.Prediction, S.LockDist, S.LockCone = 16, 50, 70, 160, 0.22, 0.12, 300, 180
  applySpeed(); applyJump(); camera.FieldOfView = 70
  for _, c in ipairs(allControls) do
    if c.kind == "toggle" and S[c.key] then
      S[c.key] = false
      if c.key == "Fly" then setFly(false) end
      if c.key == "Hitbox" then setHitbox(false) end
      if c.key == "Fullbright" then setFullbright(false) end
      if c.key == "ESP" then for p in pairs(esp) do destroyESP(p) end end
    end
  end
  notify("Padrões restaurados")
end)
button("PANIC (desligar tudo)", function()
  for _, c in ipairs(allControls) do if c.kind == "toggle" and S[c.key] then c.fire() end end
  S.LockHeld = false; lockedPart = nil; setLockGlow(nil); updateLockUI(); notify("Tudo desligado")
end)

local CFG, sT = "venice_entrenched.json", nil
function save()
  if not writefile then return end
  if sT then task.cancel(sT) end
  sT = task.delay(1, function() pcall(writefile, CFG, HttpService:JSONEncode(S)) end)
end
task.spawn(function()
  if readfile and isfile and isfile(CFG) then
    local ok, d = pcall(function() return HttpService:JSONDecode(readfile(CFG)) end)
    if ok and type(d) == "table" then
      for k, v in pairs(d) do if S[k] ~= nil and type(S[k]) == type(v) then S[k] = v end end
      S.MenuOpen, S.Aiming, S.LockHeld = false, false, false
      applySpeed(); applyJump(); camera.FieldOfView = S.FOVZoom
      if S.Fly then setFly(true) end
      if S.Fullbright then setFullbright(true) end
      if S.Hitbox then task.delay(2, function() setHitbox(true) end) end
    end
  end
end)

--══════ MODO ══════
local function isPad(t) return t and t.Name:match("^Gamepad") ~= nil end
local function detectMode()
  if GuiService:IsTenFootInterface() then return "gamepad" end
  local last = UIS:GetLastInputType()
  if isPad(last) then return "gamepad" end
  if last == Enum.UserInputType.Touch then return "touch" end
  if last == Enum.UserInputType.Keyboard or last.Name:match("^Mouse") then
    return (UIS.TouchEnabled and not UIS.KeyboardEnabled) and "touch" or "kbm"
  end
  if UIS.TouchEnabled then return "touch" end
  if UIS.KeyboardEnabled then return "kbm" end
  return "gamepad"
end

function applyMode()
  S.Mode = detectMode()
  local pad, touch = S.Mode == "gamepad", S.Mode == "touch"
  openBtn.Visible, helpBtn.Visible = not pad, not pad
  lockBtn.Visible, aimBtn.Visible = touch, touch
  flyUp.Visible, flyDown.Visible = touch and S.Fly, touch and S.Fly
  buildLegend(S.Mode)
  legend.Visible = S.ShowLegend and (pad or touch)
  infoLbl.Text = ("modo: %s | time: %s"):format(S.Mode:upper(), teamKey(lp) and "ok" or "?")
end

local function setMenu(o)
  S.MenuOpen = o
  panel.Visible = o
  if o then
    if S.Mode == "gamepad" then setFocus(1) end
  else
    GuiService.SelectedObject = nil
    for _, c in ipairs(allControls) do c.focus(false) end
    focusIdx = 0
  end
end

--══════ CONTROLE ══════
local function padH(_, st, inp)
  local k = inp.KeyCode
  if k == Enum.KeyCode.ButtonR2 then
    if st == Enum.UserInputState.Begin then pressLock() else releaseLock() end
    return Enum.ContextActionResult.Pass
  end
  if k == Enum.KeyCode.ButtonL2 then S.Aiming = (st == Enum.UserInputState.Begin); return Enum.ContextActionResult.Pass end
  if st ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
  if k == Enum.KeyCode.ButtonY then setMenu(not S.MenuOpen); return Enum.ContextActionResult.Sink end
  if k == Enum.KeyCode.ButtonStart then S.ShowLegend = not S.ShowLegend; applyMode(); return Enum.ContextActionResult.Sink end
  if k == Enum.KeyCode.ButtonSelect then
    for _, c in ipairs(allControls) do if c.kind == "toggle" and S[c.key] then c.fire() end end
    notify("PANIC"); return Enum.ContextActionResult.Sink
  end
  if k == Enum.KeyCode.ButtonX then S.Aimbot = not S.Aimbot; notify(S.Aimbot and "Aimbot ON" or "Aimbot OFF"); return Enum.ContextActionResult.Sink end
  if k == Enum.KeyCode.ButtonR3 then S.ESP = not S.ESP; if not S.ESP then for p in pairs(esp) do destroyESP(p) end end; return Enum.ContextActionResult.Sink end
  if k == Enum.KeyCode.ButtonL3 then S.Fly = not S.Fly; setFly(S.Fly); return Enum.ContextActionResult.Sink end
  if S.MenuOpen then
    if k == Enum.KeyCode.ButtonB then setMenu(false); return Enum.ContextActionResult.Sink end
    if k == Enum.KeyCode.ButtonA then
      local c = allControls[focusIdx]
      if c then
        if c.kind == "toggle" then c.fire() elseif c.kind == "slider" then c.set(S[c.key] + c.st) else c.fire() end
      end
      return Enum.ContextActionResult.Sink
    end
    if k == Enum.KeyCode.ButtonUp then setFocus(focusIdx - 1); return Enum.ContextActionResult.Sink end
    if k == Enum.KeyCode.ButtonDown then setFocus(focusIdx + 1); return Enum.ContextActionResult.Sink end
    if k == Enum.KeyCode.ButtonLeft or k == Enum.KeyCode.ButtonL1 then
      local c = allControls[focusIdx]
      if c and c.kind == "slider" then c.set(S[c.key] - c.st) end
      return Enum.ContextActionResult.Sink
    end
    if k == Enum.KeyCode.ButtonRight or k == Enum.KeyCode.ButtonR1 then
      local c = allControls[focusIdx]
      if c and c.kind == "slider" then c.set(S[c.key] + c.st) end
      return Enum.ContextActionResult.Sink
    end
  end
  return Enum.ContextActionResult.Pass
end

local function bindPad()
  CAS:BindActionAtPriority("VenicePad", padH, false, 4000,
    Enum.KeyCode.ButtonY, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonA,
    Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1, Enum.KeyCode.ButtonL2, Enum.KeyCode.ButtonR2,
    Enum.KeyCode.ButtonL3, Enum.KeyCode.ButtonR3, Enum.KeyCode.ButtonSelect, Enum.KeyCode.ButtonStart,
    Enum.KeyCode.ButtonUp, Enum.KeyCode.ButtonDown, Enum.KeyCode.ButtonLeft, Enum.KeyCode.ButtonRight)
end
local function unbindPad() pcall(CAS.UnbindAction, CAS, "VenicePad") end

local KB = {
  [Enum.KeyCode.RightShift] = function() setMenu(not S.MenuOpen) end,
  [Enum.KeyCode.Z] = function() S.Aimbot = not S.Aimbot end,
  [Enum.KeyCode.X] = function() S.SilentAim = not S.SilentAim end,
  [Enum.KeyCode.C] = function() S.ESP = not S.ESP; if not S.ESP then for p in pairs(esp) do destroyESP(p) end end end,
  [Enum.KeyCode.V] = function() S.Fly = not S.Fly; setFly(S.Fly) end,
  [Enum.KeyCode.G] = function() S.Hitbox = not S.Hitbox; setHitbox(S.Hitbox) end,
  [Enum.KeyCode.F] = function() S.Fullbright = not S.Fullbright; setFullbright(S.Fullbright) end,
  [Enum.KeyCode.H] = function() for _, c in ipairs(allControls) do if c.kind == "toggle" and S[c.key] then c.fire() end end end,
}

UIS.InputBegan:Connect(function(i, proc)
  if proc then return end
  if i.UserInputType == Enum.UserInputType.Keyboard and S.Mode ~= "gamepad" then
    local f = KB[i.KeyCode]; if f then f() end
  end
  if i.UserInputType == Enum.UserInputType.MouseButton2 then pressLock() end
end)
UIS.InputEnded:Connect(function(i)
  if i.UserInputType == Enum.UserInputType.MouseButton2 then releaseLock() end
end)

UIS.LastInputTypeChanged:Connect(function(t)
  local nm
  if isPad(t) then nm = "gamepad"
  elseif t == Enum.UserInputType.Touch then nm = "touch"
  elseif t == Enum.UserInputType.Keyboard or t.Name:match("^Mouse") then nm = (UIS.TouchEnabled and not UIS.KeyboardEnabled) and "touch" or "kbm" end
  if nm and nm ~= S.Mode then
    applyMode()
    if nm == "gamepad" then bindPad() else unbindPad() end
  end
end)

openBtn.MouseButton1Click:Connect(function() setMenu(true) end)
helpBtn.MouseButton1Click:Connect(function() S.ShowLegend = not S.ShowLegend; applyMode() end)
closeBtn.MouseButton1Click:Connect(function() setMenu(false) end)
closeBtn.Activated:Connect(function() setMenu(false) end)
UIS.InputChanged:Connect(function(i)
  if i.UserInputType == Enum.UserInputType.Touch then refPoint = Vector2.new(i.Position.X, i.Position.Y) end
end)
UIS.GamepadConnected:Connect(function() notify("Controle conectado") end)
UIS.GamepadDisconnected:Connect(function() task.wait(0.2); unbindPad(); applyMode() end)

--══════ LOOP ══════
local lastF = 0
RunService.RenderStepped:Connect(function(dt)
  if S.Mode == "gamepad" then refPoint = camera.ViewportSize/2
  elseif S.Mode == "kbm" then refPoint = UIS:GetMouseLocation() end

  local freeAim = S.Aimbot and (not S.HoldToAim or S.Aiming)
  local aiming = S.LockHeld or freeAim
  crossDot.Visible = aiming
  crossDot.Position = UDim2.fromOffset(refPoint.X, refPoint.Y)
  fovCircle.Visible = aiming and S.TargetMode == "Center" and not S.LockHeld
  if fovCircle.Visible then
    fovCircle.Position = UDim2.fromOffset(refPoint.X, refPoint.Y)
    fovCircle.Size = UDim2.fromOffset(S.FOV*2, S.FOV*2)
  end

  local part
  if aiming then part = findTarget() end

  if part and part.Parent and alive() then
    local pos = part.Position
    if S.Prediction > 0 and part.AssemblyLinearVelocity.Magnitude < 90 then
      pos = pos + part.AssemblyLinearVelocity * S.Prediction
    end
    local desired = CFrame.lookAt(camera.CFrame.Position, pos)
    local a = 1 - math.exp(-(1/math.max(S.Smooth, 0.02)) * dt)
    if S.LockHeld then a = math.min(a*2.4, 1) end
    camera.CFrame = camera.CFrame:Lerp(desired, math.clamp(a, 0, 1))
    if S.AutoFire and tick() - lastF > 0.09 then lastF = tick(); fire() end
  end

  if S.Spin then camera.CFrame = camera.CFrame * CFrame.Angles(0, math.rad(6), 0) end

  if S.Fly and flyBV and flyBG then
    local dir, up = Vector3.zero, 0
    local look, right = camera.CFrame.LookVector, camera.CFrame.RightVector
    if S.Mode == "gamepad" then
      local mx, my = 0, 0
      for _, s in ipairs(UIS:GetGamepadState(Enum.UserInputType.Gamepad1)) do
        if s.KeyCode == Enum.KeyCode.Thumbstick1 then mx, my = s.Position.X, s.Position.Y end
      end
      dir = look*(-my) + right*mx
    elseif S.Mode == "kbm" then
      if UIS:IsKeyDown(Enum.KeyCode.W) then dir += look end
      if UIS:IsKeyDown(Enum.KeyCode.S) then dir -= look end
      if UIS:IsKeyDown(Enum.KeyCode.A) then dir -= right end
      if UIS:IsKeyDown(Enum.KeyCode.D) then dir += right end
      if UIS:IsKeyDown(Enum.KeyCode.Space) then up = 1 end
      if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then up = -1 end
    else
      dir = look
      if S.FlyUp then up = 1 elseif S.FlyDown then up = -1 end
    end
    flyBV.Velocity = (dir.Magnitude > 0 and dir.Unit or Vector3.zero)*S.FlySpeed + Vector3.new(0, up*S.FlySpeed, 0)
    flyBG.CFrame = CFrame.new(Vector3.zero, look)
  end

  if S.Noclip and lp.Character then
    for _, d in ipairs(lp.Character:GetDescendants()) do
      if d:IsA("BasePart") and d.CanCollide then d.CanCollide = false end
    end
  end
end)

task.spawn(function() while gui.Parent do updateESP(); task.wait(0.05) end end)
task.spawn(function()
  while gui.Parent do
    if S.AntiAFK and alive() then pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton1(Vector2.new(50,50)) end) end
    task.wait(55)
  end
end)

lp.CharacterAdded:Connect(function(char)
  local o = char:FindFirstChild("VeniceHitbox"); if o then o:Destroy() end
  lockedPart, lockedChar = nil, nil; setLockGlow(nil)
  maxAmmo = {}
  task.wait(1.2)
  if alive() then
    applySpeed(); applyJump()
    if S.Hitbox then setHitbox(true) end
    if S.Fly then setFly(false); task.wait(0.1); setFly(true) end
  end
end)
Players.PlayerAdded:Connect(function() if S.Hitbox then task.wait(1.5); setHitbox(true) end end)

applyMode()
if S.Mode == "gamepad" then bindPad() end
camera.FieldOfView = S.FOVZoom
updateLockUI()
notify("v1.9 • " .. S.Mode)