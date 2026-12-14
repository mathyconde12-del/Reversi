package.path = "src/?.lua;" .. package.path
local Game = require("game")
local g = Game.new()
local function other(color) return color == "B" and "W" or "B" end

local function signature(game)
    local rows = {}
    for y = 1, 8 do rows[y] = table.concat(game.board[y]) end
    return table.concat(rows) .. game.turn .. tostring(game.finished) .. tostring(game.passed)
end

local function scores(game, expected_black, expected_white)
    local black, white = game:score()
    assert(black == expected_black and white == expected_white)
end

-- Opening, legal moves, illegal moves, captures, next turn.
scores(g, 2, 2)
local rows = g:state()
local hints = 0
for _, row in ipairs(rows) do
    local _, n = row:gsub("%+", "")
    hints = hints + n
end
assert(hints == 4)
local old = signature(g)
assert(not g:play(1, 1) and not g:play(4, 4) and not g:play(0, 1))
assert(signature(g) == old)
assert(g:play(4, 3))
scores(g, 4, 1)
assert(g.board[4][4] == "B" and g.turn == "W")

-- A move that captures opponents simultaneously in all eight directions.
g:restart()
for y = 1, 8 do for x = 1, 8 do g.board[y][x] = "." end end
for dy = -1, 1 do
    for dx = -1, 1 do
        if dx ~= 0 or dy ~= 0 then
            g.board[4 + dy][4 + dx] = "W"
            g.board[4 + 2 * dy][4 + 2 * dx] = "B"
        end
    end
end
assert(#g:captures(4, 4, "B") == 8)
assert(g:play(4, 4))
scores(g, 17, 0)
assert(g.finished)  -- neither side can move, although board is not full

-- Forced pass: White cannot move, so Black receives another turn.
g:restart()
for y = 1, 8 do for x = 1, 8 do g.board[y][x] = "B" end end
g.board[1][1], g.board[1][2] = ".", "W"
g.board[3][1], g.board[3][2] = ".", "W"
g.board[8][8] = "."
assert(g:play(1, 1) and g.passed and not g.finished and g.turn == "B")
assert(g:play(1, 3) and g.finished)
scores(g, 63, 0)
old = signature(g)
assert(not g:play(8, 8) and signature(g) == old)
g:restart()
scores(g, 2, 2)
assert(g.turn == "B" and not g.finished and not g.passed)

-- Property-based testing: generate entire random legal games.
-- The count of occupied cells grows by exactly one after every valid move.
-- An invalid move changes nothing. Captures only change opponent discs.
math.randomseed(2026)
local moves, passes, draws = 0, 0, 0
for _ = 1, 300 do
    g:restart()
    local game_moves = 0
    while not g.finished do
        local before = signature(g)
        local black, white = g:score()
        local turn = g.turn
        local legal = {}
        for y = 1, 8 do
            for x = 1, 8 do
                local captured = g:captures(x, y, turn)
                if #captured > 0 then
                    legal[#legal + 1] = {x, y, #captured}
                else
                    assert(not g:play(x, y))
                    assert(signature(g) == before)
                end
            end
        end
        assert(#legal > 0)
        local m = legal[math.random(#legal)]
        assert(g:play(m[1], m[2]))
        local b, w = g:score()
        assert(b + w == black + white + 1)
        if turn == "B" then
            assert(b == black + 1 + m[3] and w == white - m[3])
        else
            assert(w == white + 1 + m[3] and b == black - m[3])
        end
        assert(g.board[m[2]][m[1]] == turn)
        if g.finished then
            assert(not g:has_move("B") and not g:has_move("W"))
            if b == w then draws = draws + 1 end
        elseif g.passed then
            assert(g.turn == turn and not g:has_move(other(turn)) and g:has_move(turn))
            passes = passes + 1
        else
            assert(g.turn == other(turn) and g:has_move(g.turn))
        end
        moves, game_moves = moves + 1, game_moves + 1
        assert(game_moves <= 60)
    end
    local final = signature(g)
    assert(not g:play(1, 1) and signature(g) == final)
end
print(string.format("Game tests passed: 300 generated games, %d legal moves, %d passes, %d draws.",
                   moves, passes, draws))
