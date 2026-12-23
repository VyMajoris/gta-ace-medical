"""Throwaway Windows viewer for VISE when the native HUD callback is unavailable.
Double-click with LMB running. Only reads the probe's lines in the local log.
"""
import ctypes as c
from ctypes import wintypes
from pathlib import Path
import subprocess
import tkinter as tk
from tkinter import messagebox
import time

user = c.windll.user32
user.SetProcessDPIAware()
root = tk.Tk()
root.withdraw()
root.title("ACE Hit Probe / prototype")
game = subprocess.check_output([
    "powershell.exe", "-NoProfile", "-Command",
    "[Console]::OutputEncoding=[Text.Encoding]::UTF8; Get-Process larp,larp-znver5 -ErrorAction SilentlyContinue | "
    "Where-Object MainWindowHandle | Select-Object -First 1 | ForEach-Object { $_.MainWindowHandle; $_.Path }; exit 0"
], creationflags=subprocess.CREATE_NO_WINDOW).decode("utf-8-sig").splitlines()
if len(game) != 2 or not Path(game[1]).with_name("vise.log").exists():
    messagebox.showinfo("ACE Hit Probe", "Start LMB with VISE and load story mode first.")
    raise SystemExit
hwnd = int(game[0])
stream = Path(game[1]).with_name("vise.log").open(encoding="utf-8",errors="replace")
root.overrideredirect(True)
root.attributes("-topmost", True, "-alpha", .91)
root.configure(bg="#61e5ce")
panel = tk.Frame(root,bg="#10212b",padx=13,pady=8)
panel.pack(padx=(3,0))
def label(color, size):
    item = tk.Label(panel,anchor="w",justify="left",width=50,fg=color,bg="#10212b",font=("Consolas",size))
    item.pack(fill="x")
    return item
title = label("#70ead7",11)
body = label("#f4f8fb",10)
hint = label("#70ead7",10)
hint.config(text="F7 Next case    F8 Mark    F9 Hide / show")
root.update_idletasks()
window = user.GetParent(root.winfo_id())
# No activation, tool window, layered, click-through.
user.SetWindowLongW(window,-20,user.GetWindowLongW(window,-20) | 0x080800A0)
visible, builtin, active = True, False, False
history, last, epoch, pending = [], 0, None, ""
def value(raw, scale=1, digits=1):
    return "?" if raw=="?" else f"{float(raw)*scale:.{digits}f}"

def movement(fields, occupied):
    if fields[18:19] != ["P2"] or len(fields)<31:
        return [], ""
    bits,cue,dt,old,speed,decel,body_hp,db,vz,height,drop,fast = fields[19:31]
    if occupied:
        info = [
            f"Speed {value(speed,3.6)} km/h   Decel {value(decel)} m/s²",
            f"Body {value(body_hp,1,4)}   Change {value(db,1,4)}   Contact {bits[0]}"
        ]
    else:
        info = [
            f"Vertical {value(vz)} m/s   Above ground {value(height)} m",
            f"Drop {value(drop)} m   Fastest vertical {value(fast)} m/s"
        ]
    info.append(f"Air {bits[2]}   Ragdoll {bits[3]}   Land {bits[4]}   Ped contact {bits[1]}")
    if cue=="-":
        return info, ""
    if occupied:
        return info, f"{cue} {value(old,3.6,0)}>{value(speed,3.6,0)} km/h"
    return info, f"{cue}  {value(drop)} m"
def consume(line):
    global visible, builtin, active, history, last, epoch
    if "ACE-START " in line:
        visible, builtin, active = True, False, True
        history, epoch = [], None
    elif "ACE-STOP" in line:
        active = False
    elif "ACE-HUD " in line:
        builtin = True
    elif "ACE-SHOW" in line or "ACE-HIDE" in line:
        visible = "ACE-SHOW" in line
    elif "ACE-GAP " in line:
        title.config(text="ACE   /   Waiting for a fresh sample")
        body.config(text="")
    elif "ACE1 " in line:
        fields = line.split("ACE1 ",1)[1].split()
        if len(fields) < 17:
            return
        ms,frame,series,mark,case,event,hp,dh,a,da,bone,state,flags,actor,age,dt,tag = fields[:17]
        guess = fields[17].split("/")[0] if len(fields)>17 else "unknown"
        if epoch != series:
            history, epoch = [], series
        info, cue = movement(fields,flags[4]=="1")
        if event in ("loss","gain","mixed","armor","refill") or tag=="mark" or cue:
            detail = cue or f"{event}  A {float(da):+5.1f} {guess}? {state}"
            if tag=="mark":
                detail = f"#{mark} "+detail
            history = [f"{int(ms)/1000:6.1f}s HP {dh:>4} {detail}"[:50]] + history[:2]
        last = time.monotonic()
        name = "ACE 2" if info else "ACE"
        title.config(text=f"{name}  /  {case.upper()}    #{mark}     {int(ms)/1000:.1f}s")
        labels = ["ped","car","melee","fall","in car"]
        cues = [s+("?" if v=="?" else "") for s,v in zip(labels,flags) if v!="0"]
        body.config(text="\n".join([
            f"Health {hp}   Armor {float(a):.1f}   Source {actor}",
            f"Bone {bone}   Candidate {guess}?",
            "Flags   "+(", ".join(cues) or "none"),
            *info,
            *(history or ["Waiting for a change"])
        ]))
def update():
    global pending
    if not user.IsWindow(hwnd):
        root.destroy()
        return
    data = (pending + stream.read()).split("\n")
    pending = data.pop()
    for line in data:
        if "ACE" in line:
            consume(line)
    if builtin or (not active and not pending and time.monotonic()-last>1):
        root.destroy()
        return
    if active and visible and user.GetForegroundWindow() == hwnd:
        rect = wintypes.RECT()
        user.GetWindowRect(hwnd,c.byref(rect))
        if time.monotonic()-last > 9:
            title.config(text="ACE   /   Paused or waiting for game ticks")
        if not root.winfo_ismapped():
            root.geometry(f"+{max(rect.left+32,0)}+{max(rect.top+80,0)}")
            root.deiconify()
        user.SetWindowPos(window,-1,rect.left+32,rect.top+80,0,0,0x0013)
    elif root.winfo_ismapped():
        root.withdraw()
    root.after(150, update)
root.after(1,update)
root.mainloop()
