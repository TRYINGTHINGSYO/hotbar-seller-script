# Hotbar Seller Script

Use only on servers that permit automation. Review the [AutoHotkey source](DonutSMP_Hotbar_AH_Seller.ahk) before running the bundled launcher.

A portable AutoHotkey v2 macro that repeatedly sells a selectable range of Minecraft hotbar slots using a command already copied to the clipboard.

## Run it

1. Download or clone the entire repository.
2. Double-click **`Run Hotbar Seller.bat`**. Do not open `AutoHotkey64.exe` by itself.
3. In the window, click **Set Toggle Key**, then press Fn+U or another key you want to use.
4. Choose the hotbar range to sell. Select **Slot 1 only** for just slot 1, or choose a range such as **Slots 1 through 5**.
5. Copy a DonutSMP command such as `/ah sell 50000` to the clipboard.
6. Focus Minecraft and press your saved toggle key to start.
7. Press the same key again to stop. The next start begins at hotbar slot 1.

Minecraft's nine hotbar keybinds must be set to the default top-row number keys `1` through `9`.

The selected key and hotbar range are saved locally in `DonutSMP_Hotbar_AH_Seller.ini`. The file is created automatically and is not committed to Git.

## Fn+U keyboards

Most keyboards process Fn in firmware. When **Set Toggle Key** is waiting, press Fn+U:

- If Windows receives a distinct function, media, virtual, or scan-code key, the macro saves and uses it.
- If Windows receives only an ordinary `U`, the macro rejects it because that would also bind U by itself.
- If Fn+U cannot be distinguished, use your keyboard manufacturer's utility to remap the combination to an unused key such as F13, then capture it again.

## Behavior

For each slot in the range selected in the UI, the macro sends the slot number, waits, sends `T`, waits, pastes with Ctrl+V, waits, and presses Enter. It returns to slot 1 after the last selected slot and continues until stopped.

The shared build uses layout-independent virtual-key/scan-code pairs and holds each hotbar key long enough for different PCs to register it. Its safe default waits 3000 ms after Enter before selecting the next slot and selling again.

- Sends keyboard input only while Minecraft is active.
- Supports Java Edition (`javaw.exe`) and Bedrock Edition (`Minecraft.Windows.exe`).
- Never changes or clears the clipboard.
- Never clicks or moves the mouse.
- Pauses if Minecraft loses focus.
- Prevents duplicate selling loops.
- Blocks duplicate copies even when they are launched from different extracted folders.
- Shows Ready, Running, Paused, and Stopped status in its window.

Timing values are clearly labeled near the top of `DonutSMP_Hotbar_AH_Seller.ahk`.

## Included runtime

AutoHotkey v2.0.26 32-bit and 64-bit runtimes are bundled so the project runs without a separate installation. AutoHotkey is third-party software distributed under its own license; see `AUTOHOTKEY-LICENSE.txt`.

## Contributing

Describe the keyboard layout, selected slots and expected pause or resume behavior. Test with a harmless clipboard string in a local text editor before using a server command. Submit script changes separately from third-party runtime files.
