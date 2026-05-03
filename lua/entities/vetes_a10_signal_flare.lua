if SERVER then
    ENT.Lifespan = CreateConVar("a10_flare_lifespan", "15", FCVAR_ARCHIVE, "The time in seconds before the flare disappears. Do not set this to less than the a10_spawn_time.")
    ENT.A10SpawnTime = CreateConVar("a10_spawn_time", "1.5", FCVAR_ARCHIVE, "The time in seconds before the a10 spawns. Do not set this to more than the a10_flare_lifespan.")
    AddCSLuaFile()
elseif CLIENT then
    killicon.AddAlias("vetes_a10_signal_flare", "env_fire")
end
ENT.Base = "base_gmodentity"
ENT.Type = "anim"
ENT.PrintName = "A10 Signal Flare"
ENT.Spawnable = false
ENT.Model = Model("models/weapons/w_eq_smokegrenade_thrown.mdl")
ENT.AdminSpawnable = false
ENT.PhysgunDisabled = true
ENT.DoNotDuplicate = true
ENT.DisableDuplicator = true

ENT.FlareSound = Sound("weapons/flaregun/burn.wav")
ENT.A10CallInResponse = Sound("weapons/vetes/a10_call_in_response.wav")
ENT.SpawnTime = 0
ENT.BarrageTrace = nil

function ENT:Initialize()
    if CLIENT then return end
    self.SpawnTime = CurTime()
    self:SetModel(self.Model)
    self:SetMoveType(MOVETYPE_VPHYSICS)
    self:SetSolid(SOLID_BBOX)
    self:PhysicsInit(SOLID_VPHYSICS)
    self:EmitSound(self.FlareSound, 75, 100, 0.75)
end

function ENT:Think()
    if CLIENT then return false end
    local deltaTime = CurTime() - self.SpawnTime
    if deltaTime >= self.Lifespan:GetInt() then
        self:Remove()
    elseif not self.BarrageTrace and deltaTime >= self.A10SpawnTime:GetFloat() then
        --self:SetMoveType(MOVETYPE_NONE) -- better solution than this?
        if not IsValid(self:GetOwner()) then self:Remove() return end
        local traceData = {
            start = self:GetPos(),
            endpos = self:GetPos() + Vector(0, 0, 100000),
            filter = {}, -- skip everything, only care about the world.
            whitelist = true
        }
        self.BarrageTrace = util.TraceLine(traceData)
        self.BarragePos = self:GetPos()
        if not self.BarrageTrace.HitSky then
            self:GetOwner():ChatPrint("A10 Stafting Run can only be deployed when outside and in the open.")
            self:Remove()
            return
        end
        if not A10SpawnEnabled:GetBool() then
            self:GetOwner():ChatPrint("A10 Stafting Run has not been configured in the server. Tell the superadmins to configure it with the console command a10_spawnsetup.")
            self:Remove()
            return
        end
        self.A10Ent = ents.Create("vetes_a10")
        if not IsValid(self.A10Ent) then self:Remove() return end
        self.A10Ent:SetPos(self.BarragePos)
        self.A10Ent:SetOwner(self:GetOwner())
        self.A10Ent:Spawn()
        self.A10Ent:SetDestinationPoint(self)
        if IsValid(self:GetOwner():GetActiveWeapon()) then
            self:GetOwner():GetActiveWeapon():EmitSound(self.A10CallInResponse, 60, 100, 1)
        end
    end
    if deltaTime >= 1 then
        for _, ent in ipairs(ents.FindInSphere(self:GetPos(), 10)) do
            if ent:IsPlayer() or ent:IsNPC() then
                local dmg = DamageInfo()
                dmg:SetAttacker(self:GetOwner())
                dmg:SetInflictor(self)
                dmg:SetDamage(10)
                dmg:SetDamageType(DMG_BURN)
                ent:TakeDamageInfo(dmg)
            end
        end
    end
    return false
end

function ENT:OnRemove()
    if CLIENT then return end
    self:StopSound(self.FlareSound)
end