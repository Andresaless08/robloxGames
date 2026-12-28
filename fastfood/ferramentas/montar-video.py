import subprocess, os, sys
FF = r"C:/Users/Administrador/AppData/Local/Temp/claude/s/368824426754/scratchpad/ve/Lib/site-packages/imageio_ffmpeg/binaries/ffmpeg-win-x86_64-v9.0.2.exe"
V = r"C:/Users/Administrador/Documents/00 RobloxGames maps/fastfood/arte/divulgacao/video"
LOGO = r"C:/Users/Administrador/Documents/00 RobloxGames maps/fastfood/arte/originais/logo.png"
S = r"C:/Users/Administrador/AppData/Local/Temp/claude/s/368824426754/scratchpad/seg"
os.makedirs(S, exist_ok=True)
FONT = "C\\:/Windows/Fonts/ARLRDBD.TTF"
W, H = 1080, 1920
CW = 653; CH = 1162; CY = 70  # largura do recorte 9:16 em 2192x1232

# arquivo, inicio, duracao, centro do recorte (0..1), legenda
segs = [
    ("cena-4-fachada.mp4", 0.0, 3.5, 0.50, "Seu restaurante aguenta\nquantos dias?"),
    ("cena-8-colheita.mp4", 8.5, 4.0, 0.58, "Plante e colha"),
    ("cena-5-pasto.mp4", 0.5, 3.5, 0.36, "Crie o gado"),
    ("cena-6-caminhao.mp4", 11.5, 3.5, 0.22, "Mande pro frigorífico"),
    ("cena-3-cozinha.mp4", 0.5, 4.0, 0.48, "Asse, frite e monte"),
    ("cena-2-salao.mp4", 1.0, 4.0, 0.50, "Sirva a fila inteira"),
    ("cena-7-loja-noite.mp4", 1.0, 3.5, 0.85, "Planeje a noite"),
]

def run(args):
    r = subprocess.run([FF, "-y", "-loglevel", "error"] + args, capture_output=True, text=True)
    if r.returncode:
        print(r.stderr); sys.exit(1)

arqs = []
for i, (f, ss, d, cx, txt) in enumerate(segs):
    x = int(max(0, min(2192 - CW, cx * 2192 - CW / 2)))
    linhas = txt.split("\n")
    dts = ""
    for j, ln in enumerate(linhas):
        tf = f"{S}/t{i}_{j}.txt"
        open(tf, "w", encoding="utf-8").write(ln)
        tfp = tf.replace(":", "\\:")
        dts += (f"drawtext=fontfile='{FONT}':textfile='{tfp}':fontsize=70:fontcolor=white:"
                f"borderw=7:bordercolor=black@0.85:x=(w-text_w)/2:y=h*{0.10 if 'noite' in txt else 0.70}+{j*90}:"
                f"alpha='if(lt(t,0.25),t/0.25,1)',")
    vf = (f"crop={CW}:{CH}:{x}:{CY},scale={W}:{H}:flags=lanczos,setsar=1,fps=30,{dts}"
          f"fade=t=in:st=0:d=0.2,fade=t=out:st={d-0.2}:d=0.2")
    af = f"afade=t=in:st=0:d=0.2,afade=t=out:st={d-0.25}:d=0.25,aformat=sample_rates=48000:channel_layouts=stereo"
    out = f"{S}/s{i}.mp4"
    run(["-ss", str(ss), "-t", str(d), "-i", f"{V}/{f}", "-vf", vf, "-af", af,
         "-c:v", "libx264", "-preset", "medium", "-crf", "20", "-pix_fmt", "yuv420p",
         "-c:a", "aac", "-b:a", "160k", out])
    arqs.append(out)

# cartão final com o logo
tf = f"{S}/fim.txt"
open(tf, "w", encoding="utf-8").write("Jogue agora no Roblox\nÚltimo Hambúrguer")
tfp = tf.replace(":", "\\:")
fim = f"{S}/fim.mp4"
D = 3.0
run(["-f", "lavfi", "-i", f"color=c=0x1d2b2e:s={W}x{H}:r=30:d={D}", "-loop", "1", "-t", str(D), "-i", LOGO,
     "-f", "lavfi", "-i", "anullsrc=r=48000:cl=stereo",
     "-filter_complex",
     f"[1:v]scale=900:-1,format=rgba[l];[0:v][l]overlay=(W-w)/2:(H-h)/2-150,"
     f"drawtext=fontfile='{FONT}':textfile='{tfp}':fontsize=64:fontcolor=white:borderw=5:bordercolor=black@0.8:"
     f"line_spacing=16:x=(w-text_w)/2:y=h*0.68,fade=t=in:st=0:d=0.3,fade=t=out:st={D-0.3}:d=0.3[v]",
     "-map", "[v]", "-map", "2:a", "-t", str(D), "-c:v", "libx264", "-crf", "20", "-pix_fmt", "yuv420p",
     "-c:a", "aac", "-b:a", "160k", fim])
arqs.append(fim)

lista = f"{S}/lista.txt"
open(lista, "w").write("".join(f"file '{a}'\n" for a in arqs))
final = f"{V}/video-curto-vertical.mp4"
run(["-f", "concat", "-safe", "0", "-i", lista, "-c", "copy", final])
print("ok", final)
