# client/ui

Shared UI building blocks used by the controllers (buttons, panels, colour and font
tokens). Screens themselves belong to their controller in `controllers/<Name>/`.

Rules carried over from Anime Nexus:

- Every ScreenGui sets `IgnoreGuiInset = true` and adds the inset itself, so layout maths has
  one coordinate space on phones and PCs.
- Full-screen overlays use `ScreenInsets = None`, or edge effects sit on the notch on phones.
- Touch targets are sized for thumbs; check on a real phone, not only the Studio emulator.
