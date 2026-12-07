-- Breakout for the SmallzComputing engine.
--
-- A / D or Left / Right: move the paddle
-- Space: serve the ball
-- Enter: restart after losing all lives
-- P: pause
--
-- Score and lives are drawn with shapes because the Lua bindings do not
-- currently expose a text renderer.

local W = math.floor(game_window.resolution.x)
local H = math.floor(game_window.resolution.y)
local world = world_id

local COLORS = {
    background = ColorRGB(12, 17, 27),
    panel = ColorRGB(20, 28, 40),
    rail = ColorRGB(56, 76, 96),
    dim = ColorRGB(34, 47, 62),
    white = ColorRGB(241, 247, 250),
    cyan = ColorRGB(71, 220, 235),
    blue = ColorRGB(83, 156, 255),
    violet = ColorRGB(162, 119, 255),
    pink = ColorRGB(242, 105, 173),
    orange = ColorRGB(255, 166, 87),
    gold = ColorRGB(255, 218, 112),
    life = ColorRGB(255, 112, 145),
    multiball = ColorRGB(107, 238, 219),
    shadow = ColorRGB(5, 8, 15),
}

local function Vec(x, y)
    return vec2f(x, y)
end

local function Rect(name, x, y, width, height, color)
    local entity = Entman.AddRect(name, world, Vec(x, y), Vec(width, height), color, true, false)
    assert(entity, "Failed to create rectangle entity: " .. name)
    return entity
end

local function Circle(name, x, y, radius, color)
    local entity = Entman.AddCircle(name, world, Vec(x, y), radius, color, true, false)
    assert(entity, "Failed to create circle entity: " .. name)
    return entity
end

local function Move(entity, x, y)
    entity:SetPosition(Vec(x, y))
end

local function Park(entity)
    Move(entity, -100, -100)
end

local function Clamp(value, low, high)
    return math.max(low, math.min(value, high))
end

local function DrawBackdrop()
    Rect("Breakout_Background", W / 2, H / 2, W + 4, H + 4, COLORS.background)
    Rect("HUD_Panel", W / 2, 42, W - 44, 52, COLORS.panel)
    Rect("HUD_Underline", W / 2, 68, W - 64, 2, COLORS.rail)

    local left = 28
    local right = W - 28
    local top = 82
    local bottom = H - 24
    Rect("Playfield_Top_Rail", W / 2, top, right - left, 2, COLORS.rail)
    Rect("Playfield_Bottom_Rail", W / 2, bottom, right - left, 2, COLORS.dim)
    Rect("Playfield_Left_Rail", left, (top + bottom) / 2, 2, bottom - top, COLORS.rail)
    Rect("Playfield_Right_Rail", right, (top + bottom) / 2, 2, bottom - top, COLORS.rail)

    for i = 1, 18 do
        local y = top + 20 + i * (bottom - top - 28) / 19
        Rect("Field_Guide", W / 2, y, 4, 2, COLORS.dim)
    end
end

DrawBackdrop()

local rows = 5
local columns = 10
local brickGap = 7
local brickHeight = 20
local brickTop = 113
local brickFieldWidth = W - 100
local brickWidth = math.min(88, (brickFieldWidth - (columns - 1) * brickGap) / columns)
local brickFieldLeft = (W - (columns * brickWidth + (columns - 1) * brickGap)) / 2
local rowColors = { COLORS.cyan, COLORS.blue, COLORS.violet, COLORS.pink, COLORS.orange }

local bricks = {}
for row = 1, rows do
    for column = 1, columns do
        local x = brickFieldLeft + (column - 1) * (brickWidth + brickGap)
        local y = brickTop + (row - 1) * (brickHeight + brickGap)
        local shadow = Rect("Brick_Shadow", x + 2, y + 4, brickWidth, brickHeight, COLORS.shadow)
        local body = Rect("Brick", x, y, brickWidth, brickHeight, rowColors[row])
        local highlight = Rect("Brick_Highlight", x, y - 6, brickWidth - 8, 2, COLORS.white)
        bricks[#bricks + 1] = {
            body = body,
            shadow = shadow,
            highlight = highlight,
            x = x,
            y = y,
            colorIndex = row,
            active = true,
        }
    end
end

local function MakeDigit(x, y, color)
    local segments = {}
    local placements = {
        { 0, -13, 12, 3 },
        { 7, -7, 3, 10 },
        { 7, 7, 3, 10 },
        { 0, 13, 12, 3 },
        { -7, 7, 3, 10 },
        { -7, -7, 3, 10 },
        { 0, 0, 12, 3 },
    }
    for i, placement in ipairs(placements) do
        segments[i] = {
            entity = Rect("Score_Segment", -100, -100, placement[3], placement[4], color),
            dx = placement[1],
            dy = placement[2],
        }
    end
    return { x = x, y = y, segments = segments }
end

local DIGITS = {
    [0] = { 1, 2, 3, 4, 5, 6 },
    [1] = { 2, 3 },
    [2] = { 1, 2, 7, 5, 4 },
    [3] = { 1, 2, 7, 3, 4 },
    [4] = { 6, 7, 2, 3 },
    [5] = { 1, 6, 7, 3, 4 },
    [6] = { 1, 6, 7, 5, 3, 4 },
    [7] = { 1, 2, 3 },
    [8] = { 1, 2, 3, 4, 5, 6, 7 },
    [9] = { 1, 2, 3, 4, 6, 7 },
}

local function ShowDigit(digit, value)
    local lit = {}
    for _, segment in ipairs(DIGITS[value] or DIGITS[0]) do
        lit[segment] = true
    end
    for i, segment in ipairs(digit.segments) do
        if lit[i] then
            Move(segment.entity, digit.x + segment.dx, digit.y + segment.dy)
        else
            Park(segment.entity)
        end
    end
end

local function ShowNumber(digits, value)
    value = math.floor(Clamp(value, 0, 9999))
    for i, digit in ipairs(digits) do
        local divisor = 10 ^ (#digits - i)
        ShowDigit(digit, math.floor(value / divisor) % 10)
    end
end

local score = 0
local level = 1
local lives = 3
local combo = 0
local paused = false
local gameOver = false
local waitingToServe = true
local serveDirection = 1
local paddleSpeed = Clamp(W * 0.62, 430, 850)
local basePaddleWidth = Clamp(W * 0.15, 105, 170)
local paddleWidth = basePaddleWidth
local paddleHeight = 14
local paddleY = H - 59
local paddleX = W / 2
local ballRadius = 7
local ballX = paddleX
local ballY = paddleY - ballRadius - 5
local ballVX = 0
local ballVY = 0
local mainBallActive = true
local ballSpeed = Clamp(W * 0.43, 320, 470)
local widePaddleTimer = 0
local slowBallTimer = 0
local remainingBricks = #bricks

local scoreDigits = {
    MakeDigit(W / 2 - 94, 42, COLORS.gold),
    MakeDigit(W / 2 - 74, 42, COLORS.gold),
    MakeDigit(W / 2 - 54, 42, COLORS.gold),
    MakeDigit(W / 2 - 34, 42, COLORS.gold),
}
local levelDigits = {
    MakeDigit(W / 2 + 35, 42, COLORS.cyan),
    MakeDigit(W / 2 + 55, 42, COLORS.cyan),
}
local comboDigits = {
    MakeDigit(W / 2 + 105, 42, COLORS.orange),
    MakeDigit(W / 2 + 125, 42, COLORS.orange),
}
local comboPips = {}
for i = 1, 5 do
    comboPips[i] = Rect("Combo_Pip", -100, -100, 6, 3, COLORS.orange)
end
local livesIndicator = {}
for i = 1, 5 do
    livesIndicator[i] = Circle("Life_Indicator", W - 166 + i * 18, 42, 5, COLORS.pink)
end
Rect("Score_Accent", W / 2 - 114, 42, 2, 28, COLORS.gold)
Rect("Level_Accent", W / 2 + 76, 42, 2, 28, COLORS.cyan)

local paddleShadow = Rect("Paddle_Shadow", paddleX + 4, paddleY + 6,
    paddleWidth + 4, paddleHeight + 4, COLORS.shadow)
local paddle = Rect("Paddle", paddleX, paddleY, paddleWidth, paddleHeight, COLORS.white)
local paddleAccent = Rect("Paddle_Accent", paddleX, paddleY - 5, paddleWidth * 0.48, 2, COLORS.cyan)
local widePaddleShadow = Rect("Wide_Paddle_Shadow", -100, -100,
    basePaddleWidth * 1.65 + 4, paddleHeight + 4, COLORS.shadow)
local widePaddle = Rect("Wide_Paddle", -100, -100,
    basePaddleWidth * 1.65, paddleHeight, COLORS.gold)
local widePaddleAccent = Rect("Wide_Paddle_Accent", -100, -100,
    basePaddleWidth * 0.7, 2, COLORS.white)

local trailColors = {
    ColorRGB(27, 62, 92),
    ColorRGB(31, 86, 126),
    ColorRGB(40, 119, 164),
    ColorRGB(61, 157, 195),
    ColorRGB(103, 202, 221),
    ColorRGB(169, 235, 239),
}
local trailSizes = { 3, 4, 4, 5, 6, 8 }
local trailLength = #trailColors

local function MakeTrail()
    local trail = { entities = {}, x = {}, y = {}, head = 0, count = 0, timer = 0 }
    for i = 1, trailLength do
        trail.entities[i] = Circle("Ball_Trail", -100, -100, trailSizes[i], trailColors[i])
        trail.x[i] = -100
        trail.y[i] = -100
    end
    return trail
end

local mainTrail = MakeTrail()
local extraBalls = {}
for i = 1, 3 do
    extraBalls[i] = {
        active = false,
        x = -100,
        y = -100,
        vx = 0,
        vy = 0,
        trail = MakeTrail(),
    }
end

local ballGlow = Circle("Ball_Glow", ballX + 2, ballY + 3, 11, COLORS.blue)
local ball = Circle("Ball", ballX, ballY, ballRadius, COLORS.white)
for _, extra in ipairs(extraBalls) do
    extra.glow = Circle("Extra_Ball_Glow", -100, -100, 11, COLORS.multiball)
    extra.body = Circle("Extra_Ball", -100, -100, ballRadius, COLORS.white)
end
local powerUpColors = { COLORS.gold, COLORS.blue, COLORS.life, COLORS.multiball }
local powerUps = {}
for i = 1, 8 do
    powerUps[i] = {
        visuals = {
            Rect("Power_Up_Wide", -100, -100, 14, 14, COLORS.gold),
            Rect("Power_Up_Slow", -100, -100, 14, 14, COLORS.blue),
            Rect("Power_Up_Life", -100, -100, 14, 14, COLORS.life),
            Rect("Power_Up_Multiball", -100, -100, 14, 14, COLORS.multiball),
        },
        core = Circle("Power_Up_Core", -100, -100, 3, COLORS.white),
        active = false,
        x = -100,
        y = -100,
        kind = 1,
    }
end
local hitSparks = {}
for i = 1, 36 do
    hitSparks[i] = {
        colorIndex = ((i - 1) % #rowColors) + 1,
        body = Rect("Brick_Spark", -100, -100, 4, 4, rowColors[((i - 1) % #rowColors) + 1]),
        active = false,
        x = -100,
        y = -100,
        vx = 0,
        vy = 0,
        life = 0,
    }
end
local statusPanel = Rect("Status_Panel", -100, -100, 150, 76, COLORS.panel)
local pauseMark = {
    Rect("Pause_Mark", -100, -100, 5, 24, COLORS.cyan),
    Rect("Pause_Mark", -100, -100, 5, 24, COLORS.cyan),
}
local gameOverMark = {
    Rect("Game_Over_Mark", -100, -100, 30, 4, COLORS.pink),
    Rect("Game_Over_Mark", -100, -100, 30, 4, COLORS.pink),
    Rect("Game_Over_Mark", -100, -100, 4, 24, COLORS.pink),
}

local function UpdateStatus()
    if paused or gameOver then
        Move(statusPanel, W / 2, H / 2)
    else
        Park(statusPanel)
    end
    for i, mark in ipairs(pauseMark) do
        if paused and not gameOver then
            Move(mark, W / 2 + (i == 1 and -9 or 9), H / 2)
        else
            Park(mark)
        end
    end
    for i, mark in ipairs(gameOverMark) do
        if gameOver then
            local positions = {
                { W / 2, H / 2 - 12 },
                { W / 2, H / 2 + 12 },
                { W / 2, H / 2 },
            }
            Move(mark, positions[i][1], positions[i][2])
        else
            Park(mark)
        end
    end
end

local function UpdateHUD()
    ShowNumber(scoreDigits, score)
    ShowNumber(levelDigits, level)
    ShowNumber(comboDigits, math.max(1, combo))
    for i, pip in ipairs(comboPips) do
        if i <= math.max(1, combo) then
            Move(pip, W / 2 + 149 + (i - 1) * 10, 58)
        else
            Park(pip)
        end
    end
    for i, indicator in ipairs(livesIndicator) do
        if i <= lives then
            Move(indicator, W - 166 + i * 18, 42)
        else
            Park(indicator)
        end
    end
end

local function UpdatePaddleVisual()
    if widePaddleTimer > 0 then
        Move(widePaddle, paddleX, paddleY)
        Move(widePaddleShadow, paddleX + 4, paddleY + 6)
        Move(widePaddleAccent, paddleX, paddleY - 5)
        Park(paddle)
        Park(paddleShadow)
        Park(paddleAccent)
    else
        Move(paddle, paddleX, paddleY)
        Move(paddleShadow, paddleX + 4, paddleY + 6)
        Move(paddleAccent, paddleX, paddleY - 5)
        Park(widePaddle)
        Park(widePaddleShadow)
        Park(widePaddleAccent)
    end
end

local function HideTrail(trail)
    trail.head = 0
    trail.count = 0
    trail.timer = 0
    for _, entity in ipairs(trail.entities) do
        Park(entity)
    end
end

local function UpdateTrail(trail, x, y, active, dt)
    if not active then
        HideTrail(trail)
        return
    end

    trail.timer = trail.timer + dt
    if trail.timer >= 0.035 then
        trail.timer = trail.timer - 0.035
        trail.head = trail.head % trailLength + 1
        trail.x[trail.head] = x
        trail.y[trail.head] = y
        trail.count = math.min(trailLength, trail.count + 1)
    end

    for i = 1, trailLength do
        if i <= trail.count then
            local sample = (trail.head - trail.count + i - 1) % trailLength + 1
            Move(trail.entities[i], trail.x[sample], trail.y[sample])
        else
            Park(trail.entities[i])
        end
    end
end

local function ParkPowerUp(powerUp)
    powerUp.active = false
    for _, visual in ipairs(powerUp.visuals) do
        Park(visual)
    end
    Park(powerUp.core)
end

local function SpawnExtraBall()
    local spawned = nil
    for _, extra in ipairs(extraBalls) do
        if not extra.active then
            spawned = extra
            break
        end
    end
    if not spawned then
        print("MULTIBALL! All extra ball slots are already in play.")
        return false
    end

    local sourceX, sourceY, sourceVX, sourceVY
    if mainBallActive and not waitingToServe then
        sourceX, sourceY, sourceVX, sourceVY = ballX, ballY, ballVX, ballVY
    else
        for _, extra in ipairs(extraBalls) do
            if extra.active then
                sourceX, sourceY, sourceVX, sourceVY = extra.x, extra.y, extra.vx, extra.vy
                break
            end
        end
    end

    local direction = spawned == extraBalls[2] and -1 or 1
    local angle = direction * 0.38
    local targetSpeed = ballSpeed * (slowBallTimer > 0 and 0.72 or 1)
    if sourceX and sourceVX * sourceVX + sourceVY * sourceVY > 0.001 then
        spawned.x = sourceX + 10
        spawned.y = sourceY
        spawned.vx = (sourceVX * math.cos(angle) - sourceVY * math.sin(angle))
        spawned.vy = (sourceVX * math.sin(angle) + sourceVY * math.cos(angle))
        local magnitude = math.sqrt(spawned.vx * spawned.vx + spawned.vy * spawned.vy)
        spawned.vx = spawned.vx / magnitude * targetSpeed
        spawned.vy = spawned.vy / magnitude * targetSpeed
    else
        spawned.x = paddleX + 10
        spawned.y = paddleY - paddleHeight / 2 - ballRadius
        spawned.vx = direction * targetSpeed * 0.34
        spawned.vy = -math.sqrt(targetSpeed * targetSpeed - spawned.vx * spawned.vx)
    end
    spawned.active = true
    Move(spawned.body, spawned.x, spawned.y)
    Move(spawned.glow, spawned.x + 2, spawned.y + 3)
    HideTrail(spawned.trail)
    print("MULTIBALL! An extra ball is in play.")
    return true
end

local function SpawnPowerUp(x, y)
    if math.random() > 0.24 then return end
    for _, powerUp in ipairs(powerUps) do
        if not powerUp.active then
            powerUp.active = true
            powerUp.x = x
            powerUp.y = y
            powerUp.kind = math.random(1, #powerUpColors)
            for kind, visual in ipairs(powerUp.visuals) do
                if kind == powerUp.kind then
                    Move(visual, x, y)
                else
                    Park(visual)
                end
            end
            Move(powerUp.core, x, y)
            return
        end
    end
end

local function UpdatePowerUps(dt)
    for _, powerUp in ipairs(powerUps) do
        if powerUp.active then
            powerUp.y = powerUp.y + 105 * dt
            if powerUp.y >= paddleY - 9
                and powerUp.y <= paddleY + paddleHeight
                and math.abs(powerUp.x - paddleX) <= paddleWidth / 2 + 10 then
                ParkPowerUp(powerUp)
                if powerUp.kind == 1 then
                    widePaddleTimer = 12
                    paddleWidth = basePaddleWidth * 1.65
                    print("WIDE PADDLE! Catch the next few balls with ease.")
                elseif powerUp.kind == 2 then
                    slowBallTimer = 8
                    print("SLOW BALL! Take your time lining up the next shot.")
                elseif powerUp.kind == 4 then
                    SpawnExtraBall()
                else
                    if lives < 5 then
                        lives = lives + 1
                        print("EXTRA LIFE! Keep the rally alive.")
                    else
                        score = score + 100
                        print("LIFE BONUS! Max lives reached; score +100.")
                    end
                    UpdateHUD()
                end
            elseif powerUp.y > H - 20 then
                ParkPowerUp(powerUp)
            else
                Move(powerUp.visuals[powerUp.kind], powerUp.x, powerUp.y)
                Move(powerUp.core, powerUp.x, powerUp.y)
            end
        end
    end
end

local function SpawnHitSparks(x, y, colorIndex)
    local spawned = 0
    for _, spark in ipairs(hitSparks) do
        if not spark.active and spark.colorIndex == colorIndex then
            local angle = math.random() * math.pi * 2
            local speed = math.random(55, 150)
            spark.active = true
            spark.x = x
            spark.y = y
            spark.vx = math.cos(angle) * speed
            spark.vy = math.sin(angle) * speed
            spark.life = 0.22 + math.random() * 0.2
            Move(spark.body, x, y)
            spawned = spawned + 1
            if spawned == 7 then return end
        end
    end
end

local function UpdateHitSparks(dt)
    for _, spark in ipairs(hitSparks) do
        if spark.active then
            spark.life = spark.life - dt
            if spark.life <= 0 then
                spark.active = false
                Park(spark.body)
            else
                spark.x = spark.x + spark.vx * dt
                spark.y = spark.y + spark.vy * dt
                Move(spark.body, spark.x, spark.y)
            end
        end
    end
end

local function NormalizeBallSpeed()
    local magnitude = math.sqrt(ballVX * ballVX + ballVY * ballVY)
    if magnitude <= 0.001 then return end
    local targetSpeed = ballSpeed * (slowBallTimer > 0 and 0.72 or 1)
    ballVX = ballVX / magnitude * targetSpeed
    ballVY = ballVY / magnitude * targetSpeed
end

local function AnyExtraBallActive()
    for _, extra in ipairs(extraBalls) do
        if extra.active then return true end
    end
    return false
end

local function BounceOffWalls(x, y, vx, vy)
    local leftWall = 29 + ballRadius
    local rightWall = W - 29 - ballRadius
    local topWall = 83 + ballRadius
    if x < leftWall then
        x = leftWall
        vx = math.abs(vx)
    elseif x > rightWall then
        x = rightWall
        vx = -math.abs(vx)
    end
    if y < topWall then
        y = topWall
        vy = math.abs(vy)
    end
    return x, y, vx, vy
end

local function BounceOffPaddle(x, y, vx, vy, previousY)
    if vy > 0
        and previousY + ballRadius <= paddleY - paddleHeight / 2
        and y + ballRadius >= paddleY - paddleHeight / 2
        and x + ballRadius >= paddleX - paddleWidth / 2
        and x - ballRadius <= paddleX + paddleWidth / 2 then
        y = paddleY - paddleHeight / 2 - ballRadius
        local offset = Clamp((x - paddleX) / (paddleWidth / 2), -0.88, 0.88)
        local targetSpeed = ballSpeed * (slowBallTimer > 0 and 0.72 or 1)
        vx = offset * targetSpeed * 0.82
        vy = -math.sqrt(math.max(1, targetSpeed * targetSpeed - vx * vx))
        if combo ~= 0 then
            combo = 0
            UpdateHUD()
        end
    end
    return x, y, vx, vy
end

local function HitBrick(x, y, vx, vy)
    for _, brick in ipairs(bricks) do
        if brick.active then
            local dx = x - brick.x
            local dy = y - brick.y
            local overlapX = brickWidth / 2 + ballRadius - math.abs(dx)
            local overlapY = brickHeight / 2 + ballRadius - math.abs(dy)
            if overlapX > 0 and overlapY > 0 then
                brick.active = false
                Park(brick.body)
                Park(brick.shadow)
                Park(brick.highlight)
                remainingBricks = remainingBricks - 1
                combo = math.min(5, combo + 1)
                score = score + 10 * level * combo
                SpawnHitSparks(brick.x, brick.y, brick.colorIndex)
                SpawnPowerUp(brick.x, brick.y)
                if overlapX < overlapY then
                    vx = dx < 0 and -math.abs(vx) or math.abs(vx)
                else
                    vy = dy < 0 and -math.abs(vy) or math.abs(vy)
                end
                UpdateHUD()
                return vx, vy, true
            end
        end
    end
    return vx, vy, false
end

local function ResetBall()
    ballX = paddleX
    ballY = paddleY - ballRadius - 5
    ballVX = 0
    ballVY = 0
    mainBallActive = true
    waitingToServe = true
    HideTrail(mainTrail)
    Move(ball, ballX, ballY)
    Move(ballGlow, ballX + 2, ballY + 3)
end

local function LoseLife()
    lives = lives - 1
    combo = 0
    UpdateHUD()
    if lives <= 0 then
        gameOver = true
        waitingToServe = true
        mainBallActive = false
        Park(ball)
        Park(ballGlow)
        HideTrail(mainTrail)
        for _, extra in ipairs(extraBalls) do
            extra.active = false
            Park(extra.body)
            Park(extra.glow)
            HideTrail(extra.trail)
        end
        UpdateStatus()
        print("Game over. Final score: " .. tostring(score) .. ". Press Enter or Space to play again.")
    else
        ResetBall()
    end
end

local function UpdateExtraBalls(dt)
    for _, extra in ipairs(extraBalls) do
        if extra.active then
            local speed = math.sqrt(extra.vx * extra.vx + extra.vy * extra.vy)
            local targetSpeed = ballSpeed * (slowBallTimer > 0 and 0.72 or 1)
            if speed > 0.001 then
                extra.vx = extra.vx / speed * targetSpeed
                extra.vy = extra.vy / speed * targetSpeed
            end

            local previousY = extra.y
            extra.x = extra.x + extra.vx * dt
            extra.y = extra.y + extra.vy * dt
            extra.x, extra.y, extra.vx, extra.vy =
                BounceOffWalls(extra.x, extra.y, extra.vx, extra.vy)
            extra.x, extra.y, extra.vx, extra.vy =
                BounceOffPaddle(extra.x, extra.y, extra.vx, extra.vy, previousY)
            extra.vx, extra.vy = HitBrick(extra.x, extra.y, extra.vx, extra.vy)

            if extra.y - ballRadius > H - 24 then
                extra.active = false
                Park(extra.body)
                Park(extra.glow)
                HideTrail(extra.trail)
                if not mainBallActive and not AnyExtraBallActive() then
                    LoseLife()
                end
            else
                Move(extra.body, extra.x, extra.y)
                Move(extra.glow, extra.x + 2, extra.y + 3)
                UpdateTrail(extra.trail, extra.x, extra.y, true, dt)
            end
        else
            UpdateTrail(extra.trail, 0, 0, false, dt)
        end
    end
end

local function SetBricksActive()
    remainingBricks = #bricks
    for _, brick in ipairs(bricks) do
        brick.active = true
        Move(brick.body, brick.x, brick.y)
        Move(brick.shadow, brick.x + 2, brick.y + 4)
        Move(brick.highlight, brick.x, brick.y - 6)
    end
end

local function ClearDrops()
    for _, powerUp in ipairs(powerUps) do
        ParkPowerUp(powerUp)
    end
    for _, spark in ipairs(hitSparks) do
        spark.active = false
        Park(spark.body)
    end
end

local function ClearExtraBalls()
    for _, extra in ipairs(extraBalls) do
        extra.active = false
        Park(extra.body)
        Park(extra.glow)
        HideTrail(extra.trail)
    end
end

local function StartServe()
    if not waitingToServe or gameOver then return end
    local horizontal = serveDirection * ballSpeed * 0.34
    local vertical = -ballSpeed * 0.94
    local magnitude = math.sqrt(horizontal * horizontal + vertical * vertical)
    ballVX = horizontal / magnitude * ballSpeed
    ballVY = vertical / magnitude * ballSpeed
    serveDirection = -serveDirection
    waitingToServe = false
end

local function RestartGame()
    score = 0
    level = 1
    lives = 3
    combo = 0
    ballSpeed = Clamp(W * 0.43, 320, 470)
    paddleX = W / 2
    paddleWidth = basePaddleWidth
    widePaddleTimer = 0
    slowBallTimer = 0
    serveDirection = 1
    gameOver = false
    paused = false
    ClearDrops()
    ClearExtraBalls()
    SetBricksActive()
    ResetBall()
    UpdatePaddleVisual()
    UpdateHUD()
    UpdateStatus()
end

local function AdvanceLevel()
    level = level + 1
    combo = 0
    ballSpeed = math.min(ballSpeed * 1.07, 700)
    ClearDrops()
    ClearExtraBalls()
    SetBricksActive()
    ResetBall()
    UpdateHUD()
    print("Level " .. tostring(level) .. " cleared. Press Space to serve.")
end

UpdateHUD()
UpdateStatus()
UpdatePaddleVisual()
ResetBall()

print("BREAKOUT | A/D or Left/Right moves the paddle | Space serves | P pauses")
print("Chain hits for up to 5x score. Catch falling shapes for wide paddle, slow ball, extra life, or multiball.")

function update(dt)
    dt = math.min(dt, 0.04)

    if gameOver then
        if Keyboard.IsPressed(Key.Enter) or Keyboard.IsPressed(Key.Space) then
            RestartGame()
        end
        return
    end

    if Keyboard.IsPressed(Key.P) then
        paused = not paused
        UpdateStatus()
    end
    if paused then return end

    if widePaddleTimer > 0 then
        widePaddleTimer = math.max(0, widePaddleTimer - dt)
        if widePaddleTimer == 0 then
            paddleWidth = basePaddleWidth
        end
    end
    slowBallTimer = math.max(0, slowBallTimer - dt)

    local move = Keyboard.Axis(Key.A, Key.D, paddleSpeed)
        + Keyboard.Axis(Key.Left, Key.Right, paddleSpeed)
    paddleX = Clamp(paddleX + move * dt, 28 + paddleWidth / 2, W - 28 - paddleWidth / 2)
    UpdatePaddleVisual()
    UpdatePowerUps(dt)
    UpdateHitSparks(dt)
    UpdateExtraBalls(dt)

    if waitingToServe then
        ballX = paddleX
        ballY = paddleY - ballRadius - 5
        Move(ball, ballX, ballY)
        Move(ballGlow, ballX + 2, ballY + 3)
        UpdateTrail(mainTrail, ballX, ballY, false, dt)
        if Keyboard.IsPressed(Key.Space) then
            StartServe()
        end
        return
    end

    if mainBallActive then
        NormalizeBallSpeed()
        local previousY = ballY
        ballX = ballX + ballVX * dt
        ballY = ballY + ballVY * dt
        ballX, ballY, ballVX, ballVY = BounceOffWalls(ballX, ballY, ballVX, ballVY)
        ballX, ballY, ballVX, ballVY = BounceOffPaddle(ballX, ballY, ballVX, ballVY, previousY)
        ballVX, ballVY = HitBrick(ballX, ballY, ballVX, ballVY)

        if ballY - ballRadius > H - 24 then
            mainBallActive = false
            Park(ball)
            Park(ballGlow)
            HideTrail(mainTrail)
            if not AnyExtraBallActive() then
                LoseLife()
                return
            end
        else
            Move(ball, ballX, ballY)
            Move(ballGlow, ballX + 2, ballY + 3)
            UpdateTrail(mainTrail, ballX, ballY, true, dt)
        end
    else
        UpdateTrail(mainTrail, ballX, ballY, false, dt)
    end

    if remainingBricks <= 0 then
        AdvanceLevel()
        return
    end

end
