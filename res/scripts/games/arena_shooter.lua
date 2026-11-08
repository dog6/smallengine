local player
local bullets = {}

local W = game_window.resolution.x
local H = game_window.resolution.y

function fire(dx,dy,p)

    local bullet = Entman.AddCircle(
        "bullet",
        world_id,
        p,
        6,
        ColorRGB(255,255,0),
        true,false)

    table.insert(
        bullets,
        {
            ent=bullet,
            x=p.x,
            y=p.y,
            dx=dx,
            dy=dy
        }
    )
end

function update(dt)

    local p = player:GetPosition()

    p.x = p.x +
        Keyboard.Axis(Key.A,Key.D,250)*dt

    p.y = p.y +
        Keyboard.Axis(Key.W,Key.S,250)*dt

    player:SetPosition(p)

    if Keyboard.IsDown(Key.Up) then
        fire(0,-1,p)
    end

    for _,b in ipairs(bullets) do

        b.x = b.x + b.dx*500*dt
        b.y = b.y + b.dy*500*dt

        b.ent:SetPosition(
            vec2f(b.x,b.y))
    end
end

player = Entman.AddRect(
    "Player",
    world_id,
    vec2f(W/2,H/2),
    vec2f(32,32),
    ColorRGB(0,255,255),
    true,false)