local W = game_window.resolution.x
local H = game_window.resolution.y

local leftPaddle
local rightPaddle
local ball

local ballPos = vec2f(W/2,H/2)
local ballVel = vec2f(300,250)

local paddleSpeed = 400

local function Init()

    leftPaddle = Entman.AddRect(
        "Left",
        world_id,
        vec2f(40,H/2),
        vec2f(20,120),
        ColorRGB(255,255,255),
        true,false)

    rightPaddle = Entman.AddRect(
        "Right",
        world_id,
        vec2f(W-40,H/2),
        vec2f(20,120),
        ColorRGB(255,255,255),
        true,false)

    ball = Entman.AddCircle(
        "Ball",
        world_id,
        ballPos,
        12,
        ColorRGB(255,255,255),
        true,false)
end

function update(dt)

    local lp = leftPaddle:GetPosition()
    local rp = rightPaddle:GetPosition()

    lp.y = lp.y + Keyboard.Axis(Key.W,Key.S,paddleSpeed)*dt
    rp.y = rp.y + Keyboard.Axis(Key.Up,Key.Down,paddleSpeed)*dt

    leftPaddle:SetPosition(lp)
    rightPaddle:SetPosition(rp)

    ballPos.x = ballPos.x + ballVel.x*dt
    ballPos.y = ballPos.y + ballVel.y*dt

    if ballPos.y < 0 or ballPos.y > H then
        ballVel.y = -ballVel.y
    end

    if math.abs(ballPos.x-lp.x) < 25 and
       math.abs(ballPos.y-lp.y) < 70 then
        ballVel.x = math.abs(ballVel.x)
    end

    if math.abs(ballPos.x-rp.x) < 25 and
       math.abs(ballPos.y-rp.y) < 70 then
        ballVel.x = -math.abs(ballVel.x)
    end

    if ballPos.x < 0 then
        ballPos = vec2f(W/2,H/2)
    end

    if ballPos.x > W then
        ballPos = vec2f(W/2,H/2)
    end

    ball:SetPosition(ballPos)
end

Init()