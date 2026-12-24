# Troubleshooting

Issues we ran into, newest group first, so the next person or agent does not debug them again. Add an entry in the same change that fixes an issue that took real debugging, including one fixed by a workaround or left open.

Each entry has a short title, the date, and a status (Fixed, Workaround, Open, Harmless, or Avoid), then the symptom with the exact error text, the cause, and the fix.

## Decky Loader needs a restart, and CSS Loader changes nothing (2026-12-24, Fixed)

- **Symptom.** On the host, Decky Loader v4.0.1-pre1 showed up only after `plugin_loader` was restarted. CSS Loader 2.1.3 showed its themes as enabled, and nothing changed. Both worked on the owner's Steam Deck.
- **Cause.** Another program had port 8080, where both reach Steam: a SearXNG container, `odysseus-searxng-1`.
  - Decky got a web page in place of Steam's answer: `/json did not return 200`. That error ends its waiting for good, in `loader_reinjector`.
  - CSS Loader asks `127.0.0.1:8080` only, so it logged `/json/version returned 404` every 3 seconds.
- **Fix.** Free port 8080, by stopping that container or giving it another port. The owner confirmed that both load. Neither tool can use another port.
- **Next time.** See who has the port with `ss -ltnp | grep 8080` and `docker ps`. It has nothing to do with this repo's session: it also happened in Big Picture on the desktop.

## The login screen does not come back after a session fails (2026-12-24, Fixed)

- **Symptom.** The Steam session showed why it could not start, and pressing a key seemed to do nothing. The message stayed on the screen.
- **Cause.** The key worked, and the session ended with code 1. Plasma Login Manager 6.8.4 passes that code on in `HelperApp::sessionFinished`, and `Display::slotHelperFinished` reads 1 as `HELPER_AUTH_ERROR`, a wrong password. It then waits for a login screen that is not there any more.
- **Fix.** `gamescope-session` always ends with 0. What went wrong is in its log. The owner saw the login screen come back on the host.
- **Next time.** Any session script for this login manager must not end with 1. `Ctrl+Alt+F3` gives a text login when it is stuck.

## The reason a session cannot start stays invisible (2026-12-24, Fixed)

- **Symptom.** With a wrong setting, the Steam session showed a blank screen in place of its message. The owner restarted the computer.
- **Cause.** Plasma Login Manager 6.8.4 puts the screen in graphics mode just before it starts a session, "to prevent flickering", in `jumpToVt` of `VirtualTerminal.cpp`. The kernel draws no text in that mode.
- **Fix.** `gamescope-session` switches the screen back to text mode before it writes, through Python, which Steam needs already.
- **How it was tried.** In a small virtual machine that hands over the screen as the login manager does: no pixel lit before, and the whole message after. A key and the 30 seconds both ended it there. The owner then saw the message on the host.

## The Gamescope session no longer logs in (2026-12-24, Fixed)

- **Symptom.** On the owner's Arch host with an RX 9070 XT, the Steam (Gamescope) session failed from the login screen. The desktop still worked. Run from a text console, `gamescope-session` showed why:
  - `vkCreateInstance failed (VkResult: -9)`
  - `Assertion 'instance' failed`, then `Aborted (core dumped)`
- **Cause.** Vulkan found no working driver, because Mesa and `vulkan-radeon` were held at 26.2.7 while the rest of Arch moved on.
  - The likely break is `libdisplay-info` 0.4, which renamed its library file. Arch rebuilt Mesa 26.3.2-2 for it, but the held 26.2.7 still wanted the old name.
  - This part was worked out from package versions and dates. The `ldd` output that would prove it was not seen.
- **Fix.** Take every `mesa` and `vulkan` package, with the `lib32-` ones, out of `IgnorePkg` in `/etc/pacman.conf`, run `sudo pacman -Syu`, and reboot. The owner confirmed that the session works again.
- **Why Mesa was held.** 26.3.1 broke 3D acceleration in virt-manager, [Mesa bug 16934](https://gitlab.freedesktop.org/mesa/mesa/-/work_items/16934). Arch has worked around it since 26.3.1-2, and the owner confirmed that virt-manager works after the update.
- **Next time.** Check for a missing library first: `ldd /usr/lib/libvulkan_radeon.so | grep 'not found'`. Then check that `vulkaninfo --summary` lists the GPU.
