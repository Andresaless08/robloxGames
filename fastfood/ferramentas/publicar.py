"""Aperta Alt+P ("Publicar no Roblox") na janela do Roblox Studio com este jogo.

    python ferramentas/publicar.py --ver     só traz a janela para a frente, sem apertar
    python ferramentas/publicar.py           publica
    ... --foto ARQUIVO.png                   grava uma imagem da janela no fim

Só aperta se o Studio deste jogo estiver mesmo na frente; senão, desiste.
O Studio precisa estar aberto, parado (sem Play), e o Windows desbloqueado.
"""

import ctypes
import os
import sys
import time
from ctypes import wintypes

PROGRAMA = "robloxstudiobeta.exe"
NO_TITULO = ("Hambúrguer", "Roblox Studio")
ALT, TECLA_P, SOLTAR, RESTAURAR = 0x12, 0x50, 0x0002, 9

user32 = ctypes.WinDLL("user32", use_last_error=True)
kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
user32.GetForegroundWindow.restype = wintypes.HWND
kernel32.OpenProcess.restype = wintypes.HANDLE
kernel32.CloseHandle.argtypes = [wintypes.HANDLE]
kernel32.QueryFullProcessImageNameW.argtypes = [
    wintypes.HANDLE, wintypes.DWORD, wintypes.LPWSTR, ctypes.POINTER(wintypes.DWORD)
]


def programa_da_janela(janela):
    pid = wintypes.DWORD()
    user32.GetWindowThreadProcessId(janela, ctypes.byref(pid))
    processo = kernel32.OpenProcess(0x1000, False, pid.value)  # só consultar
    if not processo:
        return ""
    try:
        texto = ctypes.create_unicode_buffer(1024)
        tamanho = wintypes.DWORD(len(texto))
        if not kernel32.QueryFullProcessImageNameW(processo, 0, texto, ctypes.byref(tamanho)):
            return ""
        return os.path.basename(texto.value).lower()
    finally:
        kernel32.CloseHandle(processo)


def titulo(janela):
    texto = ctypes.create_unicode_buffer(512)
    user32.GetWindowTextW(janela, texto, len(texto))
    return texto.value


def janelas_do_jogo():
    achadas = []

    @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def olhar(janela, _):
        if user32.IsWindowVisible(janela) and all(p in titulo(janela) for p in NO_TITULO):
            if programa_da_janela(janela) == PROGRAMA:
                achadas.append(janela)
        return True

    user32.EnumWindows(olhar, 0)
    return achadas


def na_frente(janela):
    return user32.GetForegroundWindow() == janela


def trazer(janela):
    if user32.IsIconic(janela):
        user32.ShowWindow(janela, RESTAURAR)
    # o Windows só deixa trocar de janela quem está "junto" da que está na frente
    meu = kernel32.GetCurrentThreadId()
    da_frente = user32.GetWindowThreadProcessId(user32.GetForegroundWindow(), None)
    user32.AttachThreadInput(meu, da_frente, True)
    user32.BringWindowToTop(janela)
    user32.SetForegroundWindow(janela)
    user32.AttachThreadInput(meu, da_frente, False)
    if not na_frente(janela):
        user32.keybd_event(ALT, 0, 0, 0)
        user32.SetForegroundWindow(janela)
        user32.keybd_event(ALT, 0, SOLTAR, 0)
    time.sleep(1.5)
    return na_frente(janela)


def fotografar(janela, arquivo):
    from PIL import ImageGrab

    canto = wintypes.RECT()
    user32.GetWindowRect(janela, ctypes.byref(canto))
    ImageGrab.grab(bbox=(canto.left, canto.top, canto.right, canto.bottom), all_screens=True).save(arquivo)


def main():
    args = sys.argv[1:]
    so_ver = "--ver" in args
    foto = args[args.index("--foto") + 1] if "--foto" in args else None
    user32.SetProcessDPIAware()

    achadas = janelas_do_jogo()
    if len(achadas) != 1:
        sys.exit(f"Esperava uma janela do Studio com o jogo, achei {len(achadas)}. Nada foi apertado.")
    janela = achadas[0]
    if not trazer(janela):
        sys.exit("Não consegui pôr o Studio na frente. Nada foi apertado.")

    if not so_ver:
        for tecla, modo in ((ALT, 0), (TECLA_P, 0), (TECLA_P, SOLTAR), (ALT, SOLTAR)):
            user32.keybd_event(tecla, 0, modo, 0)
            time.sleep(0.05)
        time.sleep(10)

    if foto:
        fotografar(janela, foto)
    print("Janela na frente, sem apertar." if so_ver else "Alt+P enviado. Confira se publicou.")


if __name__ == "__main__":
    main()
