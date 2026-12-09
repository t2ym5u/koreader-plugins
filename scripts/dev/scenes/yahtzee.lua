-- Produces yahtzee.koplugin/images/yahtzee.png (English): a game of Five Dice
-- for two players and the computer, round 7, Player 1 to play after a roll.
-- 1080x1440 at 300 dpi:
--   cd "$KOREADER_EMU" && RENDER_DPI=300 SEED=7 STATE_FILE=$REPO/scripts/dev/scenes/yahtzee.lua \
--     ./luajit $REPO/scripts/dev/render_screen.lua yahtzee out.png 1080 1440 en
local scr, p = ...
local dir = scr.plugin.path .. "/"
local AI = package.loaded[dir .. "ai"] or assert(loadfile(dir .. "ai.lua"))()
p:saveSetting("players", 2)
p:saveSetting("computers", 1)
scr:onNewGame()
local board = scr.board
-- Everyone (the computer's picks for all three) plays six full rounds.
while not board.game_over and board.round < 7 do
    board:roll()
    while board.rolls_left > 0 do
        local held, reroll = AI.chooseHolds(board)
        if not reroll then break end
        board:setHolds(held)
        board:roll()
    end
    board:score(AI.chooseCategory(board))
end
board:roll()
scr:save()
