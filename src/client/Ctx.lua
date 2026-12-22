--!strict
-- Shared client-side context (single require cache per LocalScript environment).

local Ctx = {}

Ctx.s = {
	state = nil :: any,
	ready = false,
	timeOffset = 0,
	compact = false,
	panelWidth = 900,
	panelHeight = 620,
	panelOpen = false,
	panelTab = "kampus",
	renderedTab = nil :: any,
	lastSig = nil :: any,
	selectedPad = nil :: any,
	scrollMemory = {} :: { [string]: number },
	researchDeadline = nil :: number?,
	cycleDeadline = nil :: number?,
	promoDeadline = nil :: number?,
	activity = nil :: any,
	welcomeVisible = false,
	welcomeDismissed = false,
	live = {} :: any,
}

Ctx.ui = {} :: any
Ctx.cb = {} :: any

Ctx.TABS = {
	{ id = "kampus", icon = "🏛️", label = "Kampus", title = "Kampus Saya", sub = "Bangun, kelola, dan kembangkan institusimu" },
	{ id = "karier", icon = "🎓", label = "Karier", title = "Karier Dosen", sub = "Naik pangkat dan asah kemampuan mengajar" },
	{ id = "riset", icon = "🔬", label = "Riset", title = "Riset & Publikasi", sub = "Kumpulkan data hingga terbit di jurnal" },
	{ id = "misi", icon = "📜", label = "Misi", title = "Misi Akademik", sub = "Ikuti alur perjalanan dosen baru" },
	{ id = "toko", icon = "🍜", label = "Toko", title = "Kantin Nusantara", sub = "Isi energi dengan makanan khas kampus" },
	{ id = "panduan", icon = "📖", label = "Panduan", title = "Panduan Bermain", sub = "Kontrol, lokasi penting, dan tips sukses" },
}

function Ctx.serverNow(): number
	return os.time() + Ctx.s.timeOffset
end

function Ctx.tabInfo(id: string)
	for _, t in ipairs(Ctx.TABS) do
		if t.id == id then
			return t
		end
	end
	return Ctx.TABS[1]
end

-- Usable viewport size for UI layout (already excludes safe-area insets).
function Ctx.viewport(): Vector2
	local ui = Ctx.ui
	local vp = nil
	if ui.hudLayer then
		vp = ui.hudLayer.AbsoluteSize
	end
	if (not vp or vp.X <= 0 or vp.Y <= 0) and ui.gui then
		vp = ui.gui.AbsoluteSize
	end
	if not vp or vp.X <= 0 or vp.Y <= 0 then
		local cam = workspace.CurrentCamera
		vp = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	end
	return vp
end

return Ctx
