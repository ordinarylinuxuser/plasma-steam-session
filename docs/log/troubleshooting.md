# Troubleshooting

Issues we ran into, newest group first, so the next person or agent does not debug them again. Add an entry in the same change that fixes an issue that took real debugging, including one fixed by a workaround or left open.

Each entry has a short title, the date, and a status (Fixed, Workaround, Open, Harmless, or Avoid), then the symptom with the exact error text, the cause, and the fix.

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
