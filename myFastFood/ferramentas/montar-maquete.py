# Gera a maquete em blocos do My Fast Food.
#   python ferramentas/montar-maquete.py
# Saidas: maquete.rbxlx (abre no Roblox Studio) e arte/plantas/maquete.png (vista de cima).
# Para mudar uma medida, mude aqui em cima e rode de novo.
import math, os, random
from xml.sax.saxutils import escape
from PIL import Image, ImageDraw

LOTES = 6
LOTE = 120           # lado do lote
FRENTE = 170         # do centro da praca ate a frente do lote
PRACA = 50           # raio da praca
RUA = 20             # largura da estrada
MONTANHA = FRENTE + LOTE + 96       # raio do anel de montanhas
VELOCIDADES = {"walk": 16, "bike": 30, "car": 50}

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
METADE = LOTE / 2
CENTRO = FRENTE + METADE
random.seed(6)

# codigo -> (ingles, portugues)
TEXTOS = {
    "plaza.ranking": ("RANKING", "RANKING"),
    "plaza.vehicles": ("VEHICLE SHOP", "LOJA DE VEÍCULOS"),
    "plaza.delivery": ("DELIVERY CENTER", "CENTRAL DE ENTREGAS"),
    "lot.meat": ("MEAT PLANT", "FRIGORÍFICO"),
    "lot.dock": ("DELIVERY BAY", "VAGA DO DELIVERY"),
    "lot.dining": ("DINING ROOM (10 TABLES)", "SALÃO (10 MESAS)"),
    "lot.dining1": ("STARTER (1 TABLE)", "COMEÇO (1 MESA)"),
    "lot.wheat": ("WHEAT", "TRIGO"),
    "lot.corn": ("CORN", "MILHO"),
    "lot.mill": ("MILL", "MOINHO"),
    "lot.dough": ("DOUGH", "MASSA"),
    "lot.oven": ("OVEN", "FORNO"),
    "lot.rack": ("BUNS", "PÃES"),
    "lot.grinder": ("GRINDER", "MOEDOR"),
    "lot.fridge": ("FRIDGE", "GELADEIRA"),
    "lot.fryer": ("FRYER", "FRITADEIRA"),
    "lot.assembly": ("ASSEMBLY", "MONTAGEM"),
    "lot.pens": ("CATTLE", "CURRAIS"),
    "speed.walk": ("Walk", "A pé"),
    "speed.bike": ("Bike", "Bicicleta"),
    "speed.car": ("Car", "Carro"),
}
for n in range(1, LOTES + 1):
    TEXTOS[f"lot.{n}"] = (f"LOT {n}", f"LOTE {n}")

GRAMA, GRAMA2 = (140, 198, 101), (118, 178, 84)
ASFALTO, PEDRA, CREME = (74, 78, 86), (201, 192, 176), (255, 246, 229)
VERDE, LARANJA, MARROM = (31, 138, 132), (244, 166, 58), (120, 82, 52)
BRANCO, TERRA, TRIGO = (238, 242, 245), (150, 108, 70), (232, 193, 90)
MONTE, MONTE2, COPA = (126, 142, 120), (150, 160, 146), (74, 142, 70)

MAQUINAS = {"Appliance", "Field", "Mill"}
pecas = []  # nome, pasta, tamanho, posicao, matriz, cor, forma, etiqueta
ID = (1, 0, 0, 0, 1, 0, 0, 0, 1)
DEITADO = (0, -1, 0, 1, 0, 0, 0, 0, 1)  # cilindro em pe


def girar(ang):
    """Eixos do lote: x para o lado, z para fora da praca."""
    dx, dz = math.cos(ang), math.sin(ang)
    return (dz, 0, dx, 0, 1, 0, -dx, 0, dz)


def bloco(nome, pasta, tam, pos, cor, m=ID, forma=1, etiqueta=None):
    pecas.append((nome, pasta, tam, pos, m, cor, forma, etiqueta))


def cilindro(nome, pasta, raio, alt, x, y, z, cor, etiqueta=None):
    bloco(nome, pasta, (alt, raio * 2, raio * 2), (x, y, z), cor, DEITADO, 2, etiqueta)


class Lugar:
    """Coloca blocos usando as medidas do lote (frente em z = -METADE, fundo em z = METADE)."""
    def __init__(self, pasta, ang):
        self.pasta, self.ang, self.m = pasta, ang, girar(ang)
        self.recuo = 0  # soma no z: encosta o exemplo na frente do lote

    def mundo(self, x, z, r=CENTRO):
        dx, dz = math.cos(self.ang), math.sin(self.ang)
        return dx * (r + z) + dz * x, dz * (r + z) - dx * x

    def por(self, nome, x, z, larg, prof, alt, cor, base=0.0, etiqueta=None):
        px, pz = self.mundo(x, z + self.recuo)
        bloco(nome, self.pasta, (larg, alt, prof), (px, base + alt / 2, pz), cor, self.m, 1, etiqueta)


def mesa(l, x, z):
    l.por("Table", x, z, 4, 4, 2.6, LARANJA, 0.6)
    for cx, cz in ((3.4, 0), (-3.4, 0), (0, 3.4), (0, -3.4)):
        l.por("Chair", x + cx, z + cz, 1.8, 1.8, 1.6, VERDE, 0.6)


def paredes(l, x0, x1, z0, z1, alt=5):
    """Paredes baixas, com porta de 10 na frente e no fundo."""
    m = (x0 + x1) / 2
    for z in (z0, z1):
        for a, b in ((x0, m - 5), (m + 5, x1)):
            l.por("Wall", (a + b) / 2, z, b - a, 1, alt, CREME, 0.6)
    for x in (x0, x1):
        l.por("Wall", x, (z0 + z1) / 2, 1, z1 - z0, alt, CREME, 0.6)


def restaurante_cheio(l):
    l.por("Floor", 0, -20, 80, 40, 0.3, PEDRA, 0.3)
    paredes(l, -40, 40, -40, 0)
    l.por("Counter", 12, -14, 1.5, 26, 3, VERDE, 0.6)
    vagas = [(-33 + 12 * c, -33 + 12.5 * f) for f in range(3) for c in range(4)]
    for x, z in [v for v in vagas if v not in (vagas[3], vagas[11])]:
        mesa(l, x, z)
    # pao na parede do lado, carne no fundo, montagem perto do balcao
    for x, z, larg, prof, cod in ((36, -33, 5, 6, "dough"), (36, -24, 5, 6, "oven"), (36, -15, 5, 6, "rack"),
                                  (33, -4, 5, 5, "grinder"), (26, -4, 5, 5, "fridge"), (26, -14, 5, 6, "fryer"),
                                  (19, -24, 5, 8, "assembly")):
        l.por("Appliance", x, z, larg, prof, 4, BRANCO, 0.6, "lot." + cod)
    l.por("LabelDining", -20, -20, 0.2, 0.2, 0.2, CREME, 9, "lot.dining")
    for c in range(3):
        l.por("Field", -34 + 11 * c, 12, 8, 8, 0.8, TRIGO, 0.3, "lot.wheat")
    for c in range(2):
        l.por("Field", -34 + 11 * c, 30, 8, 8, 0.8, LARANJA, 0.3, "lot.corn")
    l.por("Mill", 8, 11, 8, 8, 14, MARROM, 0.3, "lot.mill")
    for c in range(2):  # 8 bois em cada curral, 15 bastam para o salao cheio
        x = 10 + 20 * c
        l.por("Pen", x, 30, 18, 18, 0.5, TERRA, 0.3)
        l.por("Trough", x, 23, 8, 2, 1.6, MARROM, 0.8)
        for b in range(8):
            l.por("Cow", x - 6 + 4 * (b % 4), 29 + 6 * (b // 4), 2.4, 4.5, 3, BRANCO, 0.8)
    l.por("LabelPens", 20, 30, 0.2, 0.2, 0.2, TERRA, 9, "lot.pens")


def restaurante_inicial(l):
    l.por("Floor", 0, -28, 28, 24, 0.3, PEDRA, 0.3)
    paredes(l, -14, 14, -40, -16)
    mesa(l, -7, -28)
    l.por("Counter", 3, -30, 1.5, 12, 3, VERDE, 0.6)
    for x, z, cod in ((11, -36, "dough"), (11, -30.5, "oven"), (11, -25, "grinder"), (11, -19.5, "fryer"), (5.5, -19.5, "assembly")):
        l.por("Appliance", x, z, 4, 4, 4, BRANCO, 0.6, "lot." + cod)
    l.por("Field", -12, 0, 8, 8, 0.8, TRIGO, 0.3, "lot.wheat")
    l.por("Field", -12, 14, 8, 8, 0.8, LARANJA, 0.3, "lot.corn")
    l.por("Mill", 2, 0, 8, 8, 14, MARROM, 0.3, "lot.mill")
    l.por("Pen", 24, 14, 18, 18, 0.5, TERRA, 0.3, "lot.pens")
    l.por("Trough", 24, 7, 8, 2, 1.6, MARROM, 0.8)
    l.por("Cow", 24, 14, 2.4, 4.5, 3, BRANCO, 0.8)
    l.por("LabelStarter", 0, -28, 0.2, 0.2, 0.2, CREME, 9, "lot.dining1")


# chao e praca
bloco("Ground", "Map", (1000, 4, 1000), (0, -2, 0), GRAMA)
cilindro("Plaza", "Plaza", PRACA, 0.5, 0, 0.25, 0, PEDRA)
cilindro("RankingBase", "Plaza", 9, 1.5, 0, 1.25, 0, VERDE)
bloco("RankingBoard", "Plaza", (16, 12, 2), (0, 8, 0), MARROM, etiqueta="plaza.ranking")

passo = 2 * math.pi / LOTES
for i, (nome, cod, cor) in enumerate((("VehicleShop", "plaza.vehicles", LARANJA),
                                     ("DeliveryCenter", "plaza.delivery", VERDE))):
    ang = passo / 2 + i * math.pi
    bloco(nome, "Plaza", (22, 10, 12), (math.cos(ang) * 58, 5, math.sin(ang) * 58), cor, girar(ang), 1, cod)

# estradas, lotes e frigorificos
for i in range(LOTES):
    ang = i * passo
    l = Lugar(f"Lot{i + 1}", ang)
    comp = FRENTE - PRACA + 4
    meio = PRACA - 4 + comp / 2 - CENTRO
    l.por("Road", 0, meio, RUA, comp, 0.3, ASFALTO)
    l.por("RoadLine", 0, meio, 0.8, comp - 12, 0.05, CREME, 0.3)
    l.por("Parking", 0, -METADE - 22, 86, 44, 0.32, ASFALTO)
    l.por("Truck", 35, -METADE - 19, 8, 18, 9, BRANCO, 0.3, "lot.dock")
    l.por("Lot", 0, 0, LOTE, LOTE, 0.3, GRAMA2)
    l.por("MeatPlant", 0, METADE + 20, 44, 24, 14, BRANCO, 0, "lot.meat")
    l.por("MeatDoor", 0, METADE + 7.8, 12, 0.6, 9, ASFALTO)
    l.por("LotSign", -16, -METADE - 4, 6, 1, 7, MARROM, 0, f"lot.{i + 1}")
    l.recuo = 42 - METADE
    if i == 0:
        restaurante_cheio(l)
    elif i == 1:
        restaurante_inicial(l)

# cercas: entre os lotes e em volta de tudo (raio 345, como em Mapa.CERCA_FIM)
for i in range(LOTES):
    ang = (i + 0.5) * passo
    bloco("Fence", "Fences", (1.5, 7, 265), (math.cos(ang) * 212.5, 3.5, math.sin(ang) * 212.5), MARROM, girar(ang))
for i in range(36):
    ang = (i + 0.5) * math.pi / 18
    bloco("Fence", "Fences", (60.2, 7, 1.5), (math.cos(ang) * 343.7, 3.5, math.sin(ang) * 343.7), MARROM, girar(ang))

# arvores entre os lotes
for i in range(LOTES):
    for _ in range(16):
        ang = (i + 0.5) * passo + random.uniform(-0.2, 0.2)
        r = random.uniform(125, FRENTE + LOTE + 25)
        x, z, t = math.cos(ang) * r, math.sin(ang) * r, random.uniform(0.8, 1.4)
        cilindro("Trunk", "Trees", 1.2 * t, 8 * t, x, 4 * t, z, MARROM)
        bloco("Leaves", "Trees", (11 * t,) * 3, (x, 12 * t, z), COPA, ID, 0)

# montanhas: dois aneis para nao ficar buraco
for anel, (raio, qtd, larg, baixo, alto, cor) in enumerate((
        (MONTANHA, 36, 78, 40, 75, MONTE), (MONTANHA + 55, 36, 90, 80, 135, MONTE2))):
    for i in range(qtd):
        ang = (i + anel / 2) * 2 * math.pi / qtd
        alt = random.uniform(baixo, alto)
        bloco("Mountain", "Mountains", (larg, alt, 62),
              (math.cos(ang) * raio, alt / 2, math.sin(ang) * raio), cor, girar(ang))

# ------------------------------------------------------------------ arquivo do Studio
SCRIPT = """-- So da maquete: escolhe o idioma das placas e troca a velocidade para sentir as distancias.
local Players = game:GetService("Players")
local LocalizationService = game:GetService("LocalizationService")
local Strings = require(game:GetService("ReplicatedStorage"):WaitForChild("Strings"))

local player = Players.LocalPlayer
local language = if string.sub(LocalizationService.RobloxLocaleId, 1, 2) == "pt" then "pt" else "en"

local function text(code: string): string
	local entry = Strings[code]
	return if entry then entry[language] or entry.en else code
end

local function translate(object: Instance)
	if object:IsA("TextLabel") and Strings[object.Name] then
		object.Text = text(object.Name)
	end
end
for _, object in workspace:GetDescendants() do
	translate(object)
end
workspace.DescendantAdded:Connect(translate)

local speeds = { { "speed.walk", @walk }, { "speed.bike", @bike }, { "speed.car", @car } }
local current = speeds[1][2]

local function apply(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.WalkSpeed = current
end
player.CharacterAdded:Connect(apply)

local gui = Instance.new("ScreenGui")
gui.Name = "SpeedTest"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local buttons = {}
for index, speed in speeds do
	local button = Instance.new("TextButton")
	button.Size = UDim2.fromOffset(130, 48)
	button.Position = UDim2.new(0.5, (index - 2) * 140 - 65, 0, 12)
	button.Text = text(speed[1])
	button.TextScaled = true
	button.Font = Enum.Font.FredokaOne
	button.TextColor3 = Color3.fromRGB(58, 42, 32)
	button.BackgroundColor3 = Color3.fromRGB(255, 246, 229)
	button.Parent = gui
	Instance.new("UICorner").Parent = button
	buttons[index] = button
	button.Activated:Connect(function()
		current = speed[2]
		for other, item in buttons do
			item.BackgroundColor3 = if other == index
				then Color3.fromRGB(244, 166, 58)
				else Color3.fromRGB(255, 246, 229)
		end
		if player.Character then
			apply(player.Character)
		end
	end)
end
buttons[1].BackgroundColor3 = Color3.fromRGB(244, 166, 58)
"""
for k, v in VELOCIDADES.items():
    SCRIPT = SCRIPT.replace("@" + k, str(v))

n_ref = 0


def item(classe, props, filhos=""):
    global n_ref
    n_ref += 1
    return f'<Item class="{classe}" referent="RBX{n_ref}"><Properties>{props}</Properties>{filhos}</Item>\n'


def nome(t): return f'<string name="Name">{escape(t)}</string>'
def v3(n, v): return f'<Vector3 name="{n}"><X>{v[0]:.4f}</X><Y>{v[1]:.4f}</Y><Z>{v[2]:.4f}</Z></Vector3>'


def cf(p, m):
    eixos = "".join(f"<R{a}{b}>{m[a * 3 + b]:.7f}</R{a}{b}>" for a in range(3) for b in range(3))
    return f'<CoordinateFrame name="CFrame"><X>{p[0]:.4f}</X><Y>{p[1]:.4f}</Y><Z>{p[2]:.4f}</Z>{eixos}</CoordinateFrame>'


def cor3(n, c): return f'<Color3 name="{n}"><R>{c[0] / 255:.4f}</R><G>{c[1] / 255:.4f}</G><B>{c[2] / 255:.4f}</B></Color3>'


def placa(cod, alt, larg=18):
    rotulo = item("TextLabel", nome(cod) + f'<string name="Text">{escape(TEXTOS[cod][0])}</string>'
                  '<UDim2 name="Size"><XS>1</XS><XO>0</XO><YS>1</YS><YO>0</YO></UDim2>'
                  '<bool name="TextScaled">true</bool><float name="BackgroundTransparency">1</float>'
                  '<token name="Font">26</token><float name="TextStrokeTransparency">0</float>'
                  + cor3("TextColor3", (255, 255, 255)) + cor3("TextStrokeColor3", (58, 42, 32)))
    return item("BillboardGui", nome("Label") + f'<UDim2 name="Size"><XS>{larg}</XS><XO>0</XO><YS>{larg * 0.22:.2f}</YS><YO>0</YO></UDim2>'
                + v3("StudsOffsetWorldSpace", (0, alt / 2 + larg * 0.22, 0)) + '<float name="MaxDistance">260</float>', rotulo)


def xml_peca(p):
    n, _, tam, pos, m, cor, forma, etq = p
    rgb = 0xFF000000 | cor[0] << 16 | cor[1] << 8 | cor[2]
    alt = tam[0] if forma == 2 else tam[1]
    invisivel = n.startswith("Label")
    return item("Part", nome(n) + '<bool name="Anchored">true</bool>'
                + f'<bool name="CanCollide">{"false" if invisivel else "true"}</bool>'
                + f'<float name="Transparency">{1 if invisivel else 0}</float>'
                + cf(pos, m) + v3("size", tam) + f'<Color3uint8 name="Color3uint8">{rgb}</Color3uint8>'
                + f'<token name="shape">{forma}</token><token name="Material">272</token>'
                '<token name="TopSurface">0</token><token name="BottomSurface">0</token>',
                placa(etq, alt, 8 if n in MAQUINAS else 18) if etq else "")


pastas = {}
for p in pecas:
    pastas.setdefault(p[1], []).append(xml_peca(p))
corpo = "".join(item("Folder", nome(k), "".join(v)) for k, v in pastas.items())
corpo += item("SpawnLocation", nome("Spawn") + '<bool name="Anchored">true</bool><bool name="Neutral">true</bool>'
              '<int name="Duration">0</int>' + cf((0, 0.8, 28), ID) + v3("size", (12, 0.6, 12))
              + f'<Color3uint8 name="Color3uint8">{0xFF000000 | 0xF4A63A}</Color3uint8><token name="Material">272</token>')

linhas = "".join(f'\t["{k}"] = {{ en = "{en}", pt = "{pt}" }},\n' for k, (en, pt) in TEXTOS.items())
modulo = "-- Todo texto do jogo tem um codigo. Ingles e o padrao.\nreturn {\n" + linhas + "}\n"


def fonte(t): return f'<ProtectedString name="Source">{escape(t)}</ProtectedString>'


xml = ('<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" version="4">\n'
       + item("Workspace", nome("Workspace") + '<bool name="StreamingEnabled">false</bool>', corpo)
       + item("Lighting", nome("Lighting") + '<string name="TimeOfDay">16:00:00</string><float name="Brightness">2.5</float>'
              + cor3("OutdoorAmbient", (150, 140, 130)))
       + item("ReplicatedStorage", nome("ReplicatedStorage"), item("ModuleScript", nome("Strings") + fonte(modulo)))
       + item("StarterPlayer", nome("StarterPlayer"),
              item("StarterPlayerScripts", nome("StarterPlayerScripts"), item("LocalScript", nome("Mockup") + fonte(SCRIPT))))
       + "</roblox>\n")
with open(os.path.join(RAIZ, "maquete.rbxlx"), "w", encoding="utf-8", newline="\n") as f:
    f.write(xml)

# ------------------------------------------------------------------ vista de cima
T, ESC = 1600, 1600 / 980
img = Image.new("RGB", (T, T), GRAMA)
d = ImageDraw.Draw(img)
def px(x, z): return T / 2 + x * ESC, T / 2 + z * ESC
for n, _, tam, pos, m, cor, forma, _e in sorted(pecas, key=lambda p: p[3][1] + (p[2][0] if p[6] == 2 else p[2][1]) / 2):
    if n == "Ground" or n.startswith("Label"):
        continue
    if forma in (0, 2):
        r = tam[1] / 2
        d.ellipse([*px(pos[0] - r, pos[2] - r), *px(pos[0] + r, pos[2] + r)], fill=cor)
    else:
        a, b = tam[0] / 2, tam[2] / 2
        d.polygon([px(pos[0] + m[0] * sx * a + m[2] * sz * b, pos[2] + m[6] * sx * a + m[8] * sz * b)
                   for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))], fill=cor, outline=(60, 50, 45) if n != "Mountain" else None)
os.makedirs(os.path.join(RAIZ, "arte", "plantas"), exist_ok=True)
img.save(os.path.join(RAIZ, "arte", "plantas", "maquete.png"))
print(len(pecas), "blocos; lote a lote pela praca:", 2 * FRENTE, "studs =",
      {k: round(2 * FRENTE / v, 1) for k, v in VELOCIDADES.items()}, "s")
