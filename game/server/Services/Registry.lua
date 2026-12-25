--!strict
-- Keadaan sesi bersama antar-service. Hanya server.
export type Session = {
	player: Player,
	data: any,
	plot: number,
	joinedAt: number,
	buffUntil: number,
	buffStar: number,
	friends: number,
	passes: { [string]: boolean },
	dirty: boolean,
	campusDirty: boolean,
	calls: number,
	callWindow: number,
	income: number,
	vehicle: boolean,
	geniusSpawned: boolean,
	offline: any?,
	holds: { [string]: number },
	ready: boolean,
	country: string,
	carry: string?,
	streak: number,
	quiz: any?,
	village: any?,
	villageCd: number,
	job: any?,
	jobCd: { [string]: number },
	sidangCd: number,
}
local R = {}
R.Sessions = {} :: { [Player]: Session }
R.Plots = {} :: { [number]: Player? }
R.World = { festivalUntil = 0, festivalPaid = false, nextFestival = 0, rainUntil = 0, night = false }
function R.get(p: Player): Session?
	return R.Sessions[p]
end
function R.byUserId(id: number): Session?
	for p, s in R.Sessions do
		if p.UserId == id then
			return s
		end
	end
	return nil
end
-- Posisi lokal karakter terhadap petak
function R.localPos(p: Player, cf: CFrame): Vector3?
	local char = p.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then cf:PointToObjectSpace(root.Position) else nil
end
function R.weekend(): boolean
	local d = os.date("!*t", os.time() + 7 * 3600) :: any -- WIB
	return d.wday == 1 or d.wday == 7
end
function R.day(): number
	return (os.time() + 7 * 3600) // 86400
end
function R.week(): number
	return (R.day() + 3) // 7
end
return R
