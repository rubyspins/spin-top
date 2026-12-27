local FRAMES, WARM, MODELS, SEARCHES = 300, 60, 1000, 20
local COLUMNS, ROWS, FAR = 19, 21, 9999
local DX, DY = { 0, -1, 0, 1 }, { -1, 0, 1, 0 }
local HALF = { "##########", "#o.......#", "#.##.###.#", "#.........", "#.##.#.###", "#....#...#", "####.###.#",
  "####.#....", "####.#.##-", "    ...#==", "####.#.###", "####.#....", "####.#.###", "#........#", "#.##.###.#",
  "#o.#......", "##.#.#.###", "#....#...#", "#.######.#", "#.........", "##########" }
local floor, ceil = math.floor, math.ceil

local ffi = require("ffi")
ffi.cdef("struct timespec { long seconds, nanoseconds; }; int clock_gettime(int clock, struct timespec *time);")
local time, monotonic = ffi.new("struct timespec"), ffi.os == "OSX" and 6 or 1
local function now()
  ffi.C.clock_gettime(monotonic, time)
  return tonumber(time.seconds) * 1000 + tonumber(time.nanoseconds) / 1e6
end

local function whole(number)
  number = number * 1000
  return number >= 0 and floor(number + 0.5) or ceil(number - 0.5)
end

local Screen = {}
Screen.__index = Screen
function Screen.new() return setmetatable({ list = {}, size = 0 }, Screen) end
function Screen:start() self.size = 0 end
function Screen:add(number)
  self.size = self.size + 1
  self.list[self.size] = number
end
function Screen:clear(color)
  self:add(1)
  self:add(color)
end
function Screen:place(x, y, z)
  self:add(whole(x))
  self:add(whole(y))
  self:add(whole(z))
end
function Screen:mesh(mesh, x, y, z, turn_x, turn_y, turn_z, scale)
  self:add(5)
  self:add(mesh)
  self:place(x, y, z)
  self:place(turn_x, turn_y, turn_z)
  self:add(whole(scale))
end
function Screen:checksum()
  local sum = 7
  for index = 1, self.size do sum = (sum * 31 + self.list[index]) % 0x1000000 end
  return sum
end

local Model = {}
Model.__index = Model
function Model.new(index)
  return setmetatable({
    x = index % 32 - 16, y = floor(index / 32) % 4, z = floor(index / 128) * 2 - 8,
    speed_x = (index * 7 % 13 - 6) * 0.01, speed_z = (index * 5 % 11 - 5) * 0.01, turn = index * 0.1,
  }, Model)
end
function Model:step()
  self.x = self.x + self.speed_x
  self.z = self.z + self.speed_z
  if self.x < -16 or self.x > 16 then self.speed_x = -self.speed_x end
  if self.z < -16 or self.z > 16 then self.speed_z = -self.speed_z end
  self.turn = self.turn + 0.02
end

local models, screen = {}, Screen.new()
for index = 0, MODELS - 1 do models[index + 1] = Model.new(index) end
local function models_frame()
  screen:start()
  screen:clear(0x101830)
  for _, model in ipairs(models) do
    model:step()
    screen:mesh(0, model.x, model.y, model.z, model.turn, model.turn, 0, 1)
  end
  return screen:checksum()
end

local Maze = {}
Maze.__index = Maze
function Maze.new()
  local rows = {}
  for row, half in ipairs(HALF) do rows[row] = half .. half:sub(1, 9):reverse() end
  return setmetatable({ cells = table.concat(rows) }, Maze)
end
function Maze:cell(column, row)
  if row < 0 or row >= ROWS then return "#" end
  local index = row * COLUMNS + column % COLUMNS + 1
  return self.cells:sub(index, index)
end
function Maze:open(column, row, den)
  local cell = self:cell(column, row)
  return cell ~= "#" and (den or (cell ~= "-" and cell ~= "="))
end
function Maze:distances(column, row, den)
  local steps = {}
  for index = 1, COLUMNS * ROWS do steps[index] = FAR end
  steps[row * COLUMNS + column + 1] = 0
  local queue, index = { row * COLUMNS + column }, 1
  while index <= #queue do
    local here = queue[index]
    index = index + 1
    for way = 1, 4 do
      local x = (here % COLUMNS + DX[way]) % COLUMNS
      local y = floor(here / COLUMNS) + DY[way]
      if self:open(x, y, den) and steps[y * COLUMNS + x + 1] == FAR then
        steps[y * COLUMNS + x + 1] = steps[here + 1] + 1
        queue[#queue + 1] = y * COLUMNS + x
      end
    end
  end
  return steps
end

local maze, places = Maze.new(), {}
for index = 0, COLUMNS * ROWS - 1 do
  if maze:open(index % COLUMNS, floor(index / COLUMNS), false) then places[#places + 1] = index end
end
local function paths_frame(number)
  local sum = 0
  for search = 0, SEARCHES - 1 do
    local place = places[(number * SEARCHES + search) % #places + 1]
    for _, steps in ipairs(maze:distances(place % COLUMNS, floor(place / COLUMNS), false)) do
      sum = (sum * 31 + steps) % 0x1000000
    end
  end
  return sum
end

local function measure(name, frame)
  local total, worst, sum = 0, 0, 7
  for number = 0, WARM + FRAMES - 1 do
    local start = now()
    sum = (sum * 31 + frame(number)) % 0x1000000
    local took = now() - start
    if number >= WARM then
      total = total + took
      worst = math.max(worst, took)
    end
  end
  print(name .. " " .. total / FRAMES .. " " .. worst .. " " .. sum)
end

measure("models", models_frame)
measure("paths", paths_frame)
