if SERVER then
    SWEP.A10FlareDelay = CreateConVar("a10_flare_delay", "10", FCVAR_ARCHIVE, "The time in seconds before the player is allowed to throw another flare to call a A10.")
    AddCSLuaFile()
    AddCSLuaFile("effects/vetes_a10_flare_smoke.lua")
    AddCSLuaFile("effects/vetes_a10_explosion.lua")

    A10SpawnEnabled = CreateConVar("a10_spawn_enabled", "false", FCVAR_ARCHIVE, "")
    A10SpawnPosMinX = CreateConVar("a10_spawn_minx", "-1", FCVAR_ARCHIVE, "")
    A10SpawnPosMinY = CreateConVar("a10_spawn_miny", "-1", FCVAR_ARCHIVE, "")
    A10SpawnPosZ = CreateConVar("a10_spawn_z", "-1", FCVAR_ARCHIVE, "")
    A10SpawnPosMaxX = CreateConVar("a10_spawn_maxx", "-1", FCVAR_ARCHIVE, "")
    A10SpawnPosMaxY = CreateConVar("a10_spawn_maxy", "-1", FCVAR_ARCHIVE, "")
    util.AddNetworkString("a10_change_spawn_config")

    net.Receive("a10_change_spawn_config", function(len, ply)
        if not ply:IsUserGroup("superadmin") then return end

        if A10SpawnEnabled:GetBool() or A10SpawnPosMinX:GetFloat() == -1 then
            ply:ChatPrint("Setting up new a10 spawn configuration.")
            A10SpawnEnabled:SetBool(false)
            A10SpawnPosMaxX:SetFloat(-1)
            A10SpawnPosMaxY:SetFloat(-1)
            A10SpawnPosMinX:SetFloat(ply:GetPos().x)
            A10SpawnPosMinY:SetFloat(ply:GetPos().y)
            A10SpawnPosZ:SetFloat(ply:GetPos().z)
            ply:ChatPrint("First corner recorded, now go to the opposite corner of the map.")
        else
            local lastX = A10SpawnPosMinX:GetFloat()
            local lastY = A10SpawnPosMinY:GetFloat()
            local thisX = ply:GetPos().x
            local thisY = ply:GetPos().y
            if thisX > lastX then
                A10SpawnPosMaxX:SetFloat(thisX)
            else
                A10SpawnPosMinX:SetFloat(thisX)
                A10SpawnPosMaxX:SetFloat(lastX)
            end
            if thisY > lastY then
                A10SpawnPosMaxY:SetFloat(thisY)
            else
                A10SpawnPosMinY:SetFloat(thisY)
                A10SpawnPosMaxY:SetFloat(lastY)
            end
            A10SpawnEnabled:SetBool(true)
            ply:ChatPrint("A10 spawn coordinates now setup and enabled.")
        end
    end)
elseif CLIENT then
    SWEP.WepSelectIcon = surface.GetTextureID("weapons/vetes/weapon_vetes_a10_strafing_run.vtf")
    SWEP.IconOverride = "weapons/vetes/weapon_vetes_a10_strafing_run.vtf"
    killicon.Add("weapon_a10_strafing_run", "weapons/vetes/killicon_vetes_a10_strafing_run", Color(255, 255, 255, 255))

    concommand.Add("a10_spawnsetup", function()
        net.Start("a10_change_spawn_config")
        net.SendToServer()
    end)
end

SWEP.PrintName = "A10 Strafing Run" -- maybe call it EAGLE OUT/something related to Helldivers?
SWEP.Author = "Vetes"
SWEP.Purpose = ""
SWEP.Instructions = "Primary to signal to a A10 for a strafing run."
SWEP.ViewModel = Model("models/weapons/cstrike/c_eq_smokegrenade.mdl")
SWEP.WorldModel = Model("models/weapons/w_eq_smokegrenade.mdl")
SWEP.Weight = 5
SWEP.Slot = 4
SWEP.SlotPos = 10
SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true
SWEP.Category = "Vetes' SWeps"
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.HoldType = "grenade"
SWEP.UseHands = true

SWEP.Primary.Sound = Sound("weapons/vetes/a10_call_in.wav")
SWEP.Primary.ClipSize		= -1
SWEP.Primary.DefaultClip	= -1
SWEP.Primary.Automatic		= false
SWEP.Primary.Ammo			= "none"
SWEP.Primary.Delay = 1
SWEP.Primary.SoundLevel = 60
SWEP.Primary.PitchPercent = 100
SWEP.Primary.Volume = 1

SWEP.Secondary.ClipSize		= -1
SWEP.Secondary.DefaultClip	= -1
SWEP.Secondary.Automatic	= false
SWEP.Secondary.Ammo			= "none"

function SWEP:Initialize()
    self:SetHoldType(self.HoldType)
end

function SWEP:Deploy()
    self:SendWeaponAnim(ACT_VM_DRAW)
    self:SetNextPrimaryFire(CurTime() + 1)
    self:GoIdle(1)
    return true
end

function SWEP:PrimaryAttack()
    if not IsFirstTimePredicted() then return end
    self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
    if self.Priming then return end
    self.Priming = true
    self:SendWeaponAnim(ACT_VM_PULLBACK_HIGH)
end

function SWEP:ThrowGrenade()
    local owner = self:GetOwner()
    if not IsValid(owner) then return end
    self:SendWeaponAnim(ACT_VM_THROW)
    owner:SetAnimation(PLAYER_ATTACK1)
    if CLIENT then return end
    local grenade = ents.Create("vetes_a10_signal_flare")
    if not IsValid(grenade) then return end
    local startPos = owner:GetShootPos() + owner:EyeAngles():Right() * 8
    grenade:SetPos(startPos)
    grenade:SetOwner(owner)
    grenade:Spawn()
    grenade:Activate()
    local phys = grenade:GetPhysicsObject()
    if IsValid(phys) then
        local tData = owner:GetEyeTrace()
        local throwVector = owner:GetAimVector() * 5000
        if not tData.HitSky then
            local flightTime = 1.5
            if tData.HitPos:Distance(startPos) < 1000 then
                flightTime = 0.5
            end
            throwVector = ((tData.HitPos - startPos) / flightTime - 0.5 * Vector(0, 0, -600) * flightTime) * phys:GetMass()
        end
        phys:ApplyForceCenter(throwVector)
    end
    timer.Create("vetes_a10_flare_smoke_" .. grenade:EntIndex(), 0.1, grenade.Lifespan:GetInt() / 0.1, function()
        if not IsValid(grenade) or not IsValid(owner) then return end

        local effectData = EffectData()
        effectData:SetOrigin(grenade:GetPos())
        util.Effect("vetes_a10_flare_smoke", effectData)
    end)
    owner:EmitSound(self.Primary.Sound, self.Primary.SoundLevel, 100, self.Primary.Volume)
end


function SWEP:Think()
    if not IsValid(self:GetOwner()) then return end
    if self.Priming and not self:GetOwner():KeyDown(IN_ATTACK) then
        if SERVER then
            self:SetNextPrimaryFire(CurTime() + self.A10FlareDelay:GetInt())
        end
        self:ThrowGrenade()
        self.Priming = false
        timer.Simple(1, function()
            if not IsValid(self) or not IsValid(self:GetOwner()) then return end
            self:SendWeaponAnim(ACT_VM_DRAW)
            self:GoIdle(1)
        end)
    end
end

function SWEP:GoIdle(time)
    if not IsValid(self) or not IsValid(self:GetOwner()) then return end
    timer.Simple(time, function()
        if not IsValid(self) then return end
        self:SendWeaponAnim(ACT_VM_IDLE) -- this animation isn't set to loop? Why tf not. I CBA.
    end)
end