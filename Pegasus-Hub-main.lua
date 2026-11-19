local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local REQUIRED_KEY = "FREE_9999"
local GET_KEY_URL = "https://direct-link.net/10819646/q8WJDSzldou6"

local function copyToClipboardSafe(textToCopy)
	local payload = tostring(textToCopy)
	local envTable = (type(getgenv) == "function" and getgenv()) or _G
	local fenvTable = (type(getfenv) == "function" and getfenv(0)) or nil

	local candidates = {
		setclipboard,
		toclipboard,
		set_clipboard,
		writeclipboard,
		copy,
		envTable and envTable.setclipboard,
		envTable and envTable.toclipboard,
		envTable and envTable.set_clipboard,
		envTable and envTable.writeclipboard,
		envTable and envTable.copy,
		fenvTable and fenvTable.setclipboard,
		fenvTable and fenvTable.toclipboard,
		(syn and syn.write_clipboard),
		(Clipboard and Clipboard.set)
	}

	for _, fn in ipairs(candidates) do
		if type(fn) == "function" then
			local ok = pcall(fn, payload)
			if ok then
				return true
			end
		end
	end

	return false
end

local function loadMainHub()
	local Services = {
		Players = game:GetService("Players"),
		RunService = game:GetService("RunService"),
		Workspace = game:GetService("Workspace"),
		ReplicatedStorage = game:GetService("ReplicatedStorage"),
		UserInputService = game:GetService("UserInputService"),
		CoreGui = game:GetService("CoreGui")
	}

	local LocalPlayer = Services.Players.LocalPlayer
	local Camera = workspace.CurrentCamera

	local function GetUiParent()
		local parentGui = nil
		pcall(function()
			if gethui then
				parentGui = gethui()
			end
		end)
		if not parentGui then
			parentGui = LocalPlayer:FindFirstChildOfClass("PlayerGui") or Services.CoreGui
		end
		return parentGui
	end

	-- Bersihkan instance WindUI lama jika script di-execute ulang
	pcall(function()
		local p = GetUiParent()
		if p then
			for _, child in ipairs(p:GetChildren()) do
				if child:IsA("ScreenGui") and (child.Name:lower():find("windui") or child.Name:lower():find("pegasus")) then
					child:Destroy()
				end
			end
		end
	end)

	local function LoadWindUI()
		local urls = {
			"https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua",
			"https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"
		}
		for _, url in ipairs(urls) do
			local ok, src = pcall(function()
				return game:HttpGet(url, true)
			end)
			if not ok or type(src) ~= "string" or #src < 50 then
				ok, src = pcall(function()
					return game:HttpGet(url)
				end)
			end
			if ok and type(src) == "string" and #src > 50 then
				local fn, loadErr = loadstring(src)
				if fn then
					local runOk, lib = pcall(fn)
					if runOk and type(lib) == "table" then
						return lib
					end
				else
					warn("[Pegasus Hub] Loadstring WindUI gagal: " .. tostring(loadErr))
				end
			end
		end
		return nil
	end

	local WindUI = LoadWindUI()
	if not WindUI then
		warn("[Pegasus Hub] Gagal memuat WindUI dari sumber jarak jauh.")
		return
	end

	local MAX_BAG_COINS_V1 = 40
	local FLING_BACK_DISTANCE = 1.9
	local SKY_LIMIT_Y = math.huge
	local VOID_LIMIT_Y = math.huge

	local State = {
		AutoCoinsV1 = false,
		AutoCoinsV2 = false,
		FarmMethod = "Tween",
		FarmMode = "Normal",
		TweenSpeed = 22,
		CollectDelayV2 = 1.7,
		WaitDelayV2 = 1.5,
		MyCollectedCount = 0,
		ESPEnabled = false,
		GunDropESPEnabled = false,
		AutoTeleportGunDrop = false,
		AntiCheatBypass = true,
		SilentAimEnabled = false,
		ShiftLockAimEnabled = false,
		FlingSpinEnabled = false,
		AutoFlingSheriff = false,
		AutoFlingMurderer = false,
		AutoKillSheriff = false,
		AutoKillInnocent = false,
		AntiFlingEnabled = false,
		AntiSpinEnabled = false,
		SelectedEmote = "Wave",
		EmoteLoopEnabled = true,
		TargetPlayerName = "",
		ScriptRunning = true
	}

	local collectedCoins = {}
	local SAFE_SPOT = CFrame.new(547.0, 461.2, 37.4)
	local matchStartCFrame = nil
	local lockedCameraCFrame = nil
	local isCameraLocked = false
	local activeEmoteTrack = nil
	local flingSpinAngle = 0

	local function NotifyHub(titleText, contentText)
		pcall(function()
			if WindUI and WindUI.Notify then
				WindUI:Notify({
					Title = titleText or "Pegasus Hub",
					Content = contentText or "",
					Duration = 3
				})
			end
		end)
	end

	local function CaptureMatchStartCFrame()
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			matchStartCFrame = hrp.CFrame
		end
	end

	local function ResetCharacterPhysics()
		local char = LocalPlayer.Character
		if char then
			local hrp = char:FindFirstChild("HumanoidRootPart")
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hrp then
				hrp.Anchored = false
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
				local currentPos = hrp.Position
				local yawOnly = select(2, hrp.CFrame:ToEulerAnglesYXZ())
				hrp.CFrame = CFrame.new(currentPos) * CFrame.Angles(0, yawOnly, 0)
			end
			if hum then
				hum.PlatformStand = false
				hum:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
		end
	end

	local function TeleportBackToMatchStart()
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hrp and matchStartCFrame then
			if hum then hum.PlatformStand = false end
			hrp.Anchored = false
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			hrp.CFrame = matchStartCFrame
		end
	end

	local EmotePresets = {
		["Wave"] = "rbxassetid://507770239",
		["Cheer"] = "rbxassetid://507770677",
		["Laugh"] = "rbxassetid://507770818",
		["Dance 1"] = "rbxassetid://507771019",
		["Dance 2"] = "rbxassetid://507776939",
		["Dance 3"] = "rbxassetid://507777268",
		["Point"] = "rbxassetid://507770453",
		["Stadium"] = "rbxassetid://3360686498"
	}

	local function StopCurrentEmote()
		if activeEmoteTrack then
			pcall(function()
				activeEmoteTrack:Stop()
				activeEmoteTrack:Destroy()
			end)
			activeEmoteTrack = nil
		end
	end

	local function PlayFeEmote(emoteName, looped)
		StopCurrentEmote()
		local animId = EmotePresets[emoteName]
		if not animId then return false end

		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum then return false end

		local animator = hum:FindFirstChildOfClass("Animator")
		if not animator then
			animator = Instance.new("Animator")
			animator.Parent = hum
		end

		local ok = pcall(function()
			local anim = Instance.new("Animation")
			anim.AnimationId = animId
			local track = animator:LoadAnimation(anim)
			track.Priority = Enum.AnimationPriority.Action
			track.Looped = (looped ~= false)
			track:Play(0.15)
			activeEmoteTrack = track
		end)

		return ok
	end

	LocalPlayer.CharacterAdded:Connect(function(newChar)
		collectedCoins = {}
		State.MyCollectedCount = 0
		activeEmoteTrack = nil
		isCameraLocked = false
		Camera.CameraType = Enum.CameraType.Custom
		task.spawn(function()
			local hrp = newChar:WaitForChild("HumanoidRootPart", 5)
			if hrp then
				task.wait(0.2)
				matchStartCFrame = hrp.CFrame
			end
		end)
	end)

	if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
		CaptureMatchStartCFrame()
	end

	local function LockCamera()
		if not isCameraLocked then
			isCameraLocked = true
			lockedCameraCFrame = Camera.CFrame
			Camera.CameraType = Enum.CameraType.Scriptable
		end
	end

	local function UnlockCamera()
		if isCameraLocked then
			isCameraLocked = false
			Camera.CameraType = Enum.CameraType.Custom
			local char = LocalPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				Camera.CameraSubject = hum
			end
		end
	end

	Services.RunService.RenderStepped:Connect(function()
		if isCameraLocked and lockedCameraCFrame then
			Camera.CFrame = lockedCameraCFrame
		end
	end)

	-- ==========================================
	-- GUI KECIL FPS COUNTER (MOBILE / DRAGGABLE)
	-- ==========================================
	local FpsGui = nil
	local function CreateSmallFpsGui()
		local parentGui = GetUiParent()
		if not parentGui then return nil end

		local oldGui = parentGui:FindFirstChild("PegasusSmallFpsGui")
		if oldGui then oldGui:Destroy() end

		local screenGui = Instance.new("ScreenGui")
		screenGui.Name = "PegasusSmallFpsGui"
		screenGui.ResetOnSpawn = false
		screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		screenGui.Parent = parentGui

		local frame = Instance.new("Frame")
		frame.Name = "FpsBox"
		frame.Size = UDim2.fromOffset(102, 32)
		frame.Position = UDim2.new(0.02, 0, 0.14, 0)
		frame.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
		frame.BackgroundTransparency = 0.15
		frame.BorderSizePixel = 0
		frame.Active = true
		frame.Draggable = true
		frame.Parent = screenGui

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = frame

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(0, 210, 255)
		stroke.Thickness = 1.2
		stroke.Transparency = 0.25
		stroke.Parent = frame

		local label = Instance.new("TextLabel")
		label.Name = "FpsText"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = "FPS: --"
		label.TextColor3 = Color3.fromRGB(0, 255, 140)
		label.TextSize = 14
		label.Font = Enum.Font.GothamBold
		label.Parent = frame

		local frames = 0
		local elapsed = 0
		local fpsConn = Services.RunService.RenderStepped:Connect(function(dt)
			if not State.ScriptRunning or not screenGui.Parent then return end
			frames += 1
			elapsed += dt
			if elapsed >= 0.5 then
				local currentFps = math.floor((frames / elapsed) + 0.5)
				label.Text = "FPS: " .. tostring(currentFps)
				if currentFps >= 50 then
					label.TextColor3 = Color3.fromRGB(0, 255, 140)
					stroke.Color = Color3.fromRGB(0, 255, 140)
				elseif currentFps >= 30 then
					label.TextColor3 = Color3.fromRGB(255, 210, 50)
					stroke.Color = Color3.fromRGB(255, 210, 50)
				else
					label.TextColor3 = Color3.fromRGB(255, 75, 75)
					stroke.Color = Color3.fromRGB(255, 75, 75)
				end
				frames = 0
				elapsed = 0
			end
		end)

		screenGui.Destroying:Connect(function()
			if fpsConn then fpsConn:Disconnect() end
		end)

		return screenGui
	end

	FpsGui = CreateSmallFpsGui()

	local function GetPlayerRole(targetPlr)
		local success, role = pcall(function()
			local c = targetPlr.Character
			local b = targetPlr.Backpack
			local function scanContainer(cont)
				if not cont then return nil end
				for _, item in ipairs(cont:GetChildren()) do
					if item:IsA("Tool") then
						local name = item.Name:lower()
						if name:find("knife") or name:find("dagger") then
							return "Murderer"
						elseif name:find("gun") or name:find("revolver") then
							return "Sheriff"
						end
					end
				end
				return nil
			end
			return scanContainer(c) or scanContainer(b) or "Innocent"
		end)
		return success and role or "Innocent"
	end

	local function IsTargetInSkyOrVoid(tHrp, _tHum)
		if not tHrp then return true end
		local posY = tHrp.Position.Y
		if posY ~= posY or math.abs(posY) == math.huge then
			return true
		end
		if SKY_LIMIT_Y ~= math.huge and posY > SKY_LIMIT_Y then
			return true
		end
		if VOID_LIMIT_Y ~= math.huge and posY < VOID_LIMIT_Y then
			return true
		end
		return false
	end

	local function GetMurdererTarget()
		for _, plr in ipairs(Services.Players:GetPlayers()) do
			if plr ~= LocalPlayer and GetPlayerRole(plr) == "Murderer" then
				local tChar = plr.Character
				local tHrp = tChar and tChar:FindFirstChild("HumanoidRootPart")
				local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
				if tHrp and tHum and tHum.Health > 0 then
					return plr, tChar, tHrp, tHum
				end
			end
		end
		return nil, nil, nil, nil
	end

	local function GetTargetByRole(desiredRole)
		for _, plr in ipairs(Services.Players:GetPlayers()) do
			if plr ~= LocalPlayer and GetPlayerRole(plr) == desiredRole then
				local tChar = plr.Character
				local tHrp = tChar and tChar:FindFirstChild("HumanoidRootPart")
				local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
				if tHrp and tHum and tHum.Health > 0 then
					return plr, tChar, tHrp, tHum
				end
			end
		end
		return nil, nil, nil, nil
	end

	local function GetNearestPlayerTarget()
		local myChar = LocalPlayer.Character
		local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if not myHrp then return nil, nil, nil, nil end

		local bestPlr, bestChar, bestHrp, bestHum = nil, nil, nil, nil
		local shortest = math.huge

		for _, plr in ipairs(Services.Players:GetPlayers()) do
			if plr ~= LocalPlayer and plr.Character then
				local tHrp = plr.Character:FindFirstChild("HumanoidRootPart")
				local tHum = plr.Character:FindFirstChildOfClass("Humanoid")
				if tHrp and tHum and tHum.Health > 0 then
					local dist = (myHrp.Position - tHrp.Position).Magnitude
					if dist < shortest then
						shortest = dist
						bestPlr, bestChar, bestHrp, bestHum = plr, plr.Character, tHrp, tHum
					end
				end
			end
		end
		return bestPlr, bestChar, bestHrp, bestHum
	end

	local function FlingAtTarget(tHrp, tHum)
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not (hrp and hum and tHrp and tHrp.Parent) then
			ResetCharacterPhysics()
			return
		end

		if IsTargetInSkyOrVoid(tHrp, tHum) then
			ResetCharacterPhysics()
			return
		end

		hrp.Anchored = false
		hum.PlatformStand = false
		pcall(function()
			if hum:GetState() == Enum.HumanoidStateType.Physics or hum:GetState() == Enum.HumanoidStateType.FallingDown then
				hum:ChangeState(Enum.HumanoidStateType.Running)
			end
		end)

		local lookFlat = Vector3.new(tHrp.CFrame.LookVector.X, 0, tHrp.CFrame.LookVector.Z)
		if lookFlat.Magnitude < 0.01 then
			lookFlat = Vector3.new(0, 0, -1)
		else
			lookFlat = lookFlat.Unit
		end

		local targetVel = tHrp.AssemblyLinearVelocity
		local backPos = tHrp.Position - (lookFlat * FLING_BACK_DISTANCE) + (Vector3.new(targetVel.X, 0, targetVel.Z) * 0.04)

		flingSpinAngle = (flingSpinAngle + 85) % 360
		hrp.CFrame = CFrame.new(backPos) * CFrame.Angles(0, math.rad(flingSpinAngle), 0)
		hrp.AssemblyAngularVelocity = Vector3.new(0, 14000, 0)
		hrp.AssemblyLinearVelocity = (Vector3.new(targetVel.X, 0, targetVel.Z) * 1.4) + (lookFlat * 55) + Vector3.new(0, 75, 0)
	end

	local function IsAnyFlingActive()
		return State.FlingSpinEnabled or State.AutoFlingSheriff or State.AutoFlingMurderer
	end

	local function GetSheriffGun()
		local char = LocalPlayer.Character
		local backpack = LocalPlayer:FindFirstChild("Backpack")
		local function findGunIn(cont)
			if not cont then return nil end
			for _, item in ipairs(cont:GetChildren()) do
				if item:IsA("Tool") then
					local n = item.Name:lower()
					if n:find("gun") or n:find("revolver") then
						return item
					end
				end
			end
			return nil
		end
		return findGunIn(char) or findGunIn(backpack)
	end

	local function IsHoldingGun()
		local char = LocalPlayer.Character
		if not char then return false end
		for _, item in ipairs(char:GetChildren()) do
			if item:IsA("Tool") then
				local n = item.Name:lower()
				if n:find("gun") or n:find("revolver") then
					return true
				end
			end
		end
		return false
	end

	local function ShootGunAtMurderer()
		if not State.ScriptRunning then return end
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local gun = GetSheriffGun()

		if char and hum and hum.Health > 0 and gun then
			if gun.Parent ~= char then
				pcall(function()
					hum:EquipTool(gun)
				end)
				task.wait(0.05)
			end
			if gun:IsA("Tool") then
				pcall(function()
					gun:Activate()
				end)
			end
		end
	end

	-- ==========================================
	-- GUI KECIL TOMBOL TEMBAK GUN (SILENT AIM / SHERIFF)
	-- ==========================================
	local ShootGui = nil
	local ShootButtonFrame = nil

	local function CreateSmallShootGui()
		local parentGui = GetUiParent()
		if not parentGui then return nil end

		local oldGui = parentGui:FindFirstChild("PegasusSilentAimShootGui")
		if oldGui then oldGui:Destroy() end

		local screenGui = Instance.new("ScreenGui")
		screenGui.Name = "PegasusSilentAimShootGui"
		screenGui.ResetOnSpawn = false
		screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		screenGui.Parent = parentGui

		local frame = Instance.new("Frame")
		frame.Name = "ShootBox"
		frame.Size = UDim2.fromOffset(148, 38)
		frame.Position = UDim2.new(0.70, 0, 0.65, 0)
		frame.BackgroundColor3 = Color3.fromRGB(28, 20, 24)
		frame.BackgroundTransparency = 0.1
		frame.BorderSizePixel = 0
		frame.Active = true
		frame.Draggable = true
		frame.Visible = false
		frame.Parent = screenGui

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = frame

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(255, 70, 70)
		stroke.Thickness = 1.4
		stroke.Transparency = 0.2
		stroke.Parent = frame

		local btn = Instance.new("TextButton")
		btn.Name = "ShootBtn"
		btn.Size = UDim2.fromScale(1, 1)
		btn.BackgroundTransparency = 1
		btn.Text = "🔫 TEMBAK MURDER"
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.TextSize = 13
		btn.Font = Enum.Font.GothamBold
		btn.Parent = frame

		btn.MouseButton1Click:Connect(function()
			ShootGunAtMurderer()
		end)

		ShootButtonFrame = frame
		return screenGui
	end

	ShootGui = CreateSmallShootGui()

	Services.RunService.Heartbeat:Connect(function()
		if not State.ScriptRunning or not ShootButtonFrame then return end
		local showBtn = State.SilentAimEnabled and (GetPlayerRole(LocalPlayer) == "Sheriff")
		ShootButtonFrame.Visible = showBtn
	end)

	-- ==========================================
	-- HELPER ESP GUN DROP + NAMETAG "GUN DROP IS HERE"
	-- ==========================================
	local function GetGunDropAdornee(obj)
		if obj:IsA("BasePart") then
			return obj
		elseif obj:IsA("Model") then
			if obj.PrimaryPart and obj.PrimaryPart:IsA("BasePart") then
				return obj.PrimaryPart
			end
			for _, child in ipairs(obj:GetDescendants()) do
				if child:IsA("BasePart") then
					return child
				end
			end
		end
		return nil
	end

	local function ClearGunDropESP()
		for _, obj in ipairs(Services.Workspace:GetDescendants()) do
			local hl = obj:FindFirstChild("CrypaxGunESP")
			if hl then hl:Destroy() end
			local tag = obj:FindFirstChild("CrypaxGunTag")
			if tag then tag:Destroy() end
		end
	end

	local function ApplyGunDropESP(obj)
		local adornee = GetGunDropAdornee(obj)
		if not adornee then return end

		if not obj:FindFirstChild("CrypaxGunESP") then
			local hl = Instance.new("Highlight")
			hl.Name = "CrypaxGunESP"
			hl.Adornee = obj
			hl.Parent = obj
			hl.FillColor = Color3.fromRGB(0, 150, 255)
			hl.OutlineColor = Color3.fromRGB(255, 255, 255)
			hl.FillTransparency = 0.3
			hl.OutlineTransparency = 0
		end

		if not obj:FindFirstChild("CrypaxGunTag") then
			local bill = Instance.new("BillboardGui")
			bill.Name = "CrypaxGunTag"
			bill.Adornee = adornee
			bill.Parent = obj
			bill.Size = UDim2.fromOffset(180, 34)
			bill.StudsOffset = Vector3.new(0, 2.5, 0)
			bill.AlwaysOnTop = true
			bill.MaxDistance = math.huge

			local txt = Instance.new("TextLabel")
			txt.Name = "Label"
			txt.Size = UDim2.fromScale(1, 1)
			txt.BackgroundColor3 = Color3.fromRGB(15, 20, 32)
			txt.BackgroundTransparency = 0.25
			txt.BorderSizePixel = 0
			txt.Text = "GUN DROP IS HERE"
			txt.TextColor3 = Color3.fromRGB(0, 220, 255)
			txt.TextStrokeTransparency = 0.2
			txt.TextSize = 14
			txt.Font = Enum.Font.GothamBold
			txt.Parent = bill

			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, 6)
			corner.Parent = txt
		end
	end

	-- Anti-Cheat Bypasser + Proyeksi arah tembakan lintas ruangan ke badan Murderer tanpa menghalangi tembakan
	task.spawn(function()
		pcall(function()
			if hookfunction and LocalPlayer and LocalPlayer.Kick then
				hookfunction(LocalPlayer.Kick, function(...)
					if State.AntiCheatBypass and State.ScriptRunning then
						return nil
					end
					return ...
				end)
			end
		end)

		pcall(function()
			if getrawmetatable and setreadonly and newcclosure and getnamecallmethod then
				local mt = getrawmetatable(game)
				setreadonly(mt, false)
				local oldNamecall = mt.__namecall
				mt.__namecall = newcclosure(function(self, ...)
					local method = getnamecallmethod()
					if State.ScriptRunning and typeof(method) == "string" then
						local lowerMethod = method:lower()

						if State.AntiCheatBypass then
							if lowerMethod == "kick" or lowerMethod == "ban" then
								return nil
							end
							if (lowerMethod == "fireserver" or lowerMethod == "invokeserver") and typeof(self) == "Instance" then
								local rName = self.Name:lower()
								if rName:find("anticheat") or rName:find("anti_cheat") or rName:find("ac_") or rName:find("exploit") or rName:find("flag") or rName:find("detect") then
									return nil
								end
							end
						end

						if State.SilentAimEnabled and lowerMethod == "fireserver" and typeof(self) == "Instance" and self:IsA("RemoteEvent") then
							if self.Name:lower() == "gunremote" and IsHoldingGun() then
								local _, _, tHrp = GetMurdererTarget()
								if tHrp then
									local args = {...}
									if #args == 0 then
										return oldNamecall(self, tHrp)
									elseif typeof(args[1]) == "Vector3" then
										args[1] = tHrp.Position
										return oldNamecall(self, table.unpack(args))
									elseif typeof(args[1]) == "CFrame" then
										args[1] = tHrp.CFrame
										return oldNamecall(self, table.unpack(args))
									elseif typeof(args[1]) == "Instance" and args[1]:IsA("BasePart") then
										args[1] = tHrp
										return oldNamecall(self, table.unpack(args))
									end
								end
							end
						end
					end
					return oldNamecall(self, ...)
				end)
				setreadonly(mt, true)
			end
		end)
	end)

	local NoclipConnection = Services.RunService.Stepped:Connect(function()
		if not State.ScriptRunning then return end
		if (State.AutoCoinsV1 and State.FarmMethod == "Tween" and State.FarmMode == "Underground")
			or IsAnyFlingActive() or State.AutoKillSheriff or State.AutoKillInnocent then
			local char = LocalPlayer.Character
			if char then
				for _, part in ipairs(char:GetDescendants()) do
					if part:IsA("BasePart") then
						part.CanCollide = false
					end
				end
			end
		end
	end)

	Services.RunService.Heartbeat:Connect(function()
		if not State.ScriptRunning then return end
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			if State.AntiCheatBypass and not IsAnyFlingActive() and hrp.AssemblyLinearVelocity.Magnitude > 140 then
				hrp.AssemblyLinearVelocity = Vector3.zero
			end
			if State.AntiFlingEnabled and not IsAnyFlingActive() and hrp.AssemblyLinearVelocity.Magnitude > 250 then
				hrp.AssemblyLinearVelocity = Vector3.zero
			end
			if State.AntiSpinEnabled and not IsAnyFlingActive() and hrp.AssemblyAngularVelocity.Magnitude > 50 then
				hrp.AssemblyAngularVelocity = Vector3.zero
			end
		end
	end)

	local function GetCoinRemote()
		local success, result = pcall(function()
			local direct = Services.ReplicatedStorage:FindFirstChild("Coin_Server")
				or Services.ReplicatedStorage:FindFirstChild("Coins")
				or Services.ReplicatedStorage:FindFirstChild("Gold")
				or Services.ReplicatedStorage:FindFirstChild("Coin")
			if direct then return direct end

			for _, v in ipairs(Services.ReplicatedStorage:GetDescendants()) do
				if v:IsA("RemoteEvent") then
					local name = v.Name:lower()
					if name:find("coin_server") or name:find("coin") or name:find("gold") or name:find("collect") or name:find("candy") then
						return v
					end
				end
			end
			return nil
		end)
		return success and result or nil
	end

	local CoinRemote = GetCoinRemote()
	LocalPlayer.CharacterAdded:Connect(function()
		CoinRemote = GetCoinRemote()
	end)

	local function GetNearestCoin()
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not hrp then return nil, 0 end

		local nearest, shortDist = nil, math.huge
		local activeCount = 0

		for _, v in ipairs(Services.Workspace:GetDescendants()) do
			if v:IsA("BasePart") then
				local n = v.Name:lower()
				if n:find("coin") or n:find("gold") or n:find("candy") then
					if v.Size.Magnitude < 10 and v.Position.Y < 300 and v.Position.Y > -50 and v.Transparency < 0.95 and v.Parent ~= nil then
						local inPlayer = false
						for _, p in ipairs(Services.Players:GetPlayers()) do
							if p.Character and v:IsDescendantOf(p.Character) then
								inPlayer = true
								break
							end
						end
						if not inPlayer then
							activeCount += 1
							if not collectedCoins[v] then
								local dist = (hrp.Position - v.Position).Magnitude
								if dist < shortDist then
									shortDist = dist
									nearest = v
								end
							end
						end
					end
				end
			end
		end

		if not nearest and activeCount > 0 then
			collectedCoins = {}
		end
		return nearest, shortDist
	end

	-- ==========================================
	-- WINDUI SETUP (SAFE WRAPPER)
	-- ==========================================
	local Window = WindUI:CreateWindow({
		Title = "Pegasus Hub",
		Icon = "rbxassetid://6031075931",
		Author = "WindUi X Pegasus Hub",
		Folder = "PegasusHubMM2",
		Size = UDim2.fromOffset(580, 460),
		Theme = "Dark",
		Transparent = true
	})

	local function SafeTab(titleText, iconName)
		local ok, tab = pcall(function()
			return Window:Tab({ Title = titleText, Icon = iconName })
		end)
		if ok and tab then return tab end
		return Window:Tab({ Title = titleText })
	end

	local FarmTab = SafeTab("🪙 Farm & Visual", "coins")
	local CombatTab = SafeTab("🎯 Combat & Aimbot", "crosshair")
	local EmotesTab = SafeTab("🎭 Emotes (FE)", "smile")
	local ToolsTab = SafeTab("🛡️ Troll & Keamanan", "shield")

	local function AddToggle(tab, opts)
		local ok, elem = pcall(function()
			if tab.Toggle then
				return tab:Toggle(opts)
			elseif tab.Section then
				local sec = tab:Section({ Title = opts.Title })
				return sec.Toggle and sec:Toggle(opts)
			end
		end)
		return ok and elem or nil
	end

	local function AddDropdown(tab, opts)
		local ok, elem = pcall(function()
			if tab.Dropdown then
				return tab:Dropdown(opts)
			end
		end)
		return ok and elem or nil
	end

	local function AddButton(tab, opts)
		local ok, elem = pcall(function()
			if tab.Button then
				return tab:Button(opts)
			end
		end)
		return ok and elem or nil
	end

	local AutoCoinsV1Toggle = AddToggle(FarmTab, {
		Title = "🪙 Auto Coins V1 (Maks 40)",
		Desc = "Berhenti otomatis & kembali ke posisi awal saat mencapai 40 koin",
		Value = false,
		Callback = function(Value)
			State.AutoCoinsV1 = Value
			if Value then
				State.AutoCoinsV2 = false
				collectedCoins = {}
				State.MyCollectedCount = 0
				if not matchStartCFrame then
					CaptureMatchStartCFrame()
				end
			else
				ResetCharacterPhysics()
			end
		end
	})

	AddToggle(FarmTab, {
		Title = "💰 Auto Coins V2",
		Desc = "Mengumpulkan koin dengan Safe Spot",
		Value = false,
		Callback = function(Value)
			State.AutoCoinsV2 = Value
			if Value then
				State.AutoCoinsV1 = false
				collectedCoins = {}
				State.MyCollectedCount = 0
			else
				ResetCharacterPhysics()
			end
		end
	})

	AddDropdown(FarmTab, {
		Title = "🍬 Metode V1",
		Values = {"Tween", "Teleport"},
		Value = "Tween",
		Callback = function(Option)
			State.FarmMethod = typeof(Option) == "table" and Option[1] or Option
		end
	})

	AddDropdown(FarmTab, {
		Title = "👻 Mode V1",
		Values = {"Normal", "Underground"},
		Value = "Normal",
		Callback = function(Option)
			State.FarmMode = typeof(Option) == "table" and Option[1] or Option
		end
	})

	AddToggle(FarmTab, {
		Title = "👁️ ESP Peran",
		Desc = "Menampilkan Murderer, Sheriff, dan Innocent",
		Value = false,
		Callback = function(Value)
			State.ESPEnabled = Value
			if not Value then
				for _, plr in ipairs(Services.Players:GetPlayers()) do
					if plr.Character then
						local hl = plr.Character:FindFirstChild("CrypaxESPHighlight")
						if hl then hl:Destroy() end
					end
				end
			end
		end
	})

	AddToggle(FarmTab, {
		Title = "🔫 ESP Gun Drop",
		Desc = "Melacak posisi Gun Drop & label GUN DROP IS HERE",
		Value = false,
		Callback = function(Value)
			State.GunDropESPEnabled = Value
			if not Value then
				ClearGunDropESP()
			end
		end
	})

	AddToggle(FarmTab, {
		Title = "⚡ Auto Teleport Gun Drop (Jeda 1,1 Detik)",
		Desc = "Otomatis mengambil gun yang jatuh lalu kembali",
		Value = false,
		Callback = function(Value)
			State.AutoTeleportGunDrop = Value
		end
	})

	AddToggle(CombatTab, {
		Title = "🎯 Silent Aim (Lintas Ruangan ke Badan Murderer)",
		Desc = "Menampilkan tombol tembak Sheriff & mengarah ke badan Murderer",
		Value = false,
		Callback = function(Value)
			State.SilentAimEnabled = Value
			if ShootButtonFrame then
				ShootButtonFrame.Visible = Value and (GetPlayerRole(LocalPlayer) == "Sheriff")
			end
		end
	})

	AddToggle(CombatTab, {
		Title = "🔒 Shift Lock Aim & Kunci Kamera",
		Desc = "Mengunci arah kamera ke HRP Murderer",
		Value = false,
		Callback = function(Value)
			State.ShiftLockAimEnabled = Value
		end
	})

	AddDropdown(EmotesTab, {
		Title = "🎭 Pilih Emote",
		Values = {"Wave", "Cheer", "Laugh", "Dance 1", "Dance 2", "Dance 3", "Point", "Stadium"},
		Value = "Wave",
		Callback = function(Option)
			local chosen = typeof(Option) == "table" and Option[1] or Option
			if chosen and EmotePresets[chosen] then
				State.SelectedEmote = chosen
			end
		end
	})

	AddToggle(EmotesTab, {
		Title = "🔁 Ulangi Emote",
		Desc = "Memutar emote berulang hingga dihentikan",
		Value = true,
		Callback = function(Value)
			State.EmoteLoopEnabled = Value
			if activeEmoteTrack then
				pcall(function() activeEmoteTrack.Looped = Value end)
			end
		end
	})

	AddButton(EmotesTab, {
		Title = "▶️ Mainkan Emote (FE)",
		Callback = function()
			PlayFeEmote(State.SelectedEmote, State.EmoteLoopEnabled)
		end
	})

	AddButton(EmotesTab, {
		Title = "⏹️ Hentikan Emote",
		Callback = function()
			StopCurrentEmote()
		end
	})

	AddToggle(ToolsTab, {
		Title = "💥 Fling Spin (Tegak ~1,9 Studs di Belakang)",
		Desc = "Tetap tegak lurus, berputar cepat & mengikuti ~1,9 studs di belakang target",
		Value = false,
		Callback = function(Value)
			State.FlingSpinEnabled = Value
			if not Value and not IsAnyFlingActive() then
				ResetCharacterPhysics()
			end
		end
	})

	AddToggle(ToolsTab, {
		Title = "🔫 Auto Fling Sheriff",
		Desc = "Tetap tegak lurus, berputar cepat & mengikuti ~1,9 studs di belakang Sheriff",
		Value = false,
		Callback = function(Value)
			State.AutoFlingSheriff = Value
			if not Value and not IsAnyFlingActive() then
				ResetCharacterPhysics()
			end
		end
	})

	AddToggle(ToolsTab, {
		Title = "🔪 Auto Fling Murderer",
		Desc = "Tetap tegak lurus, berputar cepat & mengikuti ~1,9 studs di belakang Murderer",
		Value = false,
		Callback = function(Value)
			State.AutoFlingMurderer = Value
			if not Value and not IsAnyFlingActive() then
				ResetCharacterPhysics()
			end
		end
	})

	AddToggle(ToolsTab, {
		Title = "🛡️ Anti-Cheat Bypasser",
		Desc = "Memblokir kick/ban lokal, remote anti-cheat umum, & kecepatan tidak wajar",
		Value = true,
		Callback = function(Value)
			State.AntiCheatBypass = Value
		end
	})

	AddToggle(ToolsTab, {
		Title = "🛡️ Anti Fling",
		Value = false,
		Callback = function(Value)
			State.AntiFlingEnabled = Value
		end
	})

	AddToggle(ToolsTab, {
		Title = "🌀 Anti Spin",
		Value = false,
		Callback = function(Value)
			State.AntiSpinEnabled = Value
		end
	})

	AddButton(ToolsTab, {
		Title = "📋 Salin CFrame Karakter",
		Callback = function()
			local char = LocalPlayer.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hrp then
				local pos = hrp.Position
				local result = string.format("CFrame.new(%.1f, %.1f, %.1f)", pos.X, pos.Y, pos.Z)
				pcall(function()
					if setclipboard then setclipboard(result) end
				end)
			end
		end
	})

	AddButton(ToolsTab, {
		Title = "❌ Tutup & Hentikan Script",
		Callback = function()
			State.ScriptRunning = false
			State.AutoCoinsV1 = false
			State.AutoCoinsV2 = false
			State.GunDropESPEnabled = false
			State.AutoTeleportGunDrop = false
			State.AntiCheatBypass = false
			State.SilentAimEnabled = false
			State.ShiftLockAimEnabled = false
			State.ESPEnabled = false
			State.FlingSpinEnabled = false
			State.AutoFlingSheriff = false
			State.AutoFlingMurderer = false
			StopCurrentEmote()
			ClearGunDropESP()
			if NoclipConnection then NoclipConnection:Disconnect() end
			if FpsGui then pcall(function() FpsGui:Destroy() end) end
			if ShootGui then pcall(function() ShootGui:Destroy() end) end
			ResetCharacterPhysics()
			UnlockCamera()
			pcall(function() Window:Destroy() end)
		end
	})

	-- ==========================================
	-- BACKGROUND LOOPS
	-- ==========================================

	task.spawn(function()
		while State.ScriptRunning do
			if IsAnyFlingActive() then
				pcall(function()
					local _, _, tHrp, tHum = nil, nil, nil, nil
					if State.AutoFlingMurderer then
						_, _, tHrp, tHum = GetTargetByRole("Murderer")
					elseif State.AutoFlingSheriff then
						_, _, tHrp, tHum = GetTargetByRole("Sheriff")
					elseif State.FlingSpinEnabled then
						_, _, tHrp, tHum = GetNearestPlayerTarget()
					end

					if tHrp then
						FlingAtTarget(tHrp, tHum)
					else
						ResetCharacterPhysics()
					end
				end)
				Services.RunService.Heartbeat:Wait()
			else
				task.wait(0.25)
			end
		end
	end)

	task.spawn(function()
		while State.ScriptRunning do
			if State.ShiftLockAimEnabled then
				pcall(function()
					local _, _, tHrp = GetMurdererTarget()
					if tHrp then
						Camera.CFrame = CFrame.new(Camera.CFrame.Position, tHrp.Position)
					end
				end)
				task.wait()
			else
				task.wait(0.3)
			end
		end
	end)

	task.spawn(function()
		while State.ScriptRunning do
			if State.GunDropESPEnabled then
				pcall(function()
					for _, obj in ipairs(Services.Workspace:GetDescendants()) do
						if obj.Name:lower() == "gundrop" then
							ApplyGunDropESP(obj)
						end
					end
				end)
				task.wait(0.5)
			else
				task.wait(1)
			end
		end
	end)

	task.spawn(function()
		local hasTeleportedForGun = false
		while State.ScriptRunning do
			if State.AutoTeleportGunDrop then
				pcall(function()
					local gunDrop = nil
					for _, obj in ipairs(Services.Workspace:GetDescendants()) do
						if obj.Name:lower() == "gundrop" and (obj:IsA("BasePart") or obj:IsA("Model")) then
							gunDrop = GetGunDropAdornee(obj)
							if gunDrop then break end
						end
					end

					if gunDrop and not hasTeleportedForGun then
						local char = LocalPlayer.Character
						local hrp = char and char:FindFirstChild("HumanoidRootPart")
						local hum = char and char:FindFirstChildOfClass("Humanoid")

						if hrp and hum and hum.Health > 0 then
							hasTeleportedForGun = true
							local originalPos = hrp.CFrame

							hum.PlatformStand = true
							hrp.Anchored = false
							hrp.CFrame = gunDrop.CFrame + Vector3.new(0, 4, 0)
							hrp.AssemblyLinearVelocity = Vector3.new(0, -4, 0)

							task.wait(1.1)

							hrp.AssemblyLinearVelocity = Vector3.zero
							hrp.AssemblyAngularVelocity = Vector3.zero
							hrp.CFrame = originalPos
							hum.PlatformStand = false
						end
					elseif not gunDrop then
						hasTeleportedForGun = false
					end
				end)
				task.wait(0.5)
			else
				hasTeleportedForGun = false
				task.wait(1)
			end
		end
	end)

	task.spawn(function()
		while State.ScriptRunning do
			if State.ESPEnabled then
				pcall(function()
					for _, plr in ipairs(Services.Players:GetPlayers()) do
						if plr ~= LocalPlayer and plr.Character then
							local char = plr.Character
							local hl = char:FindFirstChild("CrypaxESPHighlight")
							if not hl then
								hl = Instance.new("Highlight")
								hl.Name = "CrypaxESPHighlight"
								hl.Adornee = char
								hl.Parent = char
								hl.FillTransparency = 0.5
								hl.OutlineTransparency = 0
							end
							local role = GetPlayerRole(plr)
							if role == "Murderer" then
								hl.FillColor = Color3.fromRGB(255, 50, 50)
								hl.OutlineColor = Color3.fromRGB(255, 0, 0)
							elseif role == "Sheriff" then
								hl.FillColor = Color3.fromRGB(50, 100, 255)
								hl.OutlineColor = Color3.fromRGB(0, 0, 255)
							else
								hl.FillColor = Color3.fromRGB(50, 255, 50)
								hl.OutlineColor = Color3.fromRGB(0, 255, 0)
							end
						end
					end
				end)
				task.wait(0.5)
			else
				task.wait(1)
			end
		end
	end)

	task.spawn(function()
		while State.ScriptRunning do
			if State.AutoCoinsV1 then
				if State.MyCollectedCount >= MAX_BAG_COINS_V1 then
					State.AutoCoinsV1 = false
					if AutoCoinsV1Toggle and AutoCoinsV1Toggle.Set then
						pcall(function() AutoCoinsV1Toggle:Set(false) end)
					end
					TeleportBackToMatchStart()
					task.wait(0.2)
					continue
				end

				local char = LocalPlayer.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")

				if hrp and hum and hum.Health > 0 then
					if not matchStartCFrame then
						matchStartCFrame = hrp.CFrame
					end
					if not CoinRemote or not CoinRemote.Parent then
						CoinRemote = GetCoinRemote()
					end
					local coin = GetNearestCoin()
					if coin and coin.Parent then
						local coinPos = coin.Position
						collectedCoins[coin] = true

						if State.FarmMethod == "Teleport" then
							hum.PlatformStand = true
							hrp.Anchored = false
							hrp.CFrame = CFrame.new(coinPos + Vector3.new(0, 3, 0))
							hrp.AssemblyLinearVelocity = Vector3.zero
							hrp.AssemblyAngularVelocity = Vector3.zero
							if CoinRemote and coin.Parent then
								pcall(function() CoinRemote:FireServer(coin) end)
							end
							task.wait(0.15)
						else
							hrp.Anchored = false
							hum.PlatformStand = false
							local targetCF = State.FarmMode == "Underground"
								and (CFrame.new(coinPos.X, coinPos.Y - 2.8, coinPos.Z) * CFrame.Angles(math.rad(90), 0, 0))
								or CFrame.new(coinPos.X, coinPos.Y + 2, coinPos.Z)

							local startCF = hrp.CFrame
							local dist = (hrp.Position - targetCF.Position).Magnitude
							local travelTime = math.max(dist / State.TweenSpeed, 0.05)
							local elapsed = 0

							while elapsed < travelTime and State.AutoCoinsV1 and coin.Parent and hum.Health > 0 do
								local dt = task.wait()
								elapsed += dt
								hrp.CFrame = startCF:Lerp(targetCF, math.clamp(elapsed / travelTime, 0, 1))
								hrp.AssemblyLinearVelocity = Vector3.zero
								hrp.AssemblyAngularVelocity = Vector3.zero
							end

							if CoinRemote and coin.Parent then
								pcall(function() CoinRemote:FireServer(coin) end)
							end
						end

						State.MyCollectedCount += 1
						if State.MyCollectedCount >= MAX_BAG_COINS_V1 then
							State.AutoCoinsV1 = false
							if AutoCoinsV1Toggle and AutoCoinsV1Toggle.Set then
								pcall(function() AutoCoinsV1Toggle:Set(false) end)
							end
							TeleportBackToMatchStart()
						end
					else
						task.wait(0.15)
					end
				else
					task.wait(0.5)
				end
			else
				task.wait(0.2)
			end
		end
	end)

	task.spawn(function()
		while State.ScriptRunning do
			if State.AutoCoinsV2 then
				local char = LocalPlayer.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")

				if hrp and hum and hum.Health > 0 then
					if not CoinRemote or not CoinRemote.Parent then
						CoinRemote = GetCoinRemote()
					end
					hum.PlatformStand = true
					local coin = GetNearestCoin()

					if coin and coin.Parent then
						hrp.Anchored = false
						local coinPos = coin.Position
						collectedCoins[coin] = true

						hrp.CFrame = CFrame.new(coinPos + Vector3.new(0, 3, 0))
						hrp.AssemblyLinearVelocity = Vector3.zero
						hrp.AssemblyAngularVelocity = Vector3.zero

						if CoinRemote and coin.Parent then
							pcall(function() CoinRemote:FireServer(coin) end)
						end

						task.wait(State.CollectDelayV2)

						if State.AutoCoinsV2 and hrp and hrp.Parent then
							hrp.CFrame = SAFE_SPOT
							hrp.AssemblyLinearVelocity = Vector3.zero
							hrp.AssemblyAngularVelocity = Vector3.zero
							hrp.Anchored = true
							task.wait(State.WaitDelayV2)
						end
					else
						hrp.CFrame = SAFE_SPOT
						hrp.AssemblyLinearVelocity = Vector3.zero
						hrp.AssemblyAngularVelocity = Vector3.zero
						hrp.Anchored = true
						task.wait(0.2)
					end
				else
					task.wait(0.5)
				end
			else
				task.wait(0.2)
			end
		end
	end)
end

local function createKeyGateGui()
	local parentGui = nil
	pcall(function()
		if gethui then
			parentGui = gethui()
		end
	end)
	if not parentGui then
		parentGui = LocalPlayer:WaitForChild("PlayerGui")
	end

	local oldGui = parentGui:FindFirstChild("PegasusKeyGate")
	if oldGui then
		oldGui:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "PegasusKeyGate"
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.IgnoreGuiInset = true
	screenGui.Parent = parentGui

	local overlay = Instance.new("Frame")
	overlay.Name = "Overlay"
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = Color3.fromRGB(12, 14, 20)
	overlay.BackgroundTransparency = 0.25
	overlay.BorderSizePixel = 0
	overlay.Parent = screenGui

	local card = Instance.new("Frame")
	card.Name = "Card"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.new(0.5, 0, 0.5, 0)
	card.Size = UDim2.fromOffset(330, 210)
	card.BackgroundColor3 = Color3.fromRGB(22, 26, 36)
	card.BorderSizePixel = 0
	card.Parent = overlay

	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 12)
	cardCorner.Parent = card

	local sizeConstraint = Instance.new("UISizeConstraint")
	sizeConstraint.MaxSize = Vector2.new(350, 225)
	sizeConstraint.MinSize = Vector2.new(260, 185)
	sizeConstraint.Parent = card

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.new(1, -24, 0, 24)
	titleLabel.Position = UDim2.new(0, 12, 0, 14)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Text = "PEGASUS HUB KEY"
	titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	titleLabel.TextScaled = true
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.Parent = card

	local inputBox = Instance.new("TextBox")
	inputBox.Size = UDim2.new(1, -24, 0, 38)
	inputBox.Position = UDim2.new(0, 12, 0, 48)
	inputBox.BackgroundColor3 = Color3.fromRGB(16, 19, 27)
	inputBox.Text = ""
	inputBox.PlaceholderText = "Masukkan key..."
	inputBox.TextColor3 = Color3.fromRGB(255, 255, 255)
	inputBox.PlaceholderColor3 = Color3.fromRGB(140, 148, 166)
	inputBox.TextScaled = true
	inputBox.ClearTextOnFocus = false
	inputBox.Font = Enum.Font.Gotham
	inputBox.Parent = card

	local inputCorner = Instance.new("UICorner")
	inputCorner.CornerRadius = UDim.new(0, 8)
	inputCorner.Parent = inputBox

	local statusLabel = Instance.new("TextLabel")
	statusLabel.Size = UDim2.new(1, -24, 0, 36)
	statusLabel.Position = UDim2.new(0, 12, 0, 94)
	statusLabel.BackgroundTransparency = 1
	statusLabel.Text = "Tekan Get Key untuk link"
	statusLabel.TextColor3 = Color3.fromRGB(200, 208, 224)
	statusLabel.TextScaled = true
	statusLabel.Font = Enum.Font.Gotham
	statusLabel.Parent = card

	local getKeyBtn = Instance.new("TextButton")
	getKeyBtn.Size = UDim2.new(0.5, -16, 0, 38)
	getKeyBtn.Position = UDim2.new(0, 12, 1, -50)
	getKeyBtn.BackgroundColor3 = Color3.fromRGB(52, 86, 156)
	getKeyBtn.Text = "Get Key"
	getKeyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	getKeyBtn.TextScaled = true
	getKeyBtn.Font = Enum.Font.GothamBold
	getKeyBtn.Parent = card

	local getCorner = Instance.new("UICorner")
	getCorner.CornerRadius = UDim.new(0, 8)
	getCorner.Parent = getKeyBtn

	local checkKeyBtn = Instance.new("TextButton")
	checkKeyBtn.Size = UDim2.new(0.5, -16, 0, 38)
	checkKeyBtn.Position = UDim2.new(0.5, 4, 1, -50)
	checkKeyBtn.BackgroundColor3 = Color3.fromRGB(42, 148, 92)
	checkKeyBtn.Text = "Check Key"
	checkKeyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	checkKeyBtn.TextScaled = true
	checkKeyBtn.Font = Enum.Font.GothamBold
	checkKeyBtn.Parent = card

	local checkCorner = Instance.new("UICorner")
	checkCorner.CornerRadius = UDim.new(0, 8)
	checkCorner.Parent = checkKeyBtn

	getKeyBtn.MouseButton1Click:Connect(function()
		local urlTarget = tostring(GET_KEY_URL)
		copyToClipboardSafe(urlTarget)
		statusLabel.TextColor3 = Color3.fromRGB(255, 210, 90)
		statusLabel.Text = "Link: " .. urlTarget
	end)

	checkKeyBtn.MouseButton1Click:Connect(function()
		local entered = string.gsub(inputBox.Text or "", "^%s*(.-)%s*$", "%1")
		if entered == REQUIRED_KEY then
			statusLabel.TextColor3 = Color3.fromRGB(120, 220, 160)
			statusLabel.Text = "Key benar! Membuka..."
			task.wait(0.25)
			screenGui:Destroy()
			loadMainHub()
		else
			statusLabel.TextColor3 = Color3.fromRGB(255, 105, 105)
			statusLabel.Text = "Key salah!"
		end
	end)
end

createKeyGateGui()
