# Field care · desktop playtest

Can you find both wounds, treat one and explain the result? This [medical screen experiment](https://github.com/VyMajoris/gta-ace-medical/issues/11) is disposable. Download [the HTML file](medical-screen-prototype.html) with GitHub’s **Download raw file** button and open it in a desktop browser. It runs offline without a game, dependencies or save writes. Reloading or resetting discards the trial.

**A, the body map, is the selected layout.** Use **← / →** or the floating bar to compare it with B, which ranks regions by bleeding, and C, which walks through location, treatment and review. The same patient carries across layouts. To link directly to a layout, serve this directory with `python -m http.server 8764 --bind 127.0.0.1` and open `http://127.0.0.1:8764/medical-screen-prototype.html?variant=A`. Replace A with B or C as needed.

## First pass

Start with **Arm + leg**. Leave **State** closed. Find the two injuries and try dressing a healthy region. Start a field dressing on the left arm and cancel it. Then finish it. What is still bleeding? What did you spend? Can you find the answer in the history? Eat once and watch both health and wounds. Report where you hesitated, which layout you preferred and what you would borrow from another.

The clock starts paused for comparison. Treatment and eating start it. Use **P** to pause. **+10s** and **+60s** advance active time, including bleeding. Opening history keeps the clock running. Hiding the browser tab pauses this demo. **Reset** restores the selected case. **State** shows a diagnostic snapshot, including hidden timers.

| Action | Keyboard | Standard gamepad proposal |
| --- | --- | --- |
| Open / close | M | Shortcut pending live trial |
| Region | W / S | D-pad left / right |
| Category | Q / E | LB / RB |
| Item | ↑ / ↓ | D-pad up / down |
| Select or use | Enter | A |
| Cancel, back or reopen | Esc | B |
| Full history | H | Y |
| Pause simulation | P | X |

With a mouse, select a region and item, then click the action button. Warnings start on **Back without using**. Use ↑ or D-pad up to select **Confirm use**, then Enter or A to accept. Esc or B backs out. Press **I** mid-action to simulate an interrupt without adding a new wound. Browser gamepad input needs a supported standard mapping and may require localhost and a button press. The demo uses fixed bindings. Rebinding belongs to the game integration.

## Second pass · expected results

- **Arm + leg** starts at 160 HP. With no time spent elsewhere, a 12-second field dressing costs 15 HP from bleeding, leaving 145 HP, three field dressings and the right leg still bleeding at about 0.42 HP/s. A cancelled action returns its reservation. Time already spent still counts.
- **Two arm wounds** groups two large velocity wounds. Elastic leaves half a unit open. Hemostatic covers the rest. The reusable surgical kit can now secure the group. The leg is independent.
- **Mixed arm wounds** lets one elastic dressing cover the velocity wound and one third of a laceration. Check the preview, remaining coverage and reopening risk.
- **Delayed medication** starts with a tourniquet on the left arm. Try morphine there. Confirm, complete and attempt a repeat. Back out and check stock. Remove the tourniquet under Procedures. Compare the change in pain after 30 seconds with a fresh run using epinephrine on an unrestricted limb. Check abilities, pain and bleeding separately.

## Evidence and limits

The design borrows [live menu updates](https://github.com/acemod/ACE3/blob/2326e9426b7680e575708d8cb301c5518130e000/addons/medical_gui/functions/fnc_menuPFH.sqf), [body feedback](https://github.com/acemod/ACE3/blob/2326e9426b7680e575708d8cb301c5518130e000/addons/medical_gui/functions/fnc_updateBodyImage.sqf) and [history](https://github.com/acemod/ACE3/blob/2326e9426b7680e575708d8cb301c5518130e000/addons/medical_gui/functions/fnc_updateLogList.sqf) from ACE3. The screen and diagram are original. The project decisions govern [shared HP](https://github.com/VyMajoris/gta-ace-medical/issues/8#issuecomment-8000104915), [treatment](https://github.com/VyMajoris/gta-ace-medical/issues/9#issuecomment-8000743610) and [pain and medication](https://github.com/VyMajoris/gta-ace-medical/issues/10#issuecomment-8004792704).

The injuries, starting pain, clock controls and 220 HP ceiling are fixtures. **Eat** replays the two gains in [one observed food trial](https://github.com/VyMajoris/gta-ace-medical/issues/6#issuecomment-7997565883), +32 and +50 HP 5.032 seconds apart, clipped at the fixture ceiling. Reopening is randomized. The demo models grouped wounds for these cases only. It omits passive regeneration, hit detection, individual wound persistence, control overrides and saves. Actual input capture, controller behavior, game timing and safe focus restoration require live LMB testing.
