function EFFECT:Init(data)
    local pos = data:GetOrigin()
    local scale = data:GetScale() or math.random(0.25, 0.35)

    local emitter = ParticleEmitter(pos)
    if not emitter then return end

    effects.BeamRingPoint(pos, 0.5, 0, 50 * scale, 10, 0, Color(255, 255, 255))

    -- Smoke particles
    for i = 1, 2 do
        local particle = emitter:Add("particle/particle_smokegrenade", pos)
        if particle then
            particle:SetVelocity(VectorRand() * math.Rand(50, 150) * scale)
            particle:SetDieTime(math.Rand(1.5, 3.0))
            particle:SetStartAlpha(200)
            particle:SetEndAlpha(0)
            particle:SetStartSize(20 * scale)
            particle:SetEndSize(80 * scale)
            particle:SetRoll(math.Rand(-180, 180))
            particle:SetColor(120, 120, 120)
            particle:SetGravity(Vector(0, 0, 20))
            particle:SetAirResistance(100)
        end
    end

    -- Debris particles
    for i = 1, 2 do
        local particle = emitter:Add("effects/fleck_cement" .. math.random(1, 2), pos)
        if particle then
            particle:SetVelocity(VectorRand() * math.Rand(100, 250) * scale + Vector(0, 0, 100))
            particle:SetDieTime(math.Rand(0.5, 1.5))
            particle:SetStartAlpha(255)
            particle:SetEndAlpha(0)
            particle:SetStartSize(math.Rand(2, 5) * scale)
            particle:SetEndSize(0)
            particle:SetRoll(math.Rand(-180, 180))
            particle:SetColor(150, 150, 150)
            particle:SetGravity(Vector(0, 0, -600))
            particle:SetAirResistance(5)
        end
    end
    
    local particle = emitter:Add("effects/fire_cloud" .. math.random(1, 2), pos)
    if particle then
        particle:SetVelocity(VectorRand() * math.Rand(15, 30) * scale)
        particle:SetDieTime(math.Rand(1, 1.5))
        particle:SetStartAlpha(240)
        particle:SetEndAlpha(0)
        particle:SetStartSize(10 * scale)
        particle:SetEndSize(40 * scale)
        particle:SetRoll(math.Rand(-180, 180))
        particle:SetColor(240, 240, 240)
        particle:SetGravity(Vector(0, 0, 5))
        particle:SetAirResistance(100)
    end

    emitter:Finish()
    sound.Play("ambient/explosions/explode_1.wav", pos, 60, math.random(90, 110))
end

function EFFECT:Think()
    return false
end

function EFFECT:Render()
end