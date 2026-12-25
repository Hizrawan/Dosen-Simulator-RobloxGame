--!strict
-- Salinan data pemain di client + sinyal sederhana.
local S: any = {
	data = nil :: any, cash = 0, bank = 0, income = 0, gpa = {} :: { number }, buffLeft = 0, buffStar = 0, buffAt = 0,
	views = {} :: { [number]: any }, world = {} :: any, inClass = false, building = false, photo = false, compact = false,
}
local subs: { [string]: { (...any) -> () } } = {}
function S.on(ev: string, fn: (...any) -> ())
	subs[ev] = subs[ev] or {}
	table.insert(subs[ev], fn)
end
function S.fire(ev: string, ...: any)
	for _, fn in subs[ev] or {} do
		task.spawn(fn, ...)
	end
end
function S.gpaOf(i: number): number
	return S.gpa[i] or (S.data and S.data.students[i] and S.data.students[i].gpa) or 0
end
-- pose tambahan per frame (jalan dan parade), dipanggil di dalam batch BulkMoveTo
local posers: { (number) -> () } = {}
function S.onPose(fn: (number) -> ()): () -> ()
	table.insert(posers, fn)
	return function()
		local i = table.find(posers, fn)
		if i then
			table.remove(posers, i)
		end
	end
end
function S.fire2(t: number)
	for _, fn in table.clone(posers) do
		fn(t)
	end
end
S.classPlot = 0
return S
