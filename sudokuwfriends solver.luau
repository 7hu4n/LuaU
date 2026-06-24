local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local RemoteHandler = require(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RemoteHandler"))
local GetHintRemote = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("GetHint")
if GetHintRemote then
	GetHintRemote.Parent = nil
end
local function solveSudoku(grid)
	local function isValid(row, col, num)
		for c = 1, 9 do
			if grid[row][c] == num then return false end
		end
		for r = 1, 9 do
			if grid[r][col] == num then return false end
		end
		local boxRow = math.floor((row - 1) / 3) * 3 + 1
		local boxCol = math.floor((col - 1) / 3) * 3 + 1
		for r = boxRow, boxRow + 2 do
			for c = boxCol, boxCol + 2 do
				if grid[r][c] == num then return false end
			end
		end
		return true
	end

	local function solve()
		for r = 1, 9 do
			for c = 1, 9 do
				if grid[r][c] == 0 then
					for num = 1, 9 do
						if isValid(r, c, num) then
							grid[r][c] = num
							if solve() then return true end
							grid[r][c] = 0
						end
					end
					return false
				end
			end
		end
		return true
	end

	return solve()
end
local function autoSolve(targetBoard)
	if not targetBoard then return end

	local sg = targetBoard:FindFirstChild("SurfaceGui")
	if not sg then return end
	local frame = sg:FindFirstChild("Frame")
	if not frame then return end

	local grid = {}
	local cellRefs = {}
	for r = 1, 9 do
		grid[r] = {}
		cellRefs[r] = {}
		for c = 1, 9 do
			grid[r][c] = 0
			cellRefs[r][c] = nil
		end
	end

	for _, child in ipairs(frame:GetChildren()) do
		if child:IsA("TextButton") and child.Name ~= "ClueTemplate" then
			local row = child:GetAttribute("Row")
			local col = child:GetAttribute("Col")
			if row and col then
				local clueVal = child:FindFirstChild("ClueValue")
				local text = clueVal and clueVal.Text or ""
				if text ~= "" then
					grid[row][col] = tonumber(text) or 0
				end
				cellRefs[row][col] = child
			end
		end
	end

	local originalGrid = {}
	for r = 1, 9 do
		originalGrid[r] = {}
		for c = 1, 9 do
			originalGrid[r][c] = grid[r][c]
		end
	end

	if not solveSudoku(grid) then return end

	local count = 0
	for r = 1, 9 do
		for c = 1, 9 do
			if originalGrid[r][c] == 0 and cellRefs[r][c] then
				RemoteHandler.get(RemoteHandler.Events.Reliable.PlaceNumber):FireServer(cellRefs[r][c], grid[r][c])
				count = count + 1
				task.wait(0.15) -- solving speed
			end
		end
	end

end
local PlacedBoards = workspace:WaitForChild("PlacedBoards")
local function hookHintButton(board)
	local boardInfo = board:FindFirstChild("BoardInfo")
	if not boardInfo then return end
	local sg = boardInfo:FindFirstChild("SurfaceGui")
	if not sg then return end
	local frame = sg:FindFirstChild("Frame")
	if not frame then return end
	local hintFrame = frame:FindFirstChild("HintFrame")
	if not hintFrame then return end
	local hintButton = hintFrame:FindFirstChild("HintButton")
	if not hintButton then return end

	local textLabel = hintButton:FindFirstChild("TextLabel")
	if textLabel then
		textLabel.Text = "Solve"
	end
	local stuckText = hintFrame:FindFirstChild("StuckText")
	if stuckText then
		stuckText.Text = "Solve?"
	end

	hintButton.MouseButton1Click:Connect(function()
		task.spawn(autoSolve, board)
	end)
end

for _, board in ipairs(PlacedBoards:GetChildren()) do
	hookHintButton(board)
end
PlacedBoards.ChildAdded:Connect(function(child)
	task.wait(0.1)
	hookHintButton(child)
end)