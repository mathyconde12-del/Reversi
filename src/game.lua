-- Reversi rules: C is responsible only for input and graphics.
local Game = {}
Game.__index = Game
local function other(color) return color == "B" and "W" or "B" end

function Game.new()
    local game = setmetatable({}, Game)
    game:restart()
    return game
end

function Game:restart()
    self.board = {}
    for y = 1, 8 do
        self.board[y] = {}
        for x = 1, 8 do self.board[y][x] = "." end
    end
    self.board[4][4], self.board[5][5] = "W", "W"
    self.board[4][5], self.board[5][4] = "B", "B"
    self.turn, self.finished, self.passed = "B", false, false
end

function Game:tile(x, y)
    return self.board[y] and self.board[y][x]
end

-- Find every opponent disc surrounded by a new disc and an existing one.
function Game:captures(x, y, color)
    local result = {}
    if self:tile(x, y) ~= "." then return result end
    for dy = -1, 1 do
        for dx = -1, 1 do
            if dx ~= 0 or dy ~= 0 then
                local line = {}
                local u, v = x + dx, y + dy
                while self:tile(u, v) == other(color) do
                    line[#line + 1] = {u, v}
                    u, v = u + dx, v + dy
                end
                if self:tile(u, v) == color then
                    for _, cell in ipairs(line) do
                        result[#result + 1] = cell
                    end
                end
            end
        end
    end
    return result
end

function Game:has_move(color)
    for y = 1, 8 do
        for x = 1, 8 do
            if #self:captures(x, y, color) > 0 then return true end
        end
    end
    return false
end

function Game:play(x, y)
    if self.finished then return false end
    local color = self.turn
    local captured = self:captures(x, y, color)
    if #captured == 0 then return false end

    self.board[y][x] = color
    for _, cell in ipairs(captured) do
        self.board[cell[2]][cell[1]] = color
    end

    self.passed = false
    local next_color = other(color)
    if self:has_move(next_color) then
        self.turn = next_color
    elseif self:has_move(color) then
        -- The opponent has no legal move: automatically skip their turn.
        self.passed = true
    else
        self.finished = true
    end
    return true
end

function Game:score()
    local black, white = 0, 0
    for y = 1, 8 do
        for x = 1, 8 do
            if self.board[y][x] == "B" then black = black + 1 end
            if self.board[y][x] == "W" then white = white + 1 end
        end
    end
    return black, white
end

-- The renderer gets rows with '+' marking valid moves, plus game status.
function Game:state()
    local rows = {}
    for y = 1, 8 do
        local row = {}
        for x = 1, 8 do
            local cell = self.board[y][x]
            if not self.finished and cell == "." and #self:captures(x, y, self.turn) > 0 then
                cell = "+"
            end
            row[x] = cell
        end
        rows[y] = table.concat(row)
    end
    local black, white = self:score()
    return rows, self.turn, black, white, self.finished, self.passed
end

return Game
