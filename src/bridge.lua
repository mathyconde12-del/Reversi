local Game = require("game")
local game = Game.new()

-- C sends a command and, for a move, the chosen board coordinates.
function game_command(command, x, y)
    if command == "restart" then
        game:restart()
    elseif command == "place" then
        game:play(x, y)
    end
end

function game_state()
    return game:state()
end
