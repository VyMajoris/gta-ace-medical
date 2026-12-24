"""Nonblocking companion window. Only the single V2 observer writes records."""
import time
import tkinter as tk
from tkinter import messagebox

from records import earlier_records, recovery_target

BG, CARD, LINE = "#0c151c", "#162731", "#31505d"
INK, MUTED, MINT, WARN = "#f2f7f6", "#acc1ca", "#62e5c2", "#ffca73"


def caption(kit):
    return f"Jason   {kit['jason']}      /      Lucia   {kit['lucia']}"


class RecoveryPanel:
    def __init__(self):
        self.root = self.current = self.pending = None
        self.player = None
        self.until = 0

    def cancel(self):
        if self.root:
            self.root.destroy()
        self.__init__()

    def error(self, reason):
        self.cancel()
        messagebox.showerror("Field Care  /  V2", f"{reason}\n\nThe observer has stopped. No kit was activated.")

    def take(self):
        choice, self.pending = self.pending, None
        return choice

    def submit(self, value):
        self.pending = self.current, self.player, value
        self.root.withdraw()

    def wait(self, seconds):
        end = time.monotonic() + seconds
        while self.root and time.monotonic() < end:
            self.root.update()
            if self.pending:
                return
            time.sleep(.02)
        time.sleep(max(0, end - time.monotonic()))

    def sync(self, db, dates, choice, applied):
        target = recovery_target(db)
        if choice and applied and choice[2] != "defer":
            self.current = None
            self.until = time.monotonic() + 3
            self.clear()
            self.status.configure(text="ACTIVE", fg=MINT)
            self.text("Record saved", 20, MINT, True)
            self.text(caption(db["live"]), 13)
            self.root.protocol("WM_DELETE_WINDOW", self.cancel)
            self.root.bind("<Escape>", lambda e: self.cancel())
            self.root.deiconify()
            return
        if self.until and not target and time.monotonic() < self.until and db["status"] == "matched":
            return
        if not target:
            self.cancel()
            return
        if self.current is target and db["player"] == self.player:
            return
        self.cancel()
        self.current, self.player = target, db["player"]
        self.sources = earlier_records(db, target)
        self.index = 0
        self.root = tk.Tk()
        self.root.title("Field Care  /  Medical record recovery")
        self.root.configure(bg=BG)
        self.root.resizable(False, False)
        self.root.protocol("WM_DELETE_WINDOW", lambda: self.submit("defer"))
        self.root.bind("<Escape>", lambda e: self.submit("defer"))
        header = tk.Frame(self.root, bg=CARD, padx=26, pady=16)
        header.pack(fill="x")
        tk.Label(header, text="+   FIELD CARE    /    SIM", bg=CARD, fg=MINT,
                 font=("Segoe UI", 13, "bold")).pack(side="left")
        self.status = tk.Label(header, text="ON HOLD", bg=CARD, fg=WARN, font=("Segoe UI", 10, "bold"))
        self.status.pack(side="right")
        self.body = tk.Frame(self.root, bg=BG, padx=26, pady=20)
        self.body.pack(fill="both", expand=True)
        col = target["slot"]
        self.target = f"{self.player.title()}    /    {col}   {target['atRead']['version']}    /    {dates[col]}"
        self.menu()
        self.root.update_idletasks()
        x = max(0, (self.root.winfo_screenwidth() - self.root.winfo_reqwidth()) // 2)
        y = max(0, (self.root.winfo_screenheight() - self.root.winfo_reqheight()) // 2)
        self.root.geometry(f"+{x}+{y}")

    def clear(self):
        for child in self.body.winfo_children():
            child.destroy()

    def text(self, value, size=11, color=INK, bold=False, card=False):
        tk.Label(self.body, text=value, anchor="w", justify="left", fg=color,
                 bg=CARD if card else BG, padx=14 if card else 0, pady=10 if card else 0,
                 wraplength=self.root.winfo_fpixels("340p"),
                 font=("Segoe UI", size, "bold" if bold else "normal")).pack(fill="x", pady=(0, 10))

    def button(self, label, command, primary=False):
        b = tk.Button(self.body, text=label, command=command, font=("Segoe UI", 11, "bold"),
                      width=46, bg=MINT if primary else CARD, fg=BG if primary else INK,
                      relief="flat", activebackground=LINE, activeforeground=INK, cursor="hand2",
                      highlightcolor=MINT, bd=1, pady=7, takefocus=True)
        b.pack(fill="x", pady=3)
        b.bind("<Return>", lambda e: b.invoke())
        return b

    def select(self, delta):
        self.index = (self.index + delta) % len(self.sources)
        self.menu()

    def menu(self):
        self.clear()
        self.text("Medical record recovery", 19, INK, True)
        self.text(self.target, 11, MINT, True)
        self.text("No medical record matches this revision. The simulation is paused. GTA saves are unchanged.", color=MUTED)
        if self.sources:
            source = self.sources[self.index]
            self.text(f"Earlier record    {source['slot']}   {source['version']}\n{caption(source['kit'])}",
                      12, INK, True, True)
            if len(self.sources) > 1:
                self.button(f"Next earlier record    {self.index+1} / {len(self.sources)}", lambda: self.select(1))
            self.button("Review earlier record", lambda: self.review(source), True)
        else:
            self.text("No earlier records for this save.", 11, INK, False, True)
        self.button("Start a new record", lambda: self.review(None), not self.sources)
        self.button("Continue without medical simulation", lambda: self.submit("defer")).focus_set()

    def review(self, source):
        self.clear()
        self.text("Restore earlier record?" if source else "Start a new record?", 19, INK, True)
        self.text(self.target, 11, MINT, True)
        if source:
            label = f"Copy from {source['slot']}   {source['version']}\n{caption(source['kit'])}"
            choice = source["revision"]
        else:
            label = "New simulation    /    Starting tokens\nJason   4      /      Lucia   4"
            choice = "initialize"
        self.text(label, 12, WARN, True, True)
        self.text("These counts will be saved for both characters on this revision. Earlier records will remain available.", color=MUTED)
        self.button("Confirm restore" if source else "Confirm new record", lambda: self.submit(choice), True)
        self.button("Back", self.menu).focus_set()
