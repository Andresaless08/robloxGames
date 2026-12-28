-- MINIMAPA: desenha a cidade vista de cima (1024 px, 1280 studs, centro 0,-100). Rodar no Edit por execute_luau (leva ~90 s).
-- Depois: olhar a prévia em StarterGui.PREVIA_TMP, enviar com AssetService:CreateAssetAsync(shared.MapaImg, Enum.AssetType.Image, {Name=...}),
-- trocar IMAGEM em StarterPlayerScripts.MapaCliente e apagar a prévia.
local AS=game:GetService("AssetService")
local N=1024 local SPAN=1280 local CX,CZ=0,-100
local esc=SPAN/N
local ex={workspace.Terrenos,workspace.Casas}
local mudei={} local transp={}
for _,d in ipairs(workspace:GetDescendants()) do if d:IsA("BasePart") and not d:IsA("Terrain") then
	if d.Transparency>=0.7 then table.insert(ex,d)
	elseif not d.CanQuery and not d:IsDescendantOf(workspace.Terrenos) then d.CanQuery=true table.insert(mudei,d) end
	if d.Transparency>=0.3 and d.Transparency<0.7 then transp[d.Name]=(transp[d.Name] or 0)+1 end
end end
for _,d in ipairs(workspace:GetChildren()) do if d:IsA("SpawnLocation") then table.insert(ex,d) end end
local lim=workspace.Mapa:FindFirstChild("Limites") if lim then table.insert(ex,lim) end
local p=RaycastParams.new() p.FilterDescendantsInstances=ex p.FilterType=Enum.RaycastFilterType.Exclude p.IgnoreWater=false
local pw=RaycastParams.new() pw.FilterDescendantsInstances=ex pw.FilterType=Enum.RaycastFilterType.Exclude pw.IgnoreWater=true
local sol=Vector3.new(-0.55,1,-0.45).Unit
local T={Grass={128,200,92},LeafyGrass={120,192,86},Ground={132,202,94},Sand={248,226,164},Sandstone={240,212,150},Rock={160,158,160},Slate={150,150,156},Limestone={214,206,184},Mud={170,136,100},Pavement={206,206,204},Concrete={206,206,204},Asphalt={92,94,108}}
local H=buffer.create(N*N*4) local B=buffer.create(N*N*4)
local S=buffer.create(N*N*4)
local ok,erro=pcall(function()
local function amostra(x,z)
	local h=workspace:Raycast(Vector3.new(x,500,z),Vector3.new(0,-800,0),p)
	if not h then return 92,190,232,-5 end
	local r,g,b local y=h.Position.Y local luz=1
	if h.Instance:IsA("Terrain") then
		local m=h.Material.Name
		if m=="Water" then
			local f=workspace:Raycast(Vector3.new(x,500,z),Vector3.new(0,-800,0),pw)
			local d=f and math.clamp((y-f.Position.Y)/14,0,1) or 1
			return 150-88*d,222-50*d,238-10*d,y
		end
		local c=T[m] if c then r,g,b=c[1],c[2],c[3] else r,g,b=170,190,150 end
		luz=0.82+0.22*math.max(0,h.Normal:Dot(sol))
	else
		local hh,s,v=h.Instance.Color:ToHSV()
		local c=Color3.fromHSV(hh,math.min(1,s*1.18),math.min(1,v*0.86+0.14))
		r,g,b=c.R*255,c.G*255,c.B*255
		luz=0.72+0.32*math.max(0,h.Normal:Dot(sol))
	end
	if workspace:Raycast(h.Position+h.Normal*0.15,sol*140,pw) then luz*=0.68 end
	return math.min(255,r*luz),math.min(255,g*luz),math.min(255,b*luz),y
end
for j=0,N-1 do
	for i=0,N-1 do
		local R,G,Bb,Y=0,0,0,-99
		for k=0,3 do
			local a,b,c,y=amostra(CX-SPAN/2+(i+0.25+0.5*(k%2))*esc, CZ-SPAN/2+(j+0.25+0.5*(k//2))*esc)
			R+=a G+=b Bb+=c Y=math.max(Y,y)
		end
		local o=(j*N+i)*4
		buffer.writeu8(B,o,R/4) buffer.writeu8(B,o+1,G/4) buffer.writeu8(B,o+2,Bb/4) buffer.writeu8(B,o+3,255)
		buffer.writef32(H,o,Y)
	end
	if j%8==0 then task.wait() end
end
-- lotes: quadrado claro com borda tracejada
for _,t in ipairs(workspace.Terrenos:GetChildren()) do
	local c=t:IsA("BasePart") and t.Position or t:GetPivot().Position
	local x0,z0=math.floor((c.X-30-CX+SPAN/2)/esc),math.floor((c.Z-30-CZ+SPAN/2)/esc) local L=math.floor(60/esc)
	for j=0,L do for i=0,L do local o=((z0+j)*N+x0+i)*4
		local beira=i<2 or j<2 or i>L-2 or j>L-2
		local f=beira and (((i+j)%8<5) and 0.9 or 0.2) or 0.2
		for k=0,2 do local v=buffer.readu8(B,o+k) buffer.writeu8(B,o+k,v+(255-v)*f) end
	end end
end
buffer.copy(S,0,B)
for j=1,N-2 do for i=1,N-2 do
	local o=(j*N+i)*4 local y=buffer.readf32(H,o)
	local m=math.max(buffer.readf32(H,o+4),buffer.readf32(H,o-4),buffer.readf32(H,o+N*4),buffer.readf32(H,o-N*4))
	if m-y>3 then for c=0,2 do buffer.writeu8(S,o+c,buffer.readu8(B,o+c)*0.62) end end
end if j%64==0 then task.wait() end end
end)
for _,d in ipairs(mudei) do d.CanQuery=false end
if not ok then return "ERRO "..tostring(erro) end
local SG=game:GetService("StarterGui") local ant=SG:FindFirstChild("PREVIA_TMP") if ant then ant:Destroy() end
local img=AS:CreateEditableImage({Size=Vector2.new(N,N)}) img:WritePixelsBuffer(Vector2.zero,Vector2.new(N,N),S)
shared.MapaImg=img
local g=Instance.new("ScreenGui") g.Name="PREVIA_TMP" g.IgnoreGuiInset=true g.DisplayOrder=50 g.Parent=SG
for k=0,1 do local l=Instance.new("ImageLabel") l.Size=UDim2.fromOffset(640,640) l.Position=UDim2.fromOffset(650*k,0) l.ImageContent=Content.fromObject(img)
if k==1 then l.ImageRectOffset=Vector2.new(300,400) l.ImageRectSize=Vector2.new(400,400) end l.Parent=g end
return "CanQuery devolvido em "..#mudei
