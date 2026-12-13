local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualUser = game:GetService("VirtualUser")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer

-- منع الطرد بسبب الخمول (Anti-AFK) مع الحفاظ على أزرار اللمس
LocalPlayer.Idled:Connect(function()
	VirtualUser:CaptureController()
	VirtualUser:ClickButton2(Vector2.new())
	if UserInputService.TouchEnabled then
		local pg = LocalPlayer:FindFirstChild("PlayerGui")
		local tg = pg and pg:FindFirstChild("TouchGui")
		if tg then tg.Enabled = true end
	end
end)

local guiParent = (type(gethui) == "function" and gethui()) or LocalPlayer:WaitForChild("PlayerGui")
if guiParent:FindFirstChild("TrashTitansDeltaUI") then
	guiParent.TrashTitansDeltaUI:Destroy()
end

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10)
local CollectTrash = Remotes and Remotes:FindFirstChild("CollectTrash")
local DepositTrash = Remotes and Remotes:FindFirstChild("DepositTrash")
local TrashRequest = Remotes and Remotes:FindFirstChild("TrashRequest")
local BossRequest = Remotes and Remotes:FindFirstChild("BossRequest")
local InvasionReq = Remotes and Remotes:FindFirstChild("InvasionRequest")
local GetPlayerData = Remotes and Remotes:FindFirstChild("GetPlayerData")

local Config = {
	AutoFarm = false,
	AutoBoss = true,
	AutoFarm2 = false,
	AutoBoss2 = false,
	HoverHeight = 6.5,
	FarmOffsetY = 2
}

-- بناء الواجهة
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "TrashTitansDeltaUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = guiParent

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 235, 0, 246)
MainFrame.Position = UDim2.new(0.03, 0, 0.22, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 8)
mainCorner.Parent = MainFrame

local TitleBar = Instance.new("Frame")
TitleBar.Size = UDim2.new(1, 0, 0, 28)
TitleBar.BackgroundColor3 = Color3.fromRGB(30, 34, 44)
TitleBar.BorderSizePixel = 0
TitleBar.Parent = MainFrame

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 8)
titleCorner.Parent = TitleBar

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -34, 1, 0)
TitleLabel.Position = UDim2.new(0, 10, 0, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = "Trash Titans - Delta Pro"
TitleLabel.TextColor3 = Color3.new(1, 1, 1)
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = 13
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Parent = TitleBar

local MinimizeBtn = Instance.new("TextButton")
MinimizeBtn.Size = UDim2.new(0, 24, 0, 24)
MinimizeBtn.Position = UDim2.new(1, -26, 0, 2)
MinimizeBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 65)
MinimizeBtn.Text = "-"
MinimizeBtn.TextColor3 = Color3.new(1, 1, 1)
MinimizeBtn.Font = Enum.Font.GothamBold
MinimizeBtn.TextSize = 14
MinimizeBtn.Parent = TitleBar

local minCorner = Instance.new("UICorner")
minCorner.CornerRadius = UDim.new(0, 6)
minCorner.Parent = MinimizeBtn

local ContentHolder = Instance.new("Frame")
ContentHolder.Size = UDim2.new(1, 0, 1, -28)
ContentHolder.Position = UDim2.new(0, 0, 0, 28)
ContentHolder.BackgroundTransparency = 1
ContentHolder.Parent = MainFrame

local StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(1, -16, 0, 20)
StatusLabel.Position = UDim2.new(0, 8, 0, 4)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Text = "Status: Waiting for Boss"
StatusLabel.TextColor3 = Color3.fromRGB(180, 190, 210)
StatusLabel.Font = Enum.Font.Gotham
StatusLabel.TextSize = 11
StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
StatusLabel.Parent = ContentHolder

local isMinimized = false
MinimizeBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	ContentHolder.Visible = not isMinimized
	MinimizeBtn.Text = isMinimized and "+" or "-"
	MainFrame.Size = isMinimized and UDim2.new(0, 235, 0, 28) or UDim2.new(0, 235, 0, 246)
end)

local function updateStatus(text, color)
	StatusLabel.Text = "Status: " .. text
	StatusLabel.TextColor3 = color or Color3.fromRGB(180, 190, 210)
end

local isSellingMode = false
local lastTpZone = nil
local lastButtonAttempt = 0
local lastDataCheck = 0
local cachedCur, cachedMax = 0, 1
local shouldGoRiverAFK = false
local toggleButtons = {}

local function getBagCapacity()
	local gui = LocalPlayer:FindFirstChild("PlayerGui")
	if gui then
		for _, v in ipairs(gui:GetDescendants()) do
			if (v:IsA("TextLabel") or v:IsA("TextButton")) and v.Visible then
				local t = v.Text:upper()
				local cur, max = t:match("CAPACITY%s*:?%s*([%d,]+)%s*/%s*([%d,]+)")
				if cur and max then
					local cNum = tonumber((cur:gsub(",", "")))
					local mNum = tonumber((max:gsub(",", "")))
					if cNum and mNum and mNum > 0 then
						cachedCur, cachedMax = cNum, mNum
						return cNum, mNum
					end
				end

				if t:find("BACKPACK FULL") or t:find("STAND ON THE GREEN DEPOSIT PAD") then
					cachedCur = cachedMax
					return cachedMax, cachedMax
				end
			end
		end
	end

	if GetPlayerData and GetPlayerData:IsA("RemoteFunction") and (os.clock() - lastDataCheck) >= 0.6 then
		lastDataCheck = os.clock()
		local ok, data = pcall(function()
			return GetPlayerData:InvokeServer()
		end)
		if ok and type(data) == "table" then
			local bag = data.Bag or data.Backpack or data.Trash
			local cap = data.Capacity or data.MaxBag or data.MaxCapacity
			if type(bag) == "number" and type(cap) == "number" and cap > 0 then
				cachedCur, cachedMax = bag, cap
				return bag, cap
			end
		end
	end

	return cachedCur, cachedMax
end

local function refreshToggleVisual(key, label)
	local btn = toggleButtons[key]
	if not btn then return end
	btn.Text = label .. (Config[key] and ": ON" or ": OFF")
	btn.BackgroundColor3 = Config[key] and Color3.fromRGB(35, 145, 65) or Color3.fromRGB(150, 40, 40)
end

local function setToggleState(key, state, label)
	Config[key] = state
	refreshToggleVisual(key, label)
end

local function makeToggle(label, yPos, key)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0.92, 0, 0, 36)
	btn.Position = UDim2.new(0.04, 0, 0, yPos)
	btn.BackgroundColor3 = Config[key] and Color3.fromRGB(35, 145, 65) or Color3.fromRGB(150, 40, 40)
	btn.TextColor3 = Color3.new(1, 1, 1)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 13
	btn.Text = label .. (Config[key] and ": ON" or ": OFF")
	btn.Parent = ContentHolder
	toggleButtons[key] = btn

	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 6)
	btnCorner.Parent = btn

	btn.MouseButton1Click:Connect(function()
		Config[key] = not Config[key]
		refreshToggleVisual(key, label)

		if key == "AutoFarm" then
			if Config.AutoFarm then
				setToggleState("AutoFarm2", false, "Auto Farm 2")
				local cur = getBagCapacity()
				isSellingMode = (cur > 0)
			else
				isSellingMode = false
			end
			lastTpZone = nil
		elseif key == "AutoFarm2" then
			if Config.AutoFarm2 then
				setToggleState("AutoFarm", false, "Auto Farm")
				local cur = getBagCapacity()
				isSellingMode = (cur > 0)
			else
				isSellingMode = false
			end
			lastTpZone = nil
		elseif key == "AutoBoss" then
			if Config.AutoBoss then
				setToggleState("AutoBoss2", false, "Auto Boss 2")
			end
			shouldGoRiverAFK = false
			lastTpZone = nil
		elseif key == "AutoBoss2" then
			if Config.AutoBoss2 then
				setToggleState("AutoBoss", false, "Auto Boss")
			end
			shouldGoRiverAFK = false
			lastTpZone = nil
		end

		if not Config.AutoFarm and not Config.AutoBoss and not Config.AutoFarm2 and not Config.AutoBoss2 then
			updateStatus("Idle", Color3.fromRGB(180, 190, 210))
		end
	end)
end

makeToggle("Auto Farm", 28, "AutoFarm")
makeToggle("Auto Boss", 70, "AutoBoss")
makeToggle("Auto Farm 2", 112, "AutoFarm2")
makeToggle("Auto Boss 2", 154, "AutoBoss2")

-- دوال مساعدة
local function getHRP()
	local char = LocalPlayer.Character
	if not char then return nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil end
	return char:FindFirstChild("HumanoidRootPart")
end

local function getButtonStateText(btn)
	if (btn:IsA("TextButton") or btn:IsA("TextLabel")) and btn.Text ~= "" then
		local upper = btn.Text:upper()
		if upper:find("ON") or upper:find("OFF") then
			return upper
		end
	end
	for _, d in ipairs(btn:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then
			local upper = d.Text:upper()
			if upper:find("ON") or upper:find("OFF") then
				return upper
			end
		end
	end
	return ""
end

local function triggerGuiButton(btn)
	if not btn then return end
	if type(firesignal) == "function" then
		pcall(function() firesignal(btn.MouseButton1Click) end)
		pcall(function() firesignal(btn.MouseButton1Down) end)
		pcall(function() firesignal(btn.Activated) end)
	end
	if type(getconnections) == "function" then
		for _, sigName in ipairs({"MouseButton1Click", "MouseButton1Down", "Activated"}) do
			local ok, conns = pcall(function() return getconnections(btn[sigName]) end)
			if ok and type(conns) == "table" then
				for _, conn in ipairs(conns) do
					pcall(function() conn:Fire() end)
				end
			end
		end
	end
end

local function ensureAutoButtonOn(btnName)
	if (os.clock() - lastButtonAttempt) < 1.0 then return end
	local gui = LocalPlayer:FindFirstChild("PlayerGui")
	local gameUI = gui and gui:FindFirstChild("GameUI")
	local btn = gameUI and gameUI:FindFirstChild(btnName, true)
	if not btn or not btn.Visible then return end

	local stateText = getButtonStateText(btn)
	if stateText:find("OFF") then
		lastButtonAttempt = os.clock()
		triggerGuiButton(btn)
	end
end

local function getWorldFolder(worldNum)
	if worldNum == 2 then
		return workspace:FindFirstChild("World2")
	end
	return workspace:FindFirstChild("Map")
end

local function getPartOrModelCFrame(target, hrp)
	if not target then return nil end
	if target:IsA("BasePart") then return target.CFrame end

	if target:IsA("Model") then
		if target.PrimaryPart then return target.PrimaryPart.CFrame end
		local ok, pivot = pcall(function() return target:GetPivot() end)
		if ok and pivot then return pivot end
	end

	local bestPart, bestDist = nil, math.huge
	for _, desc in ipairs(target:GetDescendants()) do
		if desc:IsA("BasePart") and desc.Position.Magnitude > 1 then
			if hrp then
				local d = (desc.Position - hrp.Position).Magnitude
				if d < bestDist then
					bestDist = d
					bestPart = desc
				end
			else
				return desc.CFrame
			end
		end
	end

	return bestPart and bestPart.CFrame or nil
end

local function getZoneCFrame(worldNum, zoneName, hrp)
	local worldFolder = getWorldFolder(worldNum)
	local zones = worldFolder and worldFolder:FindFirstChild("Zones")
	local zone = (zones and zones:FindFirstChild(zoneName)) or (worldFolder and worldFolder:FindFirstChild(zoneName, true))
	if not zone and worldNum == 1 then
		local rootZones = workspace:FindFirstChild("Zones")
		zone = rootZones and rootZones:FindFirstChild(zoneName)
	end
	if not zone then return nil end

	local inner = zone:FindFirstChild("Inner", true)
	if inner and inner:IsA("BasePart") then
		return inner.CFrame
	end

	return getPartOrModelCFrame(zone, hrp)
end

local function getRiverCFrame(worldNum, hrp)
	local worldFolder = getWorldFolder(worldNum)
	if not worldFolder then return nil end
	local river = worldFolder:FindFirstChild("River") or worldFolder:FindFirstChild("Pond")
	if not river then return nil end
	local water = river:FindFirstChild("River_Water") or river:FindFirstChildWhichIsA("BasePart", true)
	return getPartOrModelCFrame(water or river, hrp)
end

local function tpOnceIfNeeded(hrp, cf, zoneKey)
	if not hrp or not cf then return end
	local dist = (hrp.Position - cf.Position).Magnitude
	if lastTpZone ~= zoneKey or dist > 12 then
		lastTpZone = zoneKey
		local targetPos = cf.Position + Vector3.new(0, Config.FarmOffsetY, 0)
		hrp.CFrame = CFrame.new(targetPos, cf.Position + cf.LookVector)
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	end
end

local function swingTool()
	local char = LocalPlayer.Character
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end

	local tool = char:FindFirstChildOfClass("Tool") or LocalPlayer.Backpack:FindFirstChildOfClass("Tool")
	if tool then
		if tool.Parent == LocalPlayer.Backpack then
			hum:EquipTool(tool)
		end
		pcall(function()
			tool:Activate()
		end)
		if type(firesignal) == "function" then
			pcall(function() firesignal(tool.Activated) end)
		end
	end
end

local function getBossRoot(m)
	if not m then return nil end
	if m:IsA("BasePart") then return m end
	local hrp = m:FindFirstChild("HumanoidRootPart", true)
	if hrp and hrp:IsA("BasePart") then return hrp end
	if m:IsA("Model") and m.PrimaryPart then return m.PrimaryPart end
	local head = m:FindFirstChild("Head", true)
	if head and head:IsA("BasePart") then return head end
	return m:FindFirstChildWhichIsA("BasePart", true)
end

local function isBossAlive(m)
	if not m or not m.Parent then return false end

	local hum = m:FindFirstChildOfClass("Humanoid") or m:FindFirstChildWhichIsA("Humanoid", true)
	if hum and hum.Health <= 0 then
		return false
	end

	if m:GetAttribute("Dead") == true or m:GetAttribute("Defeated") == true then
		return false
	end
	for _, attrName in ipairs({"HP", "Health", "CurrentHP"}) do
		local val = m:GetAttribute(attrName)
		if type(val) == "number" and val <= 0 then
			return false
		end
	end

	for _, child in ipairs(m:GetDescendants()) do
		if (child:IsA("NumberValue") or child:IsA("IntValue")) and (child.Name == "HP" or child.Name == "Health" or child.Name == "CurrentHP") then
			if child.Value <= 0 then return false end
		elseif child:IsA("BoolValue") and (child.Name == "Dead" or child.Name == "Defeated") then
			if child.Value == true then return false end
		elseif child.Name == "BossBar" and child:IsA("BillboardGui") then
			if not child.Enabled then return false end
			for _, lbl in ipairs(child:GetDescendants()) do
				if lbl:IsA("TextLabel") then
					local txt = lbl.Text:upper()
					if txt:find("DEFEATED") or txt:match("^%s*0%s*/") then
						return false
					end
				end
			end
		end
	end

	return true
end

local function getNearestBoss(hrp)
	if not hrp then return nil, nil end
	local folders = {
		workspace:FindFirstChild("Monsters"),
		workspace:FindFirstChild("InvasionAliens")
	}

	local w2 = workspace:FindFirstChild("World2")
	if w2 then
		table.insert(folders, w2:FindFirstChild("Monsters"))
		table.insert(folders, w2:FindFirstChild("InvasionAliens"))
	end

	local closestRoot, closestModel, bestDist = nil, nil, math.huge

	for _, folder in ipairs(folders) do
		if folder then
			for _, m in ipairs(folder:GetChildren()) do
				if isBossAlive(m) then
					local root = getBossRoot(m)
					if root and root:IsA("BasePart") then
						local d = (root.Position - hrp.Position).Magnitude
						if d < bestDist then
							bestDist = d
							closestRoot = root
							closestModel = m
						end
					end
				end
			end
		end
	end

	if not closestRoot then
		for _, desc in ipairs(workspace:GetDescendants()) do
			if desc.Name == "BossBar" and desc:IsA("BillboardGui") and desc.Enabled then
				local model = desc:FindFirstAncestorOfClass("Model")
				if model and model ~= LocalPlayer.Character and not Players:GetPlayerFromCharacter(model) then
					local mapFolder = workspace:FindFirstChild("Map")
					if (not mapFolder or not model:IsDescendantOf(mapFolder)) and isBossAlive(model) then
						local root = getBossRoot(model)
						if root then
							local d = (root.Position - hrp.Position).Magnitude
							if d < bestDist then
								bestDist = d
								closestRoot = root
								closestModel = model
							end
						end
					end
				end
			end
		end
	end

	return closestRoot, closestModel
end

local function getNextBossCrate(hrp)
	if not hrp then return nil, nil end
	local w2 = workspace:FindFirstChild("World2")
	local crateFolders = {
		workspace:FindFirstChild("BossCrates"),
		w2 and w2:FindFirstChild("BossCrates")
	}

	local bestCrate, bestRoot, bestDist = nil, nil, 600
	for _, folder in ipairs(crateFolders) do
		if folder then
			for _, crate in ipairs(folder:GetChildren()) do
				local root = getBossRoot(crate)
				if root then
					local d = (root.Position - hrp.Position).Magnitude
					if d < bestDist then
						bestDist = d
						bestCrate = crate
						bestRoot = root
					end
				end
			end
		end
	end
	return bestCrate, bestRoot
end

local function collectCrate(crate, root, hrp)
	if not crate or not root or not hrp then return end
	local targetPos = root.Position + Vector3.new(0, 2.5, 0)
	hrp.CFrame = CFrame.new(targetPos, root.Position)
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero

	for _, desc in ipairs(crate:GetDescendants()) do
		if desc:IsA("ProximityPrompt") and desc.Enabled then
			if type(fireproximityprompt) == "function" then
				pcall(function() fireproximityprompt(desc) end)
				pcall(function() fireproximityprompt(desc, 0) end)
			end
			pcall(function()
				desc:InputHoldBegin()
				task.wait((desc.HoldDuration or 0) + 0.05)
				desc:InputHoldEnd()
			end)
		elseif desc:IsA("ClickDetector") then
			if type(fireclickdetector) == "function" then
				pcall(function() fireclickdetector(desc) end)
			end
		end
	end

	local pg = LocalPlayer:FindFirstChild("PlayerGui")
	local ppGui = pg and pg:FindFirstChild("ProximityPrompts")
	if ppGui then
		for _, btn in ipairs(ppGui:GetDescendants()) do
			if (btn:IsA("TextButton") or btn:IsA("ImageButton")) and btn.Visible then
				triggerGuiButton(btn)
			end
		end
	end
end

-- تعطيل الدائرة الحمراء (BossWarnings / BossFX) وتصادم اللاعبين الآخرين
local function disablePartHazard(part)
	if part:IsA("BasePart") then
		pcall(function()
			part.CanTouch = false
			part.CanQuery = false
		end)
	end
end

local bossWarnings = workspace:FindFirstChild("BossWarnings")
if bossWarnings then
	bossWarnings.DescendantAdded:Connect(function(desc)
		if Config.AutoBoss or Config.AutoBoss2 then
			disablePartHazard(desc)
		end
	end)
end

task.spawn(function()
	while task.wait(0.25) do
		if Config.AutoBoss or Config.AutoBoss2 then
			local bw = workspace:FindFirstChild("BossWarnings")
			if bw then
				for _, w in ipairs(bw:GetDescendants()) do
					disablePartHazard(w)
				end
			end

			local bfx = workspace:FindFirstChild("BossFX")
			if bfx then
				for _, fx in ipairs(bfx:GetDescendants()) do
					disablePartHazard(fx)
				end
			end

			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= LocalPlayer and plr.Character then
					for _, part in ipairs(plr.Character:GetDescendants()) do
						if part:IsA("BasePart") then
							pcall(function()
								part.CanTouch = false
								part.CanCollide = false
							end)
						end
					end
				end
			end
		end
	end
end)

-- حلقة التجميع والبيع (العالم الأول والعالم الثاني) + جمع الصناديق + AFK في البحيرة
task.spawn(function()
	while task.wait(0.25) do
		local hrp = getHRP()
		if not hrp then continue end

		local activeBossWorld = Config.AutoBoss and 1 or (Config.AutoBoss2 and 2 or nil)
		local activeBoss = activeBossWorld and getNearestBoss(hrp)

		if activeBossWorld and activeBoss then
			shouldGoRiverAFK = true
			lastTpZone = nil
			continue
		end

		-- بعد قتل الزعماء: جمع الصناديق الساقطة
		if activeBossWorld then
			local crate, crateRoot = getNextBossCrate(hrp)
			if crate and crateRoot then
				shouldGoRiverAFK = true
				lastTpZone = nil
				updateStatus("Stealing Crates W" .. activeBossWorld, Color3.fromRGB(130, 195, 255))
				collectCrate(crate, crateRoot, hrp)
				continue
			end
		end

		-- Auto Farm (W1 أو W2)
		local farmWorld = Config.AutoFarm and 1 or (Config.AutoFarm2 and 2 or nil)
		if farmWorld then
			local cur, max = getBagCapacity()

			if not isSellingMode and cur >= max and max > 0 then
				isSellingMode = true
			elseif isSellingMode and cur <= 0 then
				isSellingMode = false
			end

			if isSellingMode then
				updateStatus("W" .. farmWorld .. " Selling (" .. cur .. "/" .. max .. ")", Color3.fromRGB(245, 195, 65))
				local sellCF = getZoneCFrame(farmWorld, "SellZone", hrp)
				tpOnceIfNeeded(hrp, sellCF, "W" .. farmWorld .. "_SellZone")
				ensureAutoButtonOn("AutoSellButton")
				pcall(function()
					if DepositTrash then DepositTrash:FireServer() end
					if TrashRequest then TrashRequest:FireServer("Deposit") end
				end)
			else
				updateStatus("W" .. farmWorld .. " Collecting (" .. cur .. "/" .. max .. ")", Color3.fromRGB(85, 215, 130))
				local collectCF = getZoneCFrame(farmWorld, "CollectZone", hrp)
				tpOnceIfNeeded(hrp, collectCF, "W" .. farmWorld .. "_CollectZone")
				ensureAutoButtonOn("AutoCollectButton")
				swingTool()
				pcall(function()
					if CollectTrash then CollectTrash:FireServer() end
					if TrashRequest then TrashRequest:FireServer("Collect") end
				end)
			end
		elseif activeBossWorld and shouldGoRiverAFK then
			-- الوقوف AFK في البحيرة بعد قتل الزعماء وجمع الصناديق
			updateStatus("AFK in Lake W" .. activeBossWorld, Color3.fromRGB(115, 210, 245))
			local riverCF = getRiverCFrame(activeBossWorld, hrp)
			tpOnceIfNeeded(hrp, riverCF, "W" .. activeBossWorld .. "_River")
		else
			lastTpZone = nil
		end
	end
end)

-- تمركز آمن فوق الزعيم في Heartbeat لتفادي الدائرة الحمراء ومنع Knockback
RunService.Heartbeat:Connect(function()
	local activeBossWorld = Config.AutoBoss and 1 or (Config.AutoBoss2 and 2 or nil)
	if not activeBossWorld then return end

	local hrp = getHRP()
	local bossRoot = hrp and getNearestBoss(hrp)
	if hrp and bossRoot then
		shouldGoRiverAFK = true
		updateStatus("Fighting Boss W" .. activeBossWorld, Color3.fromRGB(255, 105, 105))
		local safeHover = bossRoot.Position + Vector3.new(0, Config.HoverHeight, 0)
		hrp.CFrame = CFrame.new(safeHover, bossRoot.Position)
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	elseif not Config.AutoFarm and not Config.AutoFarm2 and not shouldGoRiverAFK then
		updateStatus("Waiting for Boss W" .. activeBossWorld, Color3.fromRGB(180, 190, 210))
	end
end)

-- هجوم وإرسال طلبات الزعيم بمعدل مستقر
task.spawn(function()
	while task.wait(0.18) do
		if Config.AutoBoss or Config.AutoBoss2 then
			local hrp = getHRP()
			local bossRoot, bossModel = hrp and getNearestBoss(hrp)
			if hrp and bossRoot then
				swingTool()
				pcall(function()
					if BossRequest then
						BossRequest:FireServer(bossModel or bossRoot.Parent)
						BossRequest:FireServer()
					end
					if InvasionReq then
						InvasionReq:FireServer(bossModel or bossRoot.Parent)
						InvasionReq:FireServer()
					end
				end)
			end
		end
	end
end)
