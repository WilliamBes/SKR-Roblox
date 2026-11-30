-- Charge en tâche de fond les meshes décrits dans Config (mesh, texture, yaw).
local AssetService = game:GetService("AssetService")

export type Model = { mesh: string, texture: string, yaw: number }

local Meshes = {}

-- onReady reçoit un MeshPart à cloner, dont la plus grande dimension vaut length.
-- En cas d'échec, onReady n'est pas appelé : l'appelant garde sa forme de secours.
function Meshes.load(name: string, model: Model, length: number, onReady: (MeshPart) -> ())
	task.spawn(function()
		local ok, result = pcall(function()
			return AssetService:CreateMeshPartAsync(Content.fromUri(model.mesh))
		end)
		if not ok then
			warn(`Mesh {name} non chargé : {result}`)
			return
		end
		local mesh = result :: MeshPart
		mesh.TextureID = model.texture
		mesh.Size *= length / math.max(mesh.Size.X, mesh.Size.Y, mesh.Size.Z)
		mesh.PivotOffset = CFrame.Angles(0, math.rad(model.yaw), 0):Inverse()
		onReady(mesh)
	end)
end

return Meshes
