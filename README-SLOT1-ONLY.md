# DonutSMP Slot 1 Seller

A dedicated copy of the Hotbar Seller that repeats hotbar slot 1 only.

Each cycle uses the original timing and sends exactly:

1. Top-row `1`
2. `T`
3. `Ctrl+V`
4. `Enter`

After the original 1750 ms server wait, it begins the same sequence again.

## Run it

1. Keep all included files together in the same folder.
2. Double-click **`Run Slot 1 Seller.bat`**.
3. In the window, click **Set Toggle Key**, then press Fn+U or another key.
4. Copy a DonutSMP command such as `/ah sell 50000` to the clipboard.
5. Focus Minecraft and press the saved toggle key to start or stop.

Minecraft hotbar slot 1 must be assigned to the default top-row `1` key.

The toggle key is stored separately in `DonutSMP_Slot1_AH_Seller.ini`, so this
copy does not change the settings used by the full Hotbar Seller.

## Safety behavior

- Sends keyboard input only while Minecraft is active.
- Supports Java Edition and Bedrock Edition.
- Never changes or clears the clipboard.
- Never clicks or moves the mouse.
- Pauses if Minecraft loses focus.
- Prevents the full and slot-1-only sellers from running simultaneously.
