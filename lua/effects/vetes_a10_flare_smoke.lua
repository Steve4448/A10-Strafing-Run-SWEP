function EFFECT:Init(data)
    self.Position = data:GetOrigin()
    self.Emitter = ParticleEmitter(self.Position, false)

    -- Create particles continuously
    if self.Emitter then
        for i = 1, 4 do
            local particle = self.Emitter:Add("particle/smokesprites_000" .. math.random(1, 9), self.Position)
            if particle then
                particle:SetVelocity(VectorRand() * 25 + Vector(0, 0, 200)) -- Random upward movement
                particle:SetDieTime(math.Rand(1, 3)) -- Particle lifetime
                particle:SetStartAlpha(math.Rand(150, 255)) -- Start transparency
                particle:SetEndAlpha(0) -- Fade out
                particle:SetStartSize(math.Rand(10, 20)) -- Initial size
                particle:SetEndSize(math.Rand(20, 30)) -- End size
                particle:SetRoll(math.Rand(0, 360)) -- Random rotation
                particle:SetRollDelta(math.Rand(-1, 1)) -- Rotation speed
                particle:SetColor(255, 150, 150) -- Smoke color (red)
                particle:SetGravity(Vector(0, 0, 10)) -- Slight upward pull
                particle:SetAirResistance(10) -- Reduce speed over time
            end
        end
        self.Emitter:Finish()
    end
end

function EFFECT:Think()
    return false
end

function EFFECT:Render()
end