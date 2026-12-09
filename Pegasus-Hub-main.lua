local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local LocalPlayer = Players.LocalPlayer

local LOADING_ASSET_ID = "rbxassetid://10149736886"
local LOADING_DURATION = 7

local function getGuiParent(): Instance
	local ok, ui = pcall(function()
		return gethui and gethui() or CoreGui
	end)
	return (ok and ui) or LocalPlayer:WaitForChild("PlayerGui")
end

local function makeDraggable(frame: Frame, handle: GuiObject)
	local dragging = false
	local dragInput = nil
	local dragStart = Vector2.zero
	local startPos = UDim2.new()

	handle.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = frame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	handle.InputChanged:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)

	UserInputService.InputChanged:Connect(function(input: InputObject)
		if input == dragInput and dragging then
			local delta = input.Position - dragStart
			frame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)
end

local function normalizeAssetId(raw: string): string
	local trimmed = string.match(raw or "", "^%s*(.-)%s*$") or ""
	if trimmed == "" then
		return ""
	end
	if string.match(trimmed, "^rbxassetid://%d+$") or string.match(trimmed, "^rbxasset://") or string.match(trimmed, "^http") then
		return trimmed
	end
	local digits = string.match(trimmed, "(%d+)")
	if digits then
		return "rbxassetid://" .. digits
	end
	return trimmed
end

local Notes = {
	{
		Title = "Note 1",
		Code = ""
	}
}
local ActiveIndex = 1

local Fly = {
	Enabled = false,
	Speed = 60
}

local FlyState = {
	Attachment = nil,
	LinearVel = nil,
	AlignOri = nil,
	BodyVel = nil,
	BodyGyro = nil,
	RenderConn = nil,
	CharAddedConn = nil
}

local function getChar()
	local char = LocalPlayer.Character
	if not char then
		return nil, nil, nil
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then
		return nil, nil, nil
	end
	return char, hum, root
end

local function setCollide(char: Model?, canCollide: boolean)
	if not char then
		return
	end
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") then
			part.CanCollide = canCollide
		end
	end
end

local function cleanupFly()
	if FlyState.RenderConn then
		FlyState.RenderConn:Disconnect()
		FlyState.RenderConn = nil
	end
	if FlyState.LinearVel then
		FlyState.LinearVel:Destroy()
		FlyState.LinearVel = nil
	end
	if FlyState.AlignOri then
		FlyState.AlignOri:Destroy()
		FlyState.AlignOri = nil
	end
	if FlyState.Attachment then
		FlyState.Attachment:Destroy()
		FlyState.Attachment = nil
	end
	if FlyState.BodyVel then
		FlyState.BodyVel:Destroy()
		FlyState.BodyVel = nil
	end
	if FlyState.BodyGyro then
		FlyState.BodyGyro:Destroy()
		FlyState.BodyGyro = nil
	end

	local char, hum = getChar()
	setCollide(char, true)
	if hum then
		pcall(function()
			hum.PlatformStand = false
		end)
	end
end

local function getMoveVel(hum: Humanoid): Vector3
	local cam = workspace.CurrentCamera
	local dir = hum.MoveDirection
	local vel = Vector3.zero

	if dir.Magnitude > 0.01 and cam then
		local flatLook = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
		if flatLook.Magnitude > 0.001 then
			flatLook = flatLook.Unit
		end
		local forwardAmt = dir:Dot(flatLook)
		local moveVec = cam.CFrame.LookVector * forwardAmt
		local sideVec = dir - (flatLook * forwardAmt)
		local finalDir = moveVec + sideVec
		if finalDir.Magnitude > 0.001 then
			vel = finalDir.Unit * Fly.Speed
		end
	end

	local vert = 0
	if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
		vert += 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
		vert -= 1
	end

	if vert ~= 0 then
		vel = Vector3.new(vel.X, vert * (Fly.Speed * 0.75), vel.Z)
	end

	return vel
end

local function startFly()
	cleanupFly()

	local char, hum, root = getChar()
	if not char or not hum or not root then
		return
	end

	pcall(function()
		hum.PlatformStand = true
	end)

	local modernOk = pcall(function()
		local att = Instance.new("Attachment")
		att.Parent = root

		local lv = Instance.new("LinearVelocity")
		lv.AttachmentOverlayMode = Enum.AttachmentOverlayMode.Replace
		lv.MaxForce = 1e6
		lv.VectorVelocity = Vector3.zero
		lv.Attachment0 = att
		lv.Parent = root

		local ao = Instance.new("AlignOrientation")
		ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
		ao.Attachment0 = att
		ao.MaxTorque = 1e6
		ao.Responsiveness = 20
		ao.CFrame = root.CFrame
		ao.Parent = root

		FlyState.Attachment = att
		FlyState.LinearVel = lv
		FlyState.AlignOri = ao
	end)

	if not modernOk then
		pcall(function()
			local bv = Instance.new("BodyVelocity")
			bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
			bv.Velocity = Vector3.zero
			bv.Parent = root

			local bg = Instance.new("BodyGyro")
			bg.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
			bg.P = 8000
			bg.D = 400
			bg.CFrame = root.CFrame
			bg.Parent = root

			FlyState.BodyVel = bv
			FlyState.BodyGyro = bg
		end)
	end

	FlyState.RenderConn = RunService.RenderStepped:Connect(function()
		if not Fly.Enabled then
			cleanupFly()
			return
		end

		local curChar, curHum, curRoot = getChar()
		if not curChar or not curHum or not curRoot then
			return
		end
		if curRoot ~= root then
			startFly()
			return
		end

		if not curHum.PlatformStand then
			pcall(function()
				curHum.PlatformStand = true
			end)
		end

		setCollide(curChar, false)

		local vel = getMoveVel(curHum)
		local cam = workspace.CurrentCamera
		local lookCF = cam and CFrame.lookAt(curRoot.Position, curRoot.Position + cam.CFrame.LookVector) or curRoot.CFrame

		if FlyState.LinearVel and FlyState.AlignOri then
			FlyState.LinearVel.VectorVelocity = vel
			FlyState.AlignOri.CFrame = lookCF
		elseif FlyState.BodyVel and FlyState.BodyGyro then
			FlyState.BodyVel.Velocity = vel
			FlyState.BodyGyro.CFrame = lookCF
		end
	end)
end

function Fly.SetEnabled(enabled: boolean)
	Fly.Enabled = enabled == true
	if Fly.Enabled then
		startFly()
		if not FlyState.CharAddedConn then
			FlyState.CharAddedConn = LocalPlayer.CharacterAdded:Connect(function()
				task.wait(0.25)
				if Fly.Enabled then
					startFly()
				end
			end)
		end
	else
		if FlyState.CharAddedConn then
			FlyState.CharAddedConn:Disconnect()
			FlyState.CharAddedConn = nil
		end
		cleanupFly()
	end
end

function Fly.SetSpeed(newSpeed: number)
	Fly.Speed = math.clamp(tonumber(newSpeed) or 60, 10, 300)
	return Fly.Speed
end

local CmdState = {
	Noclip = false,
	NoclipConn = nil,
	InfJump = false,
	JumpConn = nil,
	AntiFling = false,
	AntiFlingStepConn = nil,
	AntiFlingHeartConn = nil,
	AntiFlingCharConn = nil,
	AntiFlingPlayerConns = {}
}

local function setNoclip(enable: boolean)
	CmdState.Noclip = enable
	if CmdState.NoclipConn then
		CmdState.NoclipConn:Disconnect()
		CmdState.NoclipConn = nil
	end
	if not enable then
		local char = LocalPlayer.Character
		setCollide(char, true)
		return
	end
	CmdState.NoclipConn = RunService.Stepped:Connect(function()
		local char = LocalPlayer.Character
		setCollide(char, false)
	end)
end

local function setInfJump(enable: boolean)
	CmdState.InfJump = enable
	if CmdState.JumpConn then
		CmdState.JumpConn:Disconnect()
		CmdState.JumpConn = nil
	end
	if not enable then
		return
	end
	CmdState.JumpConn = UserInputService.JumpRequest:Connect(function()
		if not CmdState.InfJump then
			return
		end
		local _, hum = getChar()
		if hum then
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end)
end

local function setOtherPlayerTouchShield(char: Model?, shieldOn: boolean)
	if not char then
		return
	end
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") then
			pcall(function()
				part.CanTouch = not shieldOn
			end)
			if shieldOn and part.AssemblyLinearVelocity.Magnitude > 140 then
				part.AssemblyLinearVelocity = Vector3.zero
				part.AssemblyAngularVelocity = Vector3.zero
			end
		end
	end
end

local function clearAntiFlingPlayerWatchers()
	for _, conn in ipairs(CmdState.AntiFlingPlayerConns) do
		conn:Disconnect()
	end
	table.clear(CmdState.AntiFlingPlayerConns)
end

local function setAntiFling(enable: boolean)
	CmdState.AntiFling = enable == true

	if CmdState.AntiFlingStepConn then
		CmdState.AntiFlingStepConn:Disconnect()
		CmdState.AntiFlingStepConn = nil
	end
	if CmdState.AntiFlingHeartConn then
		CmdState.AntiFlingHeartConn:Disconnect()
		CmdState.AntiFlingHeartConn = nil
	end
	if CmdState.AntiFlingCharConn then
		CmdState.AntiFlingCharConn:Disconnect()
		CmdState.AntiFlingCharConn = nil
	end
	clearAntiFlingPlayerWatchers()

	if not CmdState.AntiFling then
		local char = LocalPlayer.Character
		if char then
			for _, part in ipairs(char:GetDescendants()) do
				if part:IsA("BasePart") then
					part.CustomPhysicalProperties = nil
					pcall(function()
						part.CanTouch = true
					end)
				end
			end
		end
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer then
				setOtherPlayerTouchShield(plr.Character, false)
			end
		end
		return
	end

	local function applyAntiFlingProps(char: Model)
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				part.CustomPhysicalProperties = PhysicalProperties.new(4.0, 0.8, 0.0, 1.0, 1.0)
				pcall(function()
					part.CanTouch = true
				end)
			end
		end
	end

	local function watchOtherPlayer(plr: Player)
		if plr == LocalPlayer then
			return
		end
		if plr.Character then
			setOtherPlayerTouchShield(plr.Character, true)
		end
		local cConn = plr.CharacterAdded:Connect(function(otherChar: Model)
			task.wait(0.15)
			if CmdState.AntiFling then
				setOtherPlayerTouchShield(otherChar, true)
			end
		end)
		table.insert(CmdState.AntiFlingPlayerConns, cConn)
	end

	for _, plr in ipairs(Players:GetPlayers()) do
		watchOtherPlayer(plr)
	end
	table.insert(CmdState.AntiFlingPlayerConns, Players.PlayerAdded:Connect(watchOtherPlayer))

	if LocalPlayer.Character then
		applyAntiFlingProps(LocalPlayer.Character)
	end

	CmdState.AntiFlingCharConn = LocalPlayer.CharacterAdded:Connect(function(newChar: Model)
		task.wait(0.2)
		if CmdState.AntiFling then
			applyAntiFlingProps(newChar)
		end
	end)

	local lastSafePos: Vector3? = nil

	CmdState.AntiFlingStepConn = RunService.Stepped:Connect(function()
		if not CmdState.AntiFling then
			return
		end
		local char, hum, root = getChar()
		if not char or not hum or not root then
			return
		end

		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				if part.AssemblyAngularVelocity.Magnitude > 14 then
					part.AssemblyAngularVelocity = Vector3.zero
				end
				if not Fly.Enabled then
					local maxHoriz = math.max(hum.WalkSpeed * 3.0, 85)
					local horiz = Vector3.new(part.AssemblyLinearVelocity.X, 0, part.AssemblyLinearVelocity.Z)
					if horiz.Magnitude > maxHoriz then
						part.AssemblyLinearVelocity = Vector3.new(0, part.AssemblyLinearVelocity.Y, 0)
					end
				end
			end
		end

		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and plr.Character then
				local oRoot = plr.Character:FindFirstChild("HumanoidRootPart")
				if oRoot and oRoot:IsA("BasePart") and (oRoot.AssemblyLinearVelocity.Magnitude > 150 or oRoot.AssemblyAngularVelocity.Magnitude > 40) then
					pcall(function()
						oRoot.AssemblyLinearVelocity = Vector3.zero
						oRoot.AssemblyAngularVelocity = Vector3.zero
					end)
				end
			end
		end
	end)

	CmdState.AntiFlingHeartConn = RunService.Heartbeat:Connect(function()
		if not CmdState.AntiFling then
			return
		end
		local char, hum, root = getChar()
		if not char or not hum or not root then
			lastSafePos = nil
			return
		end

		if root.AssemblyAngularVelocity.Magnitude > 14 then
			root.AssemblyAngularVelocity = Vector3.zero
		end

		if not Fly.Enabled then
			local maxHoriz = math.max(hum.WalkSpeed * 3.0, 85)
			local horiz = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
			local horizFling = horiz.Magnitude > maxHoriz

			if horizFling then
				root.AssemblyLinearVelocity = Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
				if lastSafePos and not CmdState.Noclip then
					local horizDrift = (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(lastSafePos.X, 0, lastSafePos.Z)).Magnitude
					if horizDrift > 10 then
						root.CFrame = CFrame.new(lastSafePos.X, root.Position.Y, lastSafePos.Z) * root.CFrame.Rotation
					end
				end
			else
				lastSafePos = root.Position
			end
		end
	end)
end

local function copyText(text: string): boolean
	if typeof(setclipboard) == "function" then
		local ok = pcall(function()
			setclipboard(text)
		end)
		return ok
	end
	return false
end

local function copyCurrentPosition(): (boolean, string)
	local _, _, root = getChar()
	if not root then
		return false, "No Char"
	end
	local pos = root.Position
	local formatted = string.format("CFrame.new(%.2f, %.2f, %.2f)", pos.X, pos.Y, pos.Z)
	local ok = copyText(formatted)
	if not ok then
		return false, "No Clip"
	end
	return true, string.format("Pos: %.1f, %.1f, %.1f", pos.X, pos.Y, pos.Z)
end

local function openDevConsole(): (boolean, string)
	local okCore = pcall(function()
		StarterGui:SetCore("DevConsoleVisible", true)
	end)
	if okCore then
		return true, "Console OK"
	end

	local okVim = pcall(function()
		local vim = game:GetService("VirtualInputManager")
		vim:SendKeyEvent(true, Enum.KeyCode.F9, false, game)
		task.wait(0.05)
		vim:SendKeyEvent(false, Enum.KeyCode.F9, false, game)
	end)
	if okVim then
		return true, "Console F9"
	end

	return false, "Console Blocked"
end

local function loadRemoteTool(urls: { string }, okLabel: string): (boolean, string)
	if typeof(loadstring) ~= "function" then
		return false, "No loadstring"
	end
	local lastErr = "Load failed"
	for _, url in ipairs(urls) do
		local ok, err = pcall(function()
			local src = game:HttpGet(url)
			local fn = assert(loadstring(src))
			fn()
		end)
		if ok then
			return true, okLabel
		end
		lastErr = tostring(err)
	end
	return false, lastErr
end

local FallbackScripts = {
	{
		Title = "Infinite Yield",
		Game = "Universal",
		Script = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source"))()'
	},
	{
		Title = "Cobalt rSpy",
		Game = "Universal",
		Script = 'loadstring(game:HttpGet("https://scriptblox.com/raw/Universal-Script-cobalt-rspy-bad-backup-246112"))()'
	},
	{
		Title = "SimpleSpy V3",
		Game = "Universal",
		Script = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/infyiff/backup/main/SimpleSpyV3/main.lua"))()'
	},
	{
		Title = "Dex Explorer",
		Game = "Universal",
		Script = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/peyton2465/Dex/master/out.lua"))()'
	}
}

local function searchDeltaScripts(query: string, showAll: boolean): (boolean, { { Title: string, Game: string, Script: string } }, string)
	local cleanQ = string.match(query, "^%s*(.-)%s*$") or ""
	local results = {}

	local url = ""
	if showAll or cleanQ == "" then
		url = "https://scriptblox.com/api/script/fetch?page=1&max=30"
	else
		url = "https://scriptblox.com/api/script/search?q=" .. HttpService:UrlEncode(cleanQ) .. "&max=30"
	end

	local okApi, decoded = pcall(function()
		local raw = game:HttpGet(url)
		return HttpService:JSONDecode(raw)
	end)

	if okApi and type(decoded) == "table" and type(decoded.result) == "table" and type(decoded.result.scripts) == "table" then
		for _, item in ipairs(decoded.result.scripts) do
			if type(item) == "table" and type(item.script) == "string" and item.script ~= "" then
				local gameName = (type(item.game) == "table" and type(item.game.name) == "string" and item.game.name) or "Roblox"
				table.insert(results, {
					Title = tostring(item.title or "Script"),
					Game = tostring(gameName),
					Script = item.script
				})
			end
		end
	end

	if #results > 0 then
		return true, results, (showAll and ("All (" .. tostring(#results) .. ")") or ("Found (" .. tostring(#results) .. ")"))
	end

	local lowerQ = string.lower(cleanQ)
	for _, fb in ipairs(FallbackScripts) do
		if showAll or lowerQ == "" or string.find(string.lower(fb.Title), lowerQ, 1, true) or string.find(string.lower(fb.Game), lowerQ, 1, true) then
			table.insert(results, fb)
		end
	end

	if #results > 0 then
		return true, results, ("Local (" .. tostring(#results) .. ")")
	end

	return false, {}, "Not found"
end

local function executeCode(code: string): (boolean, string)
	if code == "" then
		return false, "Empty"
	end
	if typeof(loadstring) ~= "function" then
		return false, "No loadstring"
	end
	local fn, compileErr = loadstring(code)
	if not fn then
		return false, tostring(compileErr)
	end
	local ok, runErr = pcall(fn)
	if not ok then
		return false, tostring(runErr)
	end
	return true, "EXE OK"
end

local parentGui = getGuiParent()
local old = parentGui:FindFirstChild("VanzNotesExecUI")
if old then
	old:Destroy()
end

local Gui = Instance.new("ScreenGui")
Gui.Name = "VanzNotesExecUI"
Gui.ResetOnSpawn = false
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.Parent = parentGui

local function setStatus(msg: string, err: boolean?)
	StatusLbl.Text = msg
	StatusLbl.TextColor3 = err and Color3.fromRGB(190, 35, 45) or Color3.fromRGB(20, 130, 75)
end

-- Skybox Controller & GUI (Tema Putih Senada Notes Executor)
local SkyboxController = {
	CustomSky = nil,
	BackupChildren = {}
}

local function clearCustomSkybox()
	if SkyboxController.CustomSky then
		SkyboxController.CustomSky:Destroy()
		SkyboxController.CustomSky = nil
	end
end

local function applyCustomSkybox(assetIdInput: string): (boolean, string)
	local formatted = normalizeAssetId(assetIdInput)
	if formatted == "" then
		return false, "Asset ID kosong"
	end

	for _, child in ipairs(Lighting:GetChildren()) do
		if child:IsA("Sky") and child.Name ~= "VanzCustomSky" then
			child.Parent = nil
			table.insert(SkyboxController.BackupChildren, child)
		end
	end

	clearCustomSkybox()

	local sky = Instance.new("Sky")
	sky.Name = "VanzCustomSky"
	sky.SkyboxBk = formatted
	sky.SkyboxDn = formatted
	sky.SkyboxFt = formatted
	sky.SkyboxLf = formatted
	sky.SkyboxRt = formatted
	sky.SkyboxUp = formatted
	sky.SunTextureId = formatted
	sky.MoonTextureId = formatted
	sky.Parent = Lighting

	SkyboxController.CustomSky = sky
	return true, "Skybox Applied"
end

local function resetSkybox(): (boolean, string)
	clearCustomSkybox()
	for _, oldSky in ipairs(SkyboxController.BackupChildren) do
		if oldSky then
			oldSky.Parent = Lighting
		end
	end
	table.clear(SkyboxController.BackupChildren)
	return true, "Skybox Reset"
end

local SKY_OPEN_SIZE = UDim2.fromOffset(250, 224)
local SKY_CLOSED_SIZE = UDim2.fromOffset(250, 28)

local SkyWindow = Instance.new("Frame")
SkyWindow.Name = "SkyboxWindow"
SkyWindow.Size = SKY_OPEN_SIZE
SkyWindow.Position = UDim2.new(0.5, -125, 0.5, -112)
SkyWindow.BackgroundColor3 = Color3.fromRGB(244, 246, 250)
SkyWindow.BorderSizePixel = 0
SkyWindow.Visible = false
SkyWindow.Active = true
SkyWindow.Parent = Gui

local SkyStroke = Instance.new("UIStroke")
SkyStroke.Color = Color3.fromRGB(90, 96, 110)
SkyStroke.Thickness = 1
SkyStroke.Parent = SkyWindow

local SkyTopBar = Instance.new("Frame")
SkyTopBar.Size = UDim2.new(1, 0, 0, 28)
SkyTopBar.BackgroundColor3 = Color3.fromRGB(228, 232, 238)
SkyTopBar.BorderSizePixel = 0
SkyTopBar.Parent = SkyWindow

local SkyTitleLbl = Instance.new("TextLabel")
SkyTitleLbl.Size = UDim2.new(1, -54, 1, 0)
SkyTitleLbl.Position = UDim2.fromOffset(8, 0)
SkyTitleLbl.BackgroundTransparency = 1
SkyTitleLbl.Text = "Skybox GUI"
SkyTitleLbl.TextColor3 = Color3.fromRGB(25, 28, 34)
SkyTitleLbl.TextSize = 12
SkyTitleLbl.Font = Enum.Font.GothamBold
SkyTitleLbl.TextXAlignment = Enum.TextXAlignment.Left
SkyTitleLbl.Parent = SkyTopBar

local SkyMinBtn = Instance.new("TextButton")
SkyMinBtn.Size = UDim2.fromOffset(20, 20)
SkyMinBtn.Position = UDim2.new(1, -46, 0.5, -10)
SkyMinBtn.BackgroundColor3 = Color3.fromRGB(210, 215, 224)
SkyMinBtn.Text = "-"
SkyMinBtn.TextColor3 = Color3.fromRGB(20, 24, 30)
SkyMinBtn.TextSize = 12
SkyMinBtn.Font = Enum.Font.GothamBold
SkyMinBtn.Parent = SkyTopBar

local SkyCloseBtn = Instance.new("TextButton")
SkyCloseBtn.Size = UDim2.fromOffset(20, 20)
SkyCloseBtn.Position = UDim2.new(1, -24, 0.5, -10)
SkyCloseBtn.BackgroundColor3 = Color3.fromRGB(205, 65, 75)
SkyCloseBtn.Text = "X"
SkyCloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SkyCloseBtn.TextSize = 10
SkyCloseBtn.Font = Enum.Font.GothamBold
SkyCloseBtn.Parent = SkyTopBar

makeDraggable(SkyWindow, SkyTopBar)

local SkyBody = Instance.new("Frame")
SkyBody.Size = UDim2.new(1, 0, 1, -28)
SkyBody.Position = UDim2.fromOffset(0, 28)
SkyBody.BackgroundTransparency = 1
SkyBody.Parent = SkyWindow

local SkyInput = Instance.new("TextBox")
SkyInput.Size = UDim2.new(1, -16, 0, 28)
SkyInput.Position = UDim2.fromOffset(8, 10)
SkyInput.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
SkyInput.BorderColor3 = Color3.fromRGB(165, 170, 180)
SkyInput.Text = LOADING_ASSET_ID
SkyInput.TextColor3 = Color3.fromRGB(20, 24, 30)
SkyInput.PlaceholderText = "rbxassetid://..."
SkyInput.TextSize = 11
SkyInput.Font = Enum.Font.Code
SkyInput.ClearTextOnFocus = false
SkyInput.TextXAlignment = Enum.TextXAlignment.Left
SkyInput.Parent = SkyBody

local SkyApplyBtn = Instance.new("TextButton")
SkyApplyBtn.Size = UDim2.new(0.5, -11, 0, 28)
SkyApplyBtn.Position = UDim2.fromOffset(8, 46)
SkyApplyBtn.BackgroundColor3 = Color3.fromRGB(205, 218, 240)
SkyApplyBtn.BorderColor3 = Color3.fromRGB(145, 150, 160)
SkyApplyBtn.Text = "APPLY SKY"
SkyApplyBtn.TextColor3 = Color3.fromRGB(20, 24, 30)
SkyApplyBtn.TextSize = 10
SkyApplyBtn.Font = Enum.Font.GothamBold
SkyApplyBtn.Parent = SkyBody

local SkyResetBtn = Instance.new("TextButton")
SkyResetBtn.Size = UDim2.new(0.5, -11, 0, 28)
SkyResetBtn.Position = UDim2.new(0.5, 3, 0, 46)
SkyResetBtn.BackgroundColor3 = Color3.fromRGB(220, 224, 232)
SkyResetBtn.BorderColor3 = Color3.fromRGB(145, 150, 160)
SkyResetBtn.Text = "RESET SKY"
SkyResetBtn.TextColor3 = Color3.fromRGB(20, 24, 30)
SkyResetBtn.TextSize = 10
SkyResetBtn.Font = Enum.Font.GothamBold
SkyResetBtn.Parent = SkyBody

local SkyPresetLbl = Instance.new("TextLabel")
SkyPresetLbl.Size = UDim2.new(1, -16, 0, 18)
SkyPresetLbl.Position = UDim2.fromOffset(8, 82)
SkyPresetLbl.BackgroundTransparency = 1
SkyPresetLbl.Text = "Quick Asset:"
SkyPresetLbl.TextColor3 = Color3.fromRGB(60, 66, 78)
SkyPresetLbl.TextSize = 10
SkyPresetLbl.Font = Enum.Font.GothamBold
SkyPresetLbl.TextXAlignment = Enum.TextXAlignment.Left
SkyPresetLbl.Parent = SkyBody

local SkyPresetBtn = Instance.new("TextButton")
SkyPresetBtn.Size = UDim2.new(1, -16, 0, 26)
SkyPresetBtn.Position = UDim2.fromOffset(8, 102)
SkyPresetBtn.BackgroundColor3 = Color3.fromRGB(205, 232, 218)
SkyPresetBtn.BorderColor3 = Color3.fromRGB(145, 150, 160)
SkyPresetBtn.Text = "Use Notes Icon (10149736886)"
SkyPresetBtn.TextColor3 = Color3.fromRGB(20, 24, 30)
SkyPresetBtn.TextSize = 10
SkyPresetBtn.Font = Enum.Font.GothamBold
SkyPresetBtn.Parent = SkyBody

local SkyInfoLbl = Instance.new("TextLabel")
SkyInfoLbl.Size = UDim2.new(1, -16, 0, 42)
SkyInfoLbl.Position = UDim2.fromOffset(8, 136)
SkyInfoLbl.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
SkyInfoLbl.BorderColor3 = Color3.fromRGB(165, 170, 180)
SkyInfoLbl.Text = "Status: Ready"
SkyInfoLbl.TextColor3 = Color3.fromRGB(20, 130, 75)
SkyInfoLbl.TextSize = 10
SkyInfoLbl.Font = Enum.Font.GothamBold
SkyInfoLbl.TextWrapped = true
SkyInfoLbl.Parent = SkyBody

local skyMinimized = false
SkyMinBtn.MouseButton1Click:Connect(function()
	skyMinimized = not skyMinimized
	SkyBody.Visible = not skyMinimized
	SkyWindow.Size = skyMinimized and SKY_CLOSED_SIZE or SKY_OPEN_SIZE
	SkyMinBtn.Text = skyMinimized and "+" or "-"
end)

SkyCloseBtn.MouseButton1Click:Connect(function()
	SkyWindow.Visible = false
end)

SkyApplyBtn.MouseButton1Click:Connect(function()
	local ok, msg = applyCustomSkybox(SkyInput.Text)
	SkyInfoLbl.Text = msg
	SkyInfoLbl.TextColor3 = ok and Color3.fromRGB(20, 130, 75) or Color3.fromRGB(190, 35, 45)
	setStatus(msg, not ok)
end)

SkyResetBtn.MouseButton1Click:Connect(function()
	local ok, msg = resetSkybox()
	SkyInfoLbl.Text = msg
	SkyInfoLbl.TextColor3 = Color3.fromRGB(20, 130, 75)
	setStatus(msg, not ok)
end)

SkyPresetBtn.MouseButton1Click:Connect(function()
	SkyInput.Text = LOADING_ASSET_ID
	local ok, msg = applyCustomSkybox(LOADING_ASSET_ID)
	SkyInfoLbl.Text = msg
	SkyInfoLbl.TextColor3 = ok and Color3.fromRGB(20, 130, 75) or Color3.fromRGB(190, 35, 45)
	setStatus(msg, not ok)
end)

local function openSkyboxGui(): (boolean, string)
	SkyWindow.Visible = true
	skyMinimized = false
	SkyBody.Visible = true
	SkyWindow.Size = SKY_OPEN_SIZE
	SkyMinBtn.Text = "-"
	return true, "Skybox GUI OK"
end

-- Modular Plasma AK-47 Visual + Camera-Aligned SHOT System
local PlasmaAK = {
	Model = nil :: Model?,
	MuzzlePart = nil :: BasePart?,
	FollowConn = nil :: RBXScriptConnection?,
	ShotGui = nil :: Frame?,
	ShotCooldown = 0,
	RecoilOffset = 0
}

local function destroyPlasmaAK()
	if PlasmaAK.FollowConn then
		PlasmaAK.FollowConn:Disconnect()
		PlasmaAK.FollowConn = nil
	end
	if PlasmaAK.Model then
		PlasmaAK.Model:Destroy()
		PlasmaAK.Model = nil
		PlasmaAK.MuzzlePart = nil
	end
	if PlasmaAK.ShotGui then
		PlasmaAK.ShotGui:Destroy()
		PlasmaAK.ShotGui = nil
	end
end

local function createPart(parent: Instance, name: string, size: Vector3, color: Color3, material: Enum.Material, transparency: number?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material
	p.Transparency = transparency or 0
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function buildModularPlasmaAK(): (Model, BasePart)
	local folder = workspace:FindFirstChild("VanzPlasmaAKFolder")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "VanzPlasmaAKFolder"
		folder.Parent = workspace
	end

	local model = Instance.new("Model")
	model.Name = "PlasmaAK47_Visual"
	model.Parent = folder

	local hullColor = Color3.fromRGB(238, 242, 248)
	local trimColor = Color3.fromRGB(36, 44, 58)
	local plasmaColor = Color3.fromRGB(0, 210, 255)
	local plasmaCore = Color3.fromRGB(160, 245, 255)

	-- Modular Sections (relatif terhadap root receiver di CFrame.new(0, 0, 0), arah depan ke -Z)
	local receiver = createPart(model, "Receiver", Vector3.new(0.24, 0.34, 1.35), hullColor, Enum.Material.SmoothPlastic)
	local topCover = createPart(model, "TopDustCover", Vector3.new(0.22, 0.10, 1.22), trimColor, Enum.Material.Metal)
	local plasmaCoil = createPart(model, "PlasmaCoil", Vector3.new(0.10, 0.08, 1.05), plasmaColor, Enum.Material.Neon)
	local handguard = createPart(model, "Handguard", Vector3.new(0.26, 0.24, 0.95), trimColor, Enum.Material.Metal)
	local sideRailL = createPart(model, "PlasmaRailL", Vector3.new(0.04, 0.09, 0.85), plasmaColor, Enum.Material.Neon)
	local sideRailR = createPart(model, "PlasmaRailR", Vector3.new(0.04, 0.09, 0.85), plasmaColor, Enum.Material.Neon)
	local barrel = createPart(model, "PlasmaBarrel", Vector3.new(0.11, 0.11, 0.85), trimColor, Enum.Material.Metal)
	local muzzle = createPart(model, "PlasmaMuzzle", Vector3.new(0.16, 0.16, 0.22), plasmaColor, Enum.Material.Neon)
	local magazine = createPart(model, "PlasmaMag", Vector3.new(0.18, 0.62, 0.34), trimColor, Enum.Material.Metal)
	local magGlow = createPart(model, "PlasmaMagGlow", Vector3.new(0.20, 0.38, 0.12), plasmaCore, Enum.Material.Neon)
	local stock = createPart(model, "PlasmaStock", Vector3.new(0.20, 0.32, 0.78), hullColor, Enum.Material.SmoothPlastic)
	local grip = createPart(model, "PlasmaGrip", Vector3.new(0.16, 0.38, 0.22), trimColor, Enum.Material.Metal)
	local sight = createPart(model, "HoloSight", Vector3.new(0.18, 0.14, 0.24), plasmaColor, Enum.Material.Neon, 0.15)

	local partsLayout = {
		{ part = receiver, offset = CFrame.new(0, 0, 0) },
		{ part = topCover, offset = CFrame.new(0, 0.20, -0.04) },
		{ part = plasmaCoil, offset = CFrame.new(0, 0.26, -0.08) },
		{ part = handguard, offset = CFrame.new(0, -0.02, -1.05) },
		{ part = sideRailL, offset = CFrame.new(-0.14, 0.01, -1.05) },
		{ part = sideRailR, offset = CFrame.new(0.14, 0.01, -1.05) },
		{ part = barrel, offset = CFrame.new(0, 0.02, -1.85) },
		{ part = muzzle, offset = CFrame.new(0, 0.02, -2.32) },
		{ part = magazine, offset = CFrame.new(0, -0.42, -0.35) * CFrame.Angles(math.rad(-18), 0, 0) },
		{ part = magGlow, offset = CFrame.new(0, -0.42, -0.35) * CFrame.Angles(math.rad(-18), 0, 0) },
		{ part = stock, offset = CFrame.new(0, -0.06, 1.02) * CFrame.Angles(math.rad(6), 0, 0) },
		{ part = grip, offset = CFrame.new(0, -0.32, 0.38) * CFrame.Angles(math.rad(-22), 0, 0) },
		{ part = sight, offset = CFrame.new(0, 0.31, -0.18) }
	}

	model.PrimaryPart = receiver

	local function updateAssembly(baseCF: CFrame)
		for _, entry in ipairs(partsLayout) do
			entry.part.CFrame = baseCF * entry.offset
		end
	end

	model:SetAttribute("HasLayout", true)
	(model :: any).UpdateLayout = updateAssembly
	updateAssembly(CFrame.new(0, 5, 0))

	return model, muzzle
end

local function firePlasmaFromCamera()
	if os.clock() < PlasmaAK.ShotCooldown then
		return
	end
	PlasmaAK.ShotCooldown = os.clock() + 0.14

	local cam = workspace.CurrentCamera
	if not cam then
		return
	end

	local camCF = cam.CFrame
	local aimOrigin = camCF.Position
	local aimDir = camCF.LookVector.Unit

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	local ignoreList = {}
	if LocalPlayer.Character then
		table.insert(ignoreList, LocalPlayer.Character)
	end
	if PlasmaAK.Model then
		table.insert(ignoreList, PlasmaAK.Model)
	end
	local akFolder = workspace:FindFirstChild("VanzPlasmaAKFolder")
	if akFolder then
		table.insert(ignoreList, akFolder)
	end
	rayParams.FilterDescendantsInstances = ignoreList

	local hitResult = workspace:Raycast(aimOrigin, aimDir * 450, rayParams)
	local targetPos = hitResult and hitResult.Position or (aimOrigin + (aimDir * 450))

	local startPos = (PlasmaAK.MuzzlePart and PlasmaAK.MuzzlePart.Position) or (aimOrigin + (aimDir * 2.5) + Vector3.new(0, -0.25, 0))
	local delta = targetPos - startPos
	local dist = math.max(delta.Magnitude, 0.2)
	local midCF = CFrame.lookAt((startPos + targetPos) * 0.5, targetPos)

	local bolt = Instance.new("Part")
	bolt.Name = "PlasmaBolt"
	bolt.Size = Vector3.new(0.14, 0.14, math.min(dist, 12))
	bolt.CFrame = CFrame.lookAt(startPos, targetPos)
	bolt.Color = Color3.fromRGB(0, 215, 255)
	bolt.Material = Enum.Material.Neon
	bolt.Anchored = true
	bolt.CanCollide = false
	bolt.CanTouch = false
	bolt.CanQuery = false
	bolt.CastShadow = false
	bolt.Parent = workspace

	local beam = Instance.new("Part")
	beam.Name = "PlasmaTracer"
	beam.Size = Vector3.new(0.06, 0.06, dist)
	beam.CFrame = midCF
	beam.Color = Color3.fromRGB(145, 240, 255)
	beam.Material = Enum.Material.Neon
	beam.Transparency = 0.35
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanTouch = false
	beam.CanQuery = false
	beam.CastShadow = false
	beam.Parent = workspace

	if PlasmaAK.MuzzlePart then
		local origColor = PlasmaAK.MuzzlePart.Color
		PlasmaAK.MuzzlePart.Color = Color3.fromRGB(220, 255, 255)
		task.delay(0.06, function()
			if PlasmaAK.MuzzlePart then
				PlasmaAK.MuzzlePart.Color = origColor
			end
		end)
	end

	PlasmaAK.RecoilOffset = 0.24

	local tween = TweenService:Create(bolt, TweenInfo.new(0.14, Enum.EasingStyle.Linear), {
		Position = targetPos,
		Transparency = 0.65
	})
	tween:Play()

	Debris:AddItem(bolt, 0.16)
	Debris:AddItem(beam, 0.09)
end

local function createShotButtonGui()
	if PlasmaAK.ShotGui then
		PlasmaAK.ShotGui:Destroy()
		PlasmaAK.ShotGui = nil
	end

	local panel = Instance.new("Frame")
	panel.Name = "PlasmaShotPanel"
	panel.Size = UDim2.fromOffset(108, 52)
	panel.Position = UDim2.new(1, -124, 0.65, -26)
	panel.BackgroundColor3 = Color3.fromRGB(244, 246, 250)
	panel.BorderSizePixel = 0
	panel.Active = true
	panel.Parent = Gui

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(90, 96, 110)
	stroke.Thickness = 1
	stroke.Parent = panel

	local dragStrip = Instance.new("Frame")
	dragStrip.Size = UDim2.new(1, 0, 0, 14)
	dragStrip.BackgroundColor3 = Color3.fromRGB(228, 232, 238)
	dragStrip.BorderSizePixel = 0
	dragStrip.Parent = panel

	local dragLbl = Instance.new("TextLabel")
	dragLbl.Size = UDim2.new(1, 0, 1, 0)
	dragLbl.BackgroundTransparency = 1
	dragLbl.Text = "AK47 CAM"
	dragLbl.TextColor3 = Color3.fromRGB(25, 28, 34)
	dragLbl.TextSize = 9
	dragLbl.Font = Enum.Font.GothamBold
	dragLbl.Parent = dragStrip

	makeDraggable(panel, dragStrip)

	local shotBtn = Instance.new("TextButton")
	shotBtn.Name = "ShotBtn"
	shotBtn.Size = UDim2.new(1, -8, 0, 30)
	shotBtn.Position = UDim2.fromOffset(4, 18)
	shotBtn.BackgroundColor3 = Color3.fromRGB(45, 110, 215)
	shotBtn.BorderColor3 = Color3.fromRGB(25, 28, 34)
	shotBtn.Text = "SHOT"
	shotBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	shotBtn.TextSize = 12
	shotBtn.Font = Enum.Font.GothamBold
	shotBtn.Parent = panel

	shotBtn.MouseButton1Click:Connect(function()
		firePlasmaFromCamera()
	end)

	PlasmaAK.ShotGui = panel
end

local function spawnPlasmaAK(): (boolean, string)
	destroyPlasmaAK()

	local model, muzzle = buildModularPlasmaAK()
	PlasmaAK.Model = model
	PlasmaAK.MuzzlePart = muzzle
	createShotButtonGui()

	PlasmaAK.FollowConn = RunService.RenderStepped:Connect(function(dt: number)
		local cam = workspace.CurrentCamera
		if not cam or not PlasmaAK.Model then
			return
		end

		if PlasmaAK.RecoilOffset > 0 then
			PlasmaAK.RecoilOffset = math.max(0, PlasmaAK.RecoilOffset - (dt * 1.4))
		end

		-- Posisi visual relatif ke arah pandang kamera
		local camCF = cam.CFrame
		local gunAnchor = camCF
			* CFrame.new(1.15, -0.68, -2.55 + PlasmaAK.RecoilOffset)
			* CFrame.Angles(math.rad(-2), math.rad(2), 0)

		local updateFn = (PlasmaAK.Model :: any).UpdateLayout
		if typeof(updateFn) == "function" then
			updateFn(gunAnchor)
		end
	end)

	return true, "Plasma AK47 Spawned"
end

-- Main Notes Executor UI
local LoadingFrame = Instance.new("Frame")
LoadingFrame.Name = "LoadingFrame"
LoadingFrame.Size = UDim2.fromOffset(380, 110)
LoadingFrame.Position = UDim2.new(0.5, -190, 0.5, -55)
LoadingFrame.BackgroundColor3 = Color3.fromRGB(244, 246, 250)
LoadingFrame.BorderSizePixel = 0
LoadingFrame.Parent = Gui

local LoadStroke = Instance.new("UIStroke")
LoadStroke.Color = Color3.fromRGB(90, 96, 110)
LoadStroke.Thickness = 1
LoadStroke.Parent = LoadingFrame

local LoadIcon = Instance.new("ImageLabel")
LoadIcon.Name = "LoadIcon"
LoadIcon.Size = UDim2.fromOffset(56, 56)
LoadIcon.Position = UDim2.new(0, 12, 0.5, -34)
LoadIcon.BackgroundColor3 = Color3.fromRGB(228, 232, 238)
LoadIcon.BorderColor3 = Color3.fromRGB(165, 170, 180)
LoadIcon.Image = LOADING_ASSET_ID
LoadIcon.ScaleType = Enum.ScaleType.Crop
LoadIcon.Parent = LoadingFrame

local LoadBrandTitle = Instance.new("TextLabel")
LoadBrandTitle.Name = "LoadBrandTitle"
LoadBrandTitle.Size = UDim2.new(1, -144, 0, 32)
LoadBrandTitle.Position = UDim2.new(0, 74, 0.5, -22)
LoadBrandTitle.BackgroundTransparency = 1
LoadBrandTitle.Text = "Notes Executor - @RyyJlawlliet"
LoadBrandTitle.TextColor3 = Color3.fromRGB(25, 28, 34)
LoadBrandTitle.TextSize = 12
LoadBrandTitle.Font = Enum.Font.GothamBold
LoadBrandTitle.TextXAlignment = Enum.TextXAlignment.Center
LoadBrandTitle.TextYAlignment = Enum.TextYAlignment.Center
LoadBrandTitle.Parent = LoadingFrame

local LoadPercentLbl = Instance.new("TextLabel")
LoadPercentLbl.Name = "LoadPercentLbl"
LoadPercentLbl.Size = UDim2.new(0, 58, 0, 32)
LoadPercentLbl.Position = UDim2.new(1, -66, 0.5, -22)
LoadPercentLbl.BackgroundTransparency = 1
LoadPercentLbl.Text = "0%"
LoadPercentLbl.TextColor3 = Color3.fromRGB(20, 130, 75)
LoadPercentLbl.TextSize = 13
LoadPercentLbl.Font = Enum.Font.GothamBold
LoadPercentLbl.TextXAlignment = Enum.TextXAlignment.Right
LoadPercentLbl.TextYAlignment = Enum.TextYAlignment.Center
LoadPercentLbl.Parent = LoadingFrame

local LoadBarBg = Instance.new("Frame")
LoadBarBg.Size = UDim2.new(1, -24, 0, 10)
LoadBarBg.Position = UDim2.new(0, 12, 1, -20)
LoadBarBg.BackgroundColor3 = Color3.fromRGB(220, 224, 232)
LoadBarBg.BorderSizePixel = 0
LoadBarBg.Parent = LoadingFrame

local LoadBarFill = Instance.new("Frame")
LoadBarFill.Size = UDim2.new(0, 0, 1, 0)
LoadBarFill.BackgroundColor3 = Color3.fromRGB(45, 110, 215)
LoadBarFill.BorderSizePixel = 0
LoadBarFill.Parent = LoadBarBg

local Main = Instance.new("Frame")
Main.Size = UDim2.fromOffset(540, 310)
Main.Position = UDim2.new(0.5, -270, 0.5, -155)
Main.BackgroundColor3 = Color3.fromRGB(244, 246, 250)
Main.BorderSizePixel = 0
Main.Visible = false
Main.Parent = Gui

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(90, 96, 110)
MainStroke.Thickness = 1
MainStroke.Parent = Main

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 28)
TopBar.BackgroundColor3 = Color3.fromRGB(228, 232, 238)
TopBar.BorderSizePixel = 0
TopBar.Parent = Main

local TitleLbl = Instance.new("TextLabel")
TitleLbl.Size = UDim2.new(0.5, 0, 1, 0)
TitleLbl.Position = UDim2.fromOffset(10, 0)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Text = "Notes Executor | @RyyJlawlliet"
TitleLbl.TextColor3 = Color3.fromRGB(25, 28, 34)
TitleLbl.TextSize = 12
TitleLbl.Font = Enum.Font.GothamBold
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
TitleLbl.Parent = TopBar

local StatusLbl = Instance.new("TextLabel")
StatusLbl.Size = UDim2.new(0.35, 0, 1, 0)
StatusLbl.Position = UDim2.new(0.5, 0, 0, 0)
StatusLbl.BackgroundTransparency = 1
StatusLbl.Text = "Ready"
StatusLbl.TextColor3 = Color3.fromRGB(20, 130, 75)
StatusLbl.TextSize = 11
StatusLbl.Font = Enum.Font.GothamBold
StatusLbl.TextXAlignment = Enum.TextXAlignment.Right
StatusLbl.Parent = TopBar

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.fromOffset(24, 20)
MinBtn.Position = UDim2.new(1, -54, 0.5, -10)
MinBtn.BackgroundColor3 = Color3.fromRGB(210, 215, 224)
MinBtn.Text = "-"
MinBtn.TextColor3 = Color3.fromRGB(20, 20, 20)
MinBtn.TextSize = 12
MinBtn.Font = Enum.Font.GothamBold
MinBtn.Parent = TopBar

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.fromOffset(24, 20)
CloseBtn.Position = UDim2.new(1, -28, 0.5, -10)
CloseBtn.BackgroundColor3 = Color3.fromRGB(205, 65, 75)
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.TextSize = 11
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.Parent = TopBar

makeDraggable(Main, TopBar)

local Body = Instance.new("Frame")
Body.Size = UDim2.new(1, 0, 1, -28)
Body.Position = UDim2.fromOffset(0, 28)
Body.BackgroundTransparency = 1
Body.Parent = Main

local NoteListScroll = Instance.new("ScrollingFrame")
NoteListScroll.Size = UDim2.new(0, 115, 1, -44)
NoteListScroll.Position = UDim2.fromOffset(8, 8)
NoteListScroll.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
NoteListScroll.BorderColor3 = Color3.fromRGB(165, 170, 180)
NoteListScroll.ScrollBarThickness = 3
NoteListScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
NoteListScroll.Parent = Body

local ListLayout = Instance.new("UIListLayout", NoteListScroll)
ListLayout.Padding = UDim.new(0, 4)

local NewNoteBtn = Instance.new("TextButton")
NewNoteBtn.Size = UDim2.new(0, 115, 0, 28)
NewNoteBtn.Position = UDim2.new(0, 8, 1, -34)
NewNoteBtn.BackgroundColor3 = Color3.fromRGB(220, 224, 232)
NewNoteBtn.BorderColor3 = Color3.fromRGB(145, 150, 160)
NewNoteBtn.Text = "+ NEW"
NewNoteBtn.TextColor3 = Color3.fromRGB(25, 28, 34)
NewNoteBtn.TextSize = 11
NewNoteBtn.Font = Enum.Font.GothamBold
NewNoteBtn.Parent = Body

local NoteTitleBox = Instance.new("TextBox")
NoteTitleBox.Size = UDim2.new(1, -225, 0, 24)
NoteTitleBox.Position = UDim2.fromOffset(131, 8)
NoteTitleBox.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
NoteTitleBox.BorderColor3 = Color3.fromRGB(165, 170, 180)
NoteTitleBox.TextColor3 = Color3.fromRGB(20, 24, 30)
NoteTitleBox.PlaceholderText = "Note title..."
NoteTitleBox.TextSize = 11
NoteTitleBox.Font = Enum.Font.GothamBold
NoteTitleBox.ClearTextOnFocus = false
NoteTitleBox.TextXAlignment = Enum.TextXAlignment.Left
NoteTitleBox.Parent = Body

local EditorScroll = Instance.new("ScrollingFrame")
EditorScroll.Size = UDim2.new(1, -225, 1, -46)
EditorScroll.Position = UDim2.fromOffset(131, 38)
EditorScroll.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
EditorScroll.BorderColor3 = Color3.fromRGB(165, 170, 180)
EditorScroll.ScrollBarThickness = 4
EditorScroll.CanvasSize = UDim2.new(0, 0, 0, 220)
EditorScroll.Parent = Body

local CodeBox = Instance.new("TextBox")
CodeBox.Size = UDim2.new(1, -10, 1, 0)
CodeBox.Position = UDim2.fromOffset(5, 0)
CodeBox.BackgroundTransparency = 1
CodeBox.TextColor3 = Color3.fromRGB(20, 24, 30)
CodeBox.PlaceholderText = "Type or paste your Lua script here..."
CodeBox.TextSize = 12
CodeBox.Font = Enum.Font.Code
CodeBox.MultiLine = true
CodeBox.ClearTextOnFocus = false
CodeBox.TextWrapped = true
CodeBox.TextXAlignment = Enum.TextXAlignment.Left
CodeBox.TextYAlignment = Enum.TextYAlignment.Top
CodeBox.Parent = EditorScroll

CodeBox:GetPropertyChangedSignal("TextBounds"):Connect(function()
	EditorScroll.CanvasSize = UDim2.new(0, 0, 0, math.max(EditorScroll.AbsoluteSize.Y, CodeBox.TextBounds.Y + 24))
end)

local function makeSideBtn(text: string, yOffset: number, height: number, bg: Color3, fg: Color3): TextButton
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 82, 0, height)
	btn.Position = UDim2.new(1, -90, 0, yOffset)
	btn.BackgroundColor3 = bg
	btn.BorderColor3 = Color3.fromRGB(145, 150, 160)
	btn.Text = text
	btn.TextColor3 = fg
	btn.TextSize = 10
	btn.Font = Enum.Font.GothamBold
	btn.Parent = Body
	return btn
end

local ExeBtn = makeSideBtn("EXE", 8, 34, Color3.fromRGB(220, 224, 232), Color3.fromRGB(20, 24, 30))
local SaveBtn = makeSideBtn("SAVE", 46, 34, Color3.fromRGB(220, 224, 232), Color3.fromRGB(20, 24, 30))
local CopyBtn = makeSideBtn("COPY", 84, 34, Color3.fromRGB(220, 224, 232), Color3.fromRGB(20, 24, 30))
local ClearBtn = makeSideBtn("CLEAR", 122, 34, Color3.fromRGB(220, 224, 232), Color3.fromRGB(20, 24, 30))
local CommandsBtn = makeSideBtn("+ CMD", 160, 34, Color3.fromRGB(205, 218, 240), Color3.fromRGB(20, 24, 30))
local ScriptsBtn = makeSideBtn("+ SCR", 198, 34, Color3.fromRGB(205, 232, 218), Color3.fromRGB(20, 24, 30))

local CMD_OPEN_SIZE = UDim2.fromOffset(210, 260)
local CMD_CLOSED_SIZE = UDim2.fromOffset(210, 28)

local CmdDrawer = Instance.new("Frame")
CmdDrawer.Name = "CmdDrawer"
CmdDrawer.Size = CMD_OPEN_SIZE
CmdDrawer.Position = UDim2.new(0.5, 276, 0.5, -130)
CmdDrawer.BackgroundColor3 = Color3.fromRGB(244, 246, 250)
CmdDrawer.BorderSizePixel = 0
CmdDrawer.Visible = false
CmdDrawer.Parent = Gui

local CmdStroke = Instance.new("UIStroke")
CmdStroke.Color = Color3.fromRGB(90, 96, 110)
CmdStroke.Thickness = 1
CmdStroke.Parent = CmdDrawer

local CmdHeader = Instance.new("Frame")
CmdHeader.Size = UDim2.new(1, 0, 0, 28)
CmdHeader.BackgroundColor3 = Color3.fromRGB(228, 232, 238)
CmdHeader.BorderSizePixel = 0
CmdHeader.Parent = CmdDrawer

local CmdHeaderTitle = Instance.new("TextLabel")
CmdHeaderTitle.Size = UDim2.new(1, -54, 1, 0)
CmdHeaderTitle.Position = UDim2.fromOffset(8, 0)
CmdHeaderTitle.BackgroundTransparency = 1
CmdHeaderTitle.Text = "Commands"
CmdHeaderTitle.TextColor3 = Color3.fromRGB(25, 28, 34)
CmdHeaderTitle.TextSize = 12
CmdHeaderTitle.Font = Enum.Font.GothamBold
CmdHeaderTitle.TextXAlignment = Enum.TextXAlignment.Left
CmdHeaderTitle.Parent = CmdHeader

local CmdToggleBtn = Instance.new("TextButton")
CmdToggleBtn.Size = UDim2.fromOffset(20, 20)
CmdToggleBtn.Position = UDim2.new(1, -46, 0.5, -10)
CmdToggleBtn.BackgroundColor3 = Color3.fromRGB(210, 215, 224)
CmdToggleBtn.Text = "-"
CmdToggleBtn.TextColor3 = Color3.fromRGB(20, 24, 30)
CmdToggleBtn.TextSize = 12
CmdToggleBtn.Font = Enum.Font.GothamBold
CmdToggleBtn.Parent = CmdHeader

local CmdClose = Instance.new("TextButton")
CmdClose.Size = UDim2.fromOffset(20, 20)
CmdClose.Position = UDim2.new(1, -24, 0.5, -10)
CmdClose.BackgroundColor3 = Color3.fromRGB(205, 65, 75)
CmdClose.Text = "X"
CmdClose.TextColor3 = Color3.fromRGB(255, 255, 255)
CmdClose.TextSize = 10
CmdClose.Font = Enum.Font.GothamBold
CmdClose.Parent = CmdHeader

makeDraggable(CmdDrawer, CmdHeader)

local CmdBody = Instance.new("Frame")
CmdBody.Size = UDim2.new(1, 0, 1, -28)
CmdBody.Position = UDim2.fromOffset(0, 28)
CmdBody.BackgroundTransparency = 1
CmdBody.Parent = CmdDrawer

local CmdInput = Instance.new("TextBox")
CmdInput.Size = UDim2.new(1, -68, 0, 24)
CmdInput.Position = UDim2.fromOffset(8, 4)
CmdInput.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
CmdInput.BorderColor3 = Color3.fromRGB(165, 170, 180)
CmdInput.TextColor3 = Color3.fromRGB(20, 24, 30)
CmdInput.PlaceholderText = "/speed 50"
CmdInput.TextSize = 11
CmdInput.Font = Enum.Font.Code
CmdInput.ClearTextOnFocus = false
CmdInput.TextXAlignment = Enum.TextXAlignment.Left
CmdInput.Parent = CmdBody

local CmdRunBtn = Instance.new("TextButton")
CmdRunBtn.Size = UDim2.fromOffset(52, 24)
CmdRunBtn.Position = UDim2.new(1, -56, 0, 4)
CmdRunBtn.BackgroundColor3 = Color3.fromRGB(220, 224, 232)
CmdRunBtn.BorderColor3 = Color3.fromRGB(145, 150, 160)
CmdRunBtn.Text = "RUN"
CmdRunBtn.TextColor3 = Color3.fromRGB(20, 24, 30)
CmdRunBtn.TextSize = 10
CmdRunBtn.Font = Enum.Font.GothamBold
CmdRunBtn.Parent = CmdBody

local CmdScroll = Instance.new("ScrollingFrame")
CmdScroll.Size = UDim2.new(1, -16, 1, -36)
CmdScroll.Position = UDim2.fromOffset(8, 32)
CmdScroll.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
CmdScroll.BorderColor3 = Color3.fromRGB(165, 170, 180)
CmdScroll.ScrollBarThickness = 3
CmdScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
CmdScroll.Parent = CmdBody

local CmdLayout = Instance.new("UIListLayout", CmdScroll)
CmdLayout.Padding = UDim.new(0, 4)

local SCR_OPEN_SIZE = UDim2.fromOffset(230, 280)
local SCR_CLOSED_SIZE = UDim2.fromOffset(230, 28)

local ScriptDrawer = Instance.new("Frame")
ScriptDrawer.Name = "ScriptDrawer"
ScriptDrawer.Size = SCR_OPEN_SIZE
ScriptDrawer.Position = UDim2.new(0.5, -492, 0.5, -140)
ScriptDrawer.BackgroundColor3 = Color3.fromRGB(244, 246, 250)
ScriptDrawer.BorderSizePixel = 0
ScriptDrawer.Visible = false
ScriptDrawer.Parent = Gui

local ScriptStroke = Instance.new("UIStroke")
ScriptStroke.Color = Color3.fromRGB(90, 96, 110)
ScriptStroke.Thickness = 1
ScriptStroke.Parent = ScriptDrawer

local ScriptHeader = Instance.new("Frame")
ScriptHeader.Size = UDim2.new(1, 0, 0, 28)
ScriptHeader.BackgroundColor3 = Color3.fromRGB(228, 232, 238)
ScriptHeader.BorderSizePixel = 0
ScriptHeader.Parent = ScriptDrawer

local ScriptHeaderTitle = Instance.new("TextLabel")
ScriptHeaderTitle.Size = UDim2.new(1, -54, 1, 0)
ScriptHeaderTitle.Position = UDim2.fromOffset(8, 0)
ScriptHeaderTitle.BackgroundTransparency = 1
ScriptHeaderTitle.Text = "Delta Script Finder"
ScriptHeaderTitle.TextColor3 = Color3.fromRGB(25, 28, 34)
ScriptHeaderTitle.TextSize = 12
ScriptHeaderTitle.Font = Enum.Font.GothamBold
ScriptHeaderTitle.TextXAlignment = Enum.TextXAlignment.Left
ScriptHeaderTitle.Parent = ScriptHeader

local ScriptToggleBtn = Instance.new("TextButton")
ScriptToggleBtn.Size = UDim2.fromOffset(20, 20)
ScriptToggleBtn.Position = UDim2.new(1, -46, 0.5, -10)
ScriptToggleBtn.BackgroundColor3 = Color3.fromRGB(210, 215, 224)
ScriptToggleBtn.Text = "-"
ScriptToggleBtn.TextColor3 = Color3.fromRGB(20, 24, 30)
ScriptToggleBtn.TextSize = 12
ScriptToggleBtn.Font = Enum.Font.GothamBold
ScriptToggleBtn.Parent = ScriptHeader

local ScriptClose = Instance.new("TextButton")
ScriptClose.Size = UDim2.fromOffset(20, 20)
ScriptClose.Position = UDim2.new(1, -24, 0.5, -10)
ScriptClose.BackgroundColor3 = Color3.fromRGB(205, 65, 75)
ScriptClose.Text = "X"
ScriptClose.TextColor3 = Color3.fromRGB(255, 255, 255)
ScriptClose.TextSize = 10
ScriptClose.Font = Enum.Font.GothamBold
ScriptClose.Parent = ScriptHeader

makeDraggable(ScriptDrawer, ScriptHeader)

local ScriptBody = Instance.new("Frame")
ScriptBody.Size = UDim2.new(1, 0, 1, -28)
ScriptBody.Position = UDim2.fromOffset(0, 28)
ScriptBody.BackgroundTransparency = 1
ScriptBody.Parent = ScriptDrawer

local ScriptQueryBox = Instance.new("TextBox")
ScriptQueryBox.Size = UDim2.new(1, -72, 0, 24)
ScriptQueryBox.Position = UDim2.fromOffset(8, 4)
ScriptQueryBox.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
ScriptQueryBox.BorderColor3 = Color3.fromRGB(165, 170, 180)
ScriptQueryBox.TextColor3 = Color3.fromRGB(20, 24, 30)
ScriptQueryBox.PlaceholderText = "Tulis script pilihan..."
ScriptQueryBox.TextSize = 11
ScriptQueryBox.Font = Enum.Font.Gotham
ScriptQueryBox.ClearTextOnFocus = false
ScriptQueryBox.TextXAlignment = Enum.TextXAlignment.Left
ScriptQueryBox.Parent = ScriptBody

local ScriptSearchBtn = Instance.new("TextButton")
ScriptSearchBtn.Size = UDim2.fromOffset(56, 24)
ScriptSearchBtn.Position = UDim2.new(1, -60, 0, 4)
ScriptSearchBtn.BackgroundColor3 = Color3.fromRGB(205, 218, 240)
ScriptSearchBtn.BorderColor3 = Color3.fromRGB(145, 150, 160)
ScriptSearchBtn.Text = "SEARCH"
ScriptSearchBtn.TextColor3 = Color3.fromRGB(20, 24, 30)
ScriptSearchBtn.TextSize = 10
ScriptSearchBtn.Font = Enum.Font.GothamBold
ScriptSearchBtn.Parent = ScriptBody

local ShowAllScriptBtn = Instance.new("TextButton")
ShowAllScriptBtn.Size = UDim2.new(1, -16, 0, 24)
ShowAllScriptBtn.Position = UDim2.fromOffset(8, 32)
ShowAllScriptBtn.BackgroundColor3 = Color3.fromRGB(205, 232, 218)
ShowAllScriptBtn.BorderColor3 = Color3.fromRGB(145, 150, 160)
ShowAllScriptBtn.Text = "Show All Script"
ShowAllScriptBtn.TextColor3 = Color3.fromRGB(20, 24, 30)
ShowAllScriptBtn.TextSize = 11
ShowAllScriptBtn.Font = Enum.Font.GothamBold
ShowAllScriptBtn.Parent = ScriptBody

local ScriptResultsScroll = Instance.new("ScrollingFrame")
ScriptResultsScroll.Size = UDim2.new(1, -16, 1, -64)
ScriptResultsScroll.Position = UDim2.fromOffset(8, 60)
ScriptResultsScroll.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
ScriptResultsScroll.BorderColor3 = Color3.fromRGB(165, 170, 180)
ScriptResultsScroll.ScrollBarThickness = 3
ScriptResultsScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
ScriptResultsScroll.Parent = ScriptBody

local ScriptResultsLayout = Instance.new("UIListLayout", ScriptResultsScroll)
ScriptResultsLayout.Padding = UDim.new(0, 4)

local function runCommand(raw: string): (boolean, string)
	local trimmed = string.match(raw, "^%s*(.-)%s*$") or ""
	if trimmed == "" then
		return false, "Cmd kosong"
	end

	local lower = string.lower(trimmed)

	if lower == "/skybox gui" or lower == "/skyboxgui" then
		return openSkyboxGui()
	elseif lower == "/spawn ak47" or lower == "/spawnak47" then
		return spawnPlasmaAK()
	elseif lower == "/sspy" or lower == "/simple spy" or lower == "/simplespy" then
		return loadRemoteTool({
			"https://raw.githubusercontent.com/infyiff/backup/main/SimpleSpyV3/main.lua"
		}, "SimpleSpy V3 OK")
	elseif lower == "/anti fling" or lower == "/antifling" then
		setAntiFling(not CmdState.AntiFling)
		return true, CmdState.AntiFling and "AntiFling ON" or "AntiFling OFF"
	elseif lower == "/console" or lower == "/devconsole" then
		return openDevConsole()
	elseif lower == "/fly" then
		Fly.SetEnabled(not Fly.Enabled)
		return true, Fly.Enabled and ("Fly ON (" .. tostring(Fly.Speed) .. ")") or "Fly OFF"
	elseif string.sub(lower, 1, 4) == "/fly" then
		local num = tonumber(string.match(trimmed, "^/[Ff][Ll][Yy]%s+([%d%.]+)"))
		if not num then
			return false, "Format: /Fly 80"
		end
		local spd = Fly.SetSpeed(num)
		Fly.SetEnabled(true)
		return true, "Fly ON (" .. tostring(spd) .. ")"
	elseif lower == "/copyposition" or lower == "/copypos" then
		return copyCurrentPosition()
	elseif lower == "/noclip" then
		setNoclip(true)
		return true, "Noclip ON"
	elseif lower == "/unclip" then
		setNoclip(false)
		return true, "Noclip OFF"
	elseif lower == "/inf jump" or lower == "/infjump" then
		setInfJump(not CmdState.InfJump)
		return true, CmdState.InfJump and "InfJump ON" or "InfJump OFF"
	elseif string.sub(lower, 1, 11) == "/jump power" then
		local num = tonumber(string.match(trimmed, "^/[Jj][Uu][Mm][Pp]%s+[Pp][Oo][Ww][Ee][Rr]%s+([%d%.]+)"))
		if not num then
			return false, "Format: /jump power 80"
		end
		local _, hum = getChar()
		if not hum then
			return false, "No Char"
		end
		hum.UseJumpPower = true
		hum.JumpPower = num
		return true, "JP = " .. tostring(num)
	elseif string.sub(lower, 1, 6) == "/speed" then
		local num = tonumber(string.match(trimmed, "^/[Ss][Pp][Ee][Ee][Dd]%s+([%d%.]+)"))
		if not num then
			return false, "Format: /speed 50"
		end
		local _, hum = getChar()
		if not hum then
			return false, "No Char"
		end
		hum.WalkSpeed = num
		return true, "Speed = " .. tostring(num)
	elseif lower == "/respawn" then
		local char = LocalPlayer.Character
		if char then
			char:BreakJoints()
		end
		LocalPlayer:LoadCharacter()
		return true, "Respawned"
	elseif lower == "/inf yield" or lower == "/infyield" then
		return loadRemoteTool({
			"https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source"
		}, "InfYield OK")
	elseif lower == "/rspy" then
		return loadRemoteTool({
			"https://scriptblox.com/raw/Universal-Script-cobalt-rspy-bad-backup-246112"
		}, "rSpy OK")
	elseif lower == "/moon dex" or lower == "/moondex" or lower == "/dex" then
		return loadRemoteTool({
			"https://raw.githubusercontent.com/peyton2465/Dex/master/out.lua",
			"https://raw.githubusercontent.com/infyiff/backup/main/dex.lua"
		}, "MoonDex OK")
	end

	return false, "Unknown Cmd"
end

local CommandPresets = {
	{ Label = "/Skybox Gui", Sample = "/Skybox Gui", Instant = true },
	{ Label = "/Spawn Ak47", Sample = "/Spawn Ak47", Instant = true },
	{ Label = "/sspy", Sample = "/sspy", Instant = true },
	{ Label = "/Anti fling", Sample = "/Anti fling", Instant = true },
	{ Label = "/console", Sample = "/console", Instant = true },
	{ Label = "/Fly (Angka)", Sample = "/Fly 80", Instant = false },
	{ Label = "/copyposition", Sample = "/copyposition", Instant = true },
	{ Label = "/noclip", Sample = "/noclip", Instant = true },
	{ Label = "/unclip", Sample = "/unclip", Instant = true },
	{ Label = "/Inf jump", Sample = "/Inf jump", Instant = true },
	{ Label = "/jump power (Angka)", Sample = "/jump power 80", Instant = false },
	{ Label = "/Speed (Angka)", Sample = "/Speed 50", Instant = false },
	{ Label = "/Respawn", Sample = "/Respawn", Instant = true },
	{ Label = "/Inf Yield", Sample = "/Inf Yield", Instant = true },
	{ Label = "/rspy", Sample = "/rspy", Instant = true },
	{ Label = "/moon dex", Sample = "/moon dex", Instant = true }
}

local function saveNote()
	if Notes[ActiveIndex] then
		Notes[ActiveIndex].Title = NoteTitleBox.Text ~= "" and NoteTitleBox.Text or ("Note " .. tostring(ActiveIndex))
		Notes[ActiveIndex].Code = CodeBox.Text
	end
end

local function loadNote()
	local item = Notes[ActiveIndex]
	NoteTitleBox.Text = item and item.Title or ""
	CodeBox.Text = item and item.Code or ""
end

local function rebuildList()
	for _, c in ipairs(NoteListScroll:GetChildren()) do
		if c:IsA("TextButton") then
			c:Destroy()
		end
	end

	for i, item in ipairs(Notes) do
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, -4, 0, 24)
		btn.BackgroundColor3 = (i == ActiveIndex) and Color3.fromRGB(195, 212, 238) or Color3.fromRGB(235, 238, 244)
		btn.Text = tostring(i) .. ". " .. item.Title
		btn.TextColor3 = Color3.fromRGB(20, 24, 30)
		btn.TextSize = 11
		btn.Font = Enum.Font.Gotham
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.Parent = NoteListScroll

		btn.MouseButton1Click:Connect(function()
			saveNote()
			ActiveIndex = i
			loadNote()
			rebuildList()
		end)
	end

	NoteListScroll.CanvasSize = UDim2.new(0, 0, 0, ListLayout.AbsoluteContentSize.Y + 6)
end

local cmdExpanded = true
local function setCmdExpanded(expanded: boolean)
	cmdExpanded = expanded
	CmdBody.Visible = cmdExpanded
	CmdDrawer.Size = cmdExpanded and CMD_OPEN_SIZE or CMD_CLOSED_SIZE
	CmdToggleBtn.Text = cmdExpanded and "-" or "+"
	CommandsBtn.Text = (CmdDrawer.Visible and cmdExpanded) and "- CMD" or "+ CMD"
end

local scrExpanded = true
local function setScrExpanded(expanded: boolean)
	scrExpanded = expanded
	ScriptBody.Visible = scrExpanded
	ScriptDrawer.Size = scrExpanded and SCR_OPEN_SIZE or SCR_CLOSED_SIZE
	ScriptToggleBtn.Text = scrExpanded and "-" or "+"
	ScriptsBtn.Text = (ScriptDrawer.Visible and scrExpanded) and "- SCR" or "+ SCR"
end

local function renderScriptResults(items: { { Title: string, Game: string, Script: string } })
	for _, c in ipairs(ScriptResultsScroll:GetChildren()) do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end

	for idx, entry in ipairs(items) do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -4, 0, 40)
		row.BackgroundColor3 = Color3.fromRGB(235, 238, 244)
		row.BorderSizePixel = 1
		row.BorderColor3 = Color3.fromRGB(185, 190, 200)
		row.Parent = ScriptResultsScroll

		local loadBtn = Instance.new("TextButton")
		loadBtn.Size = UDim2.new(1, -54, 1, -4)
		loadBtn.Position = UDim2.fromOffset(2, 2)
		loadBtn.BackgroundTransparency = 1
		loadBtn.Text = tostring(idx) .. ". " .. entry.Title .. "\n[" .. entry.Game .. "]"
		loadBtn.TextColor3 = Color3.fromRGB(20, 24, 30)
		loadBtn.TextSize = 10
		loadBtn.Font = Enum.Font.GothamBold
		loadBtn.TextXAlignment = Enum.TextXAlignment.Left
		loadBtn.TextYAlignment = Enum.TextYAlignment.Top
		loadBtn.TextWrapped = true
		loadBtn.Parent = row

		local quickRunBtn = Instance.new("TextButton")
		quickRunBtn.Size = UDim2.fromOffset(48, 24)
		quickRunBtn.Position = UDim2.new(1, -50, 0.5, -12)
		quickRunBtn.BackgroundColor3 = Color3.fromRGB(205, 232, 218)
		quickRunBtn.BorderColor3 = Color3.fromRGB(145, 150, 160)
		quickRunBtn.Text = "RUN"
		quickRunBtn.TextColor3 = Color3.fromRGB(20, 24, 30)
		quickRunBtn.TextSize = 10
		quickRunBtn.Font = Enum.Font.GothamBold
		quickRunBtn.Parent = row

		loadBtn.MouseButton1Click:Connect(function()
			NoteTitleBox.Text = entry.Title
			CodeBox.Text = entry.Script
			saveNote()
			rebuildList()
			setStatus("Loaded to Note")
		end)

		quickRunBtn.MouseButton1Click:Connect(function()
			local ok, msg = executeCode(entry.Script)
			setStatus(msg, not ok)
		end)
	end

	ScriptResultsScroll.CanvasSize = UDim2.new(0, 0, 0, ScriptResultsLayout.AbsoluteContentSize.Y + 6)
end

local function triggerScriptSearch(showAll: boolean)
	setStatus("Searching...")
	task.spawn(function()
		local ok, items, info = searchDeltaScripts(ScriptQueryBox.Text, showAll)
		renderScriptResults(items)
		setStatus(info, not ok)
	end)
end

for _, preset in ipairs(CommandPresets) do
	local cBtn = Instance.new("TextButton")
	cBtn.Size = UDim2.new(1, -4, 0, 24)
	cBtn.BackgroundColor3 = Color3.fromRGB(235, 238, 244)
	cBtn.Text = preset.Label
	cBtn.TextColor3 = Color3.fromRGB(20, 24, 30)
	cBtn.TextSize = 11
	cBtn.Font = Enum.Font.GothamBold
	cBtn.TextXAlignment = Enum.TextXAlignment.Left
	cBtn.Parent = CmdScroll

	cBtn.MouseButton1Click:Connect(function()
		CmdInput.Text = preset.Sample
		if preset.Instant then
			local ok, msg = runCommand(preset.Sample)
			setStatus(msg, not ok)
		end
	end)
end
CmdScroll.CanvasSize = UDim2.new(0, 0, 0, CmdLayout.AbsoluteContentSize.Y + 6)

CommandsBtn.MouseButton1Click:Connect(function()
	if not CmdDrawer.Visible then
		CmdDrawer.Visible = true
		setCmdExpanded(true)
	else
		setCmdExpanded(not cmdExpanded)
	end
end)

CmdToggleBtn.MouseButton1Click:Connect(function()
	setCmdExpanded(not cmdExpanded)
end)

CmdClose.MouseButton1Click:Connect(function()
	CmdDrawer.Visible = false
	CommandsBtn.Text = "+ CMD"
end)

ScriptsBtn.MouseButton1Click:Connect(function()
	if not ScriptDrawer.Visible then
		ScriptDrawer.Visible = true
		setScrExpanded(true)
		if #ScriptResultsScroll:GetChildren() <= 1 then
			triggerScriptSearch(true)
		end
	else
		setScrExpanded(not scrExpanded)
	end
end)

ScriptToggleBtn.MouseButton1Click:Connect(function()
	setScrExpanded(not scrExpanded)
end)

ScriptClose.MouseButton1Click:Connect(function()
	ScriptDrawer.Visible = false
	ScriptsBtn.Text = "+ SCR"
end)

ScriptSearchBtn.MouseButton1Click:Connect(function()
	triggerScriptSearch(false)
end)

ScriptQueryBox.FocusLost:Connect(function(enterPressed)
	if enterPressed then
		triggerScriptSearch(false)
	end
end)

ShowAllScriptBtn.MouseButton1Click:Connect(function()
	triggerScriptSearch(true)
end)

CmdRunBtn.MouseButton1Click:Connect(function()
	local ok, msg = runCommand(CmdInput.Text)
	setStatus(msg, not ok)
end)

CmdInput.FocusLost:Connect(function(enterPressed)
	if enterPressed then
		local ok, msg = runCommand(CmdInput.Text)
		setStatus(msg, not ok)
	end
end)

NewNoteBtn.MouseButton1Click:Connect(function()
	saveNote()
	table.insert(Notes, {
		Title = "Note " .. tostring(#Notes + 1),
		Code = ""
	})
	ActiveIndex = #Notes
	loadNote()
	rebuildList()
	setStatus("Added")
end)

ExeBtn.MouseButton1Click:Connect(function()
	saveNote()
	rebuildList()
	local ok, msg = executeCode(CodeBox.Text)
	setStatus(msg, not ok)
end)

SaveBtn.MouseButton1Click:Connect(function()
	saveNote()
	rebuildList()
	setStatus("Saved")
end)

CopyBtn.MouseButton1Click:Connect(function()
	local ok = copyText(CodeBox.Text)
	setStatus(ok and "Copied" or "No Clip", not ok)
end)

ClearBtn.MouseButton1Click:Connect(function()
	CodeBox.Text = ""
	saveNote()
	setStatus("Cleared")
end)

local minimized = false
MinBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	Body.Visible = not minimized
	Main.Size = minimized and UDim2.fromOffset(540, 28) or UDim2.fromOffset(540, 310)
	MinBtn.Text = minimized and "+" or "-"
end)

CloseBtn.MouseButton1Click:Connect(function()
	Fly.SetEnabled(false)
	setNoclip(false)
	setInfJump(false)
	setAntiFling(false)
	destroyPlasmaAK()
	clearCustomSkybox()
	SkyWindow:Destroy()
	CmdDrawer:Destroy()
	ScriptDrawer:Destroy()
	Gui:Destroy()
end)

loadNote()
rebuildList()

task.spawn(function()
	local stepDelay = LOADING_DURATION / 100
	for pct = 0, 100 do
		LoadPercentLbl.Text = tostring(pct) .. "%"
		LoadBarFill.Size = UDim2.new(pct / 100, 0, 1, 0)
		task.wait(stepDelay)
	end
	local fadeTween = TweenService:Create(LoadingFrame, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { Position = UDim2.new(0.5, -190, 0.5, -75) })
	fadeTween:Play()
	task.wait(0.2)
	LoadingFrame:Destroy()
	Main.Visible = true
end)
