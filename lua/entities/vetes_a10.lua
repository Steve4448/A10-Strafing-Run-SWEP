if SERVER then
    ENT.A10Speed = CreateConVar("a10_speed", "60", FCVAR_ARCHIVE, "The speed the A10 travels at.")
    ENT.A10BulletRadius = CreateConVar("a10_bullet_explosion_radius", "100", FCVAR_ARCHIVE, "The radius of the explosive bullets.")
    ENT.A10BulletDamage = CreateConVar("a10_bullet_explosion_damage", "50", FCVAR_ARCHIVE, "The damage of the explosive bullets.")
    ENT.A10BulletSpreadX = CreateConVar("a10_bullet_base_spread_x", "0", FCVAR_ARCHIVE, "The base spread on the x axis of the bullets. Can be negative or positive to adjust the bullet spread.")
    ENT.A10BulletSpreadY = CreateConVar("a10_bullet_base_spread_y", "0", FCVAR_ARCHIVE, "The base spread on the y axis of the bullets. Can be negative or positive to adjust the bullet spread.")
    ENT.A10BarrageCountLimit = CreateConVar("a10_barrage_count_limit", "0", FCVAR_ARCHIVE, "The amount of times the A10 will fire. Set to 0 to fire as long as possible.")
    AddCSLuaFile()
end
ENT.Base = "base_gmodentity"
ENT.Type = "anim"
ENT.PrintName = "A10"
ENT.Spawnable = false
ENT.Model = Model("models/codbo2/vehicles/a10.mdl")
ENT.AdminSpawnable = false
ENT.PhysgunDisabled = true
ENT.DoNotDuplicate = true
ENT.DisableDuplicator = true

ENT.A10DriveBySound = Sound("weapons/vetes/a10_drive_by.wav")

ENT.SpawnTime = 0
ENT.Lifespan = 60
ENT.A10Vel = nil
ENT.AllowedBBStart = nil
ENT.AllowedBBEnd = nil
ENT.BarrageCount = 0
ENT.BarrageBBStart = nil
ENT.BarrageBBEnd = nil
ENT.BarrageFlare = nil
ENT.BarrageFlareLastPos = nil
ENT.ExtraRenderBounds = Vector(10000, 10000, 1000)
ENT.DummyEntity = nil
ENT.ClientDummyEntity = nil

function ENT:SetupDataTables()
    self:NetworkVar("Vector", 0, "A10Pos")
    self:NetworkVar("Angle", 0, "A10Ang")
end

function ENT:Initialize()
    if CLIENT then
        self:SetRenderBounds(-self.ExtraRenderBounds, self.ExtraRenderBounds)
        return
    end
    self.SpawnTime = CurTime()
    self:SetModel(self.Model)
    self:SetMoveType(MOVETYPE_NONE)
    self:PhysicsInit(SOLID_NONE)
    self:DrawShadow(false)

    local minx = GetConVar("a10_spawn_minx"):GetFloat()
    local miny = GetConVar("a10_spawn_miny"):GetFloat()
    local z    = GetConVar("a10_spawn_z"):GetFloat()
    local maxx = GetConVar("a10_spawn_maxx"):GetFloat()
    local maxy = GetConVar("a10_spawn_maxy"):GetFloat()
    local spawnPos = Vector(0, 0, z)
    local edge = math.random(1,4) -- choose one of four edges
    if edge == 1 then
        -- Left edge: x = minx, y random
        spawnPos.x = minx
        spawnPos.y = math.random(miny, maxy)
    elseif edge == 2 then
        -- Right edge: x = maxx, y random
        spawnPos.x = maxx
        spawnPos.y = math.random(miny, maxy)
    elseif edge == 3 then
        -- Bottom edge: y = miny, x random
        spawnPos.y = miny
        spawnPos.x = math.random(minx, maxx)
    elseif edge == 4 then
        -- Top edge: y = maxy, x random
        spawnPos.y = maxy
        spawnPos.x = math.random(minx, maxx)
    end
    self.BarrageForwardOffset = -self.A10Speed:GetInt() * 7
    self.AllowedBBStart = Vector(minx, miny, z - 50)
    self.AllowedBBEnd = Vector(maxx, maxy, z + 50)
    self:SetA10Pos(spawnPos)

    self.DummyEntity = ents.Create("prop_physics") -- Dummy entity used to be the actual source of the bullets, otherwise the tracers weren't showing or doing weird things.
    --self.DummyEntity:SetModel(self.Model)
    self.DummyEntity:SetMoveType(MOVETYPE_NONE)
    self.DummyEntity:PhysicsInit(SOLID_NONE)
    self.DummyEntity:DrawShadow(false)
    self.DummyEntity:SetPos(spawnPos)

    self.BulletCallback = function(attacker, tr, dmginfo)
        if not IsValid(self) or not IsValid(attacker) then return end
        util.BlastDamage(attacker, self:GetOwner(), tr.HitPos, self.A10BulletRadius:GetInt(), self.A10BulletDamage:GetInt())
        local effectData = EffectData()
        effectData:SetOrigin(tr.HitPos)
        util.Effect("vetes_a10_explosion", effectData)
    end
    self:EmitSound("ambient/machines/aircraft_distant_flyby3.wav", 100, math.random(90, 110), 1)
end

function ENT:SetDestinationPoint(flare)
    self.BarrageFlare = flare
    local point = flare:GetPos()
    self.BarrageBBStart = Vector(point.x - 1000, point.y - 1000, self:GetA10Pos().z - 50)
    self.BarrageBBEnd = Vector(point.x + 1000, point.y + 1000, self:GetA10Pos().z + 50)

    local direction = (point - self:GetA10Pos()):GetNormalized()
    self.A10Vel = direction * self.A10Speed:GetInt()
    self.A10Vel.z = 0
    local angle = direction:Angle()
    angle.pitch = 0
    angle.roll = 0
    self:SetA10Ang(angle)
    self.DummyEntity:SetAngles(angle)
end

function ENT:Think()
    if CLIENT then
        if not self.LerpPos then
            self.LerpPos = self:GetA10Pos()
        end
        self.LerpPos = LerpVector(FrameTime() * 5, self.LerpPos, self:GetA10Pos())
        return
    end
    if self.A10Vel then
        self:SetA10Pos(self:GetA10Pos() + self.A10Vel)
        self.DummyEntity:SetPos(self:GetA10Pos())
    end
    if CurTime() - self.SpawnTime >= self.Lifespan or -- have a life span just incase something goes wrong.
        not self:GetA10Pos():WithinAABox(self.AllowedBBStart, self.AllowedBBEnd) then -- A10 exited BB.
        if CurTime() - self.SpawnTime <= 1 and IsValid(self:GetOwner()) then
            self:GetOwner():ChatPrint("The A10 immediately exited it's allowed area indicating it is setup incorrectly!")
        end
        self:Remove()
        return
    end
    if IsValid(self.BarrageFlare) then
        --[[if not self.BarrageFlareLastPos or self.BarrageFlareLastPos:DistToSqr(self.BarrageFlare:GetPos()) >= 30 then
            local point = self.BarrageFlare:GetPos()
            self.BarrageBBStart = Vector(point.x - 1000, point.y - 1000, self:GetA10Pos().z - 50)
            self.BarrageBBEnd = Vector(point.x + 1000, point.y + 1000, self:GetA10Pos().z + 50)
            self.BarrageFlareLastPos = self.BarrageFlare:GetPos()
        end]]
        local traceData = {
            start = self.BarrageFlare:GetPos(),
            endpos = self:GetA10Pos(),
            filter = {self.DummyEntity},
            whitelist = true
        }
        local barrageTrace = util.TraceLine(traceData)
        if (not barrageTrace.HitWorld or barrageTrace.HitSky) and self:GetA10Pos():WithinAABox(self.BarrageBBStart, self.BarrageBBEnd) then
            local toBarragePoint = self.BarrageFlare:GetPos() - self:GetA10Pos()
            local barrageLimit = self.A10BarrageCountLimit:GetInt()
            if (barrageLimit == 0 or self.BarrageCount < barrageLimit) and toBarragePoint:Dot(self.A10Vel) > -50000 then
                -- Calculate spread directly from height (higher altitude = less spread)
                local spreadFactor = 1 / (self:GetA10Pos().z * 0.01)
                local spreadX = self.A10BulletSpreadX:GetFloat() + spreadFactor
                local spreadY = self.A10BulletSpreadY:GetFloat() + spreadFactor
                local bulletData = { -- make it explosive rounds.
                    Attacker = self:GetOwner(),
                    Damage = 10,
                    Num = 6,
                    TracerName = "HelicopterTracer",
                    Src = barrageTrace.HitPos + Vector(math.random(-15, 15), math.random(-15, 15), 0),
                    Dir = (self.BarrageFlare:GetPos() - barrageTrace.HitPos + self:GetA10Ang():Forward() * self.BarrageForwardOffset):GetNormalized(),
                    Spread = Vector(spreadX, spreadY, 0),
                    Callback = self.BulletCallback
                }
                self.DummyEntity:FireBullets(bulletData)
                if not self.DummyEntity.PlayingDrivebySound then
                    self.DummyEntity.PlayingDrivebySound = true
                    self.DummyEntity:EmitSound("ambient/machines/aircraft_distant_flyby1.wav", 120, math.random(90, 110), 1)
                    self:EmitSound(self.A10DriveBySound, 80, 100, 1)
                end
                self.BarrageForwardOffset = self.BarrageForwardOffset + self.A10Speed:GetInt()
                self.BarrageCount = self.BarrageCount + 1
            end
        end
    end
    self:NextThink(CurTime() + 0.05)
    return true
end

function ENT:Draw()
    if not IsValid(self.ClientDummyEntity) then --cside ents can just get deleted during lag, so check if it still exists.
        self.ClientDummyEntity = ClientsideModel(self.Model) -- make a csmodel so render.Model is more effiecent by reusing it.
        self.ClientDummyEntity:SetSkin(math.random(0, 1))
        self.ClientDummyEntity:SetNoDraw(true)
    end
    local pos = self.LerpPos
    local ang = self:GetA10Ang()
    if pos and ang then
        --ang.yaw = ang.yaw + 90
        --[[render.Model({
            model = self:GetModel(),
            pos = pos,
            angle = ang
        }, self.ClientDummyEntity)]]
        self.ClientDummyEntity:SetPos(pos)
        self.ClientDummyEntity:SetAngles(ang)
        self.ClientDummyEntity:DrawModel()
    end
end

function ENT:OnRemove()
    if CLIENT then
        if IsValid(self.ClientDummyEntity) then
            self.ClientDummyEntity:Remove()
        end
        return
    end
    if IsValid(self.DummyEntity) then
        self.DummyEntity:Remove()
    end
end