#Requires AutoHotkey v2.0+
#SingleInstance Force
InstallKeybdHook

; #SingleInstance only identifies one script path. A named Windows mutex also
; blocks copies launched from different extracted/download folders.
MacroMutexHandle := DllCall(
    "CreateMutexW", "Ptr", 0, "Int", false,
    "Str", "Local\DonutSMP_Hotbar_Seller_7C2051BB", "Ptr"
)
if !MacroMutexHandle || A_LastError = 183 {
    if MacroMutexHandle
        DllCall("CloseHandle", "Ptr", MacroMutexHandle)
    MsgBox "Another Hotbar Seller copy is already running.`n`nClose its window before starting this copy.",
        "DonutSMP Hotbar Seller", 48
    ExitApp
}

; DonutSMP hotbar Auction House seller
; -------------------------------------
; Copy a command such as /ah sell 50000 before starting this script.
; The script only pastes the clipboard; it never reads, replaces, or clears it.

; ======================== EDITABLE TIMING ========================
DelayAfterSlotSelection := 400   ; After pressing 1-9
DelayAfterOpeningChat   := 650   ; After pressing T
DelayAfterPaste         := 300   ; After pressing Ctrl+V
DelayAfterEnter         := 3000  ; Server processing time (keep this longest)

; Give Minecraft a real key-down/key-up interval so hotbar changes register.
DelayBetweenKeyEvents := 30
KeyPressDuration      := 75
SetKeyDelay DelayBetweenKeyEvents, KeyPressDuration

; How often to check whether Minecraft is active after it loses focus.
MinecraftFocusCheckDelay := 100

; ======================== FN+U KEY BINDING =======================
; Most keyboards handle Fn in firmware, so AutoHotkey normally cannot bind
; "Fn & u" directly. Put the ACTUAL key produced by Fn+U between the quotes.
;
; Examples:
;   ToggleHotkey := "F13"       ; Fn+U produces F13
;   ToggleHotkey := "Volume_Up" ; Fn+U produces Volume Up
;   ToggleHotkey := "SC06D"     ; Key History reports scan code 06D
;   ToggleHotkey := "vkB7sc06D" ; Use both codes if needed
;
; IMPORTANT: Do not set this to "u", "U", "*u", or "SC016". Those choices
; would also let the U key by itself toggle the macro.
SettingsFile := A_ScriptDir "\DonutSMP_Hotbar_AH_Seller.ini"
ToggleHotkey := IniRead(SettingsFile, "Settings", "ToggleHotkey", "F13")
if RegExMatch(ToggleHotkey, "i)^(u|\*u|SC016)$")
    ToggleHotkey := "F13"

SlotsToSell := IniRead(SettingsFile, "Settings", "SlotsToSell", "9")
if !RegExMatch(SlotsToSell, "^[1-9]$")
    SlotsToSell := 9
else
    SlotsToSell += 0

SlotRangeOptions := []
Loop 9
    SlotRangeOptions.Push(A_Index = 1 ? "Slot 1 only" : "Slots 1 through " A_Index)

; ======================= INTERNAL STATE ==========================
MacroRunning := false
CurrentSlot := 1
SequenceStep := 1
ChatMayBeOpen := false
LastUiStatus := ""
CapturedHotkey := ""

; Physical top-row 1-9 keys. Supplying both virtual-key and scan-code values
; avoids keyboard-layout and hardware differences between users.
HotbarKeyCodes := [
    "vk31sc002", "vk32sc003", "vk33sc004",
    "vk34sc005", "vk35sc006", "vk36sc007",
    "vk37sc008", "vk38sc009", "vk39sc00A"
]

try {
    Hotkey ToggleHotkey, ToggleMacro, "On"
} catch as ErrorObject {
    MsgBox "The Fn+U toggle value is not valid:`n`n"
        . ToggleHotkey
        . "`n`nCheck the Fn+U setup instructions and edit ToggleHotkey near the top of the script.",
        "DonutSMP macro - invalid toggle key", 16
    ExitApp
}

; =========================== STATUS UI ===========================
StatusGui := Gui("+AlwaysOnTop -Resize", "DonutSMP Hotbar Seller")
StatusGui.BackColor := "202020"
StatusGui.SetFont("s15 Bold cF4C542", "Segoe UI")
StatusGui.AddText("xm ym w430 Center", "DonutSMP Hotbar Seller")

StatusGui.SetFont("s12 Bold c4FC3F7", "Segoe UI")
StatusLabel := StatusGui.AddText("xm y+18 w430 Center", "READY")

StatusGui.SetFont("s10 Norm cFFFFFF", "Segoe UI")
StatusDetail := StatusGui.AddText("xm y+8 w430 Center", "Focus Minecraft, then press " ToggleHotkey " to start.")
ToggleKeyLabel := StatusGui.AddText("xm y+16 w430 Center", "Saved toggle input: " ToggleHotkey)

StatusGui.SetFont("s9 Norm cC8C8C8", "Segoe UI")
StatusGui.AddText("xm y+8 w430 Center", "The command must already be copied to your clipboard.")
StatusGui.AddText("xm y+2 w430 Center", "Minecraft hotbar keybinds must be the default keys 1 through 9.")
StatusGui.AddText("xm y+2 w430 Center", "Safe server delay: " DelayAfterEnter " ms between sell commands.")
StatusGui.AddText("xm y+2 w430 Center", "Closing this window exits the macro.")

StatusGui.SetFont("s10 Norm cFFFFFF", "Segoe UI")
StatusGui.AddText("xm y+18 w205 Right", "Hotbar range to sell:")
StatusGui.SetFont("s10 Norm c000000", "Segoe UI")
SlotRangeList := StatusGui.AddDropDownList("x+10 yp-3 w205 Choose" SlotsToSell, SlotRangeOptions)
SlotRangeList.OnEvent("Change", SaveSlotRange)

StatusGui.SetFont("s9 Norm c000000", "Segoe UI")
SetKeyButton := StatusGui.AddButton("xm y+18 w205 h30", "Set Toggle Key")
ExitButton := StatusGui.AddButton("x+20 yp w205 h30", "Stop and Exit")
SetKeyButton.OnEvent("Click", CaptureToggleKey)
ExitButton.OnEvent("Click", ExitMacro)
StatusGui.OnEvent("Close", ExitMacro)
StatusGui.OnEvent("Escape", ExitMacro)
OnExit CleanupBeforeExit

StatusGui.Show("AutoSize Center")
SetUiStatus("READY", "Focus Minecraft, then press " ToggleHotkey " to start.", "4FC3F7")

ToggleMacro(*) {
    global MacroRunning, CurrentSlot, SequenceStep, ChatMayBeOpen
    global ToggleHotkey, SlotsToSell, SlotRangeList

    ; The toggle only acts while Minecraft is the active window.
    if !IsMinecraftActive() {
        SetUiStatus("WAITING FOR MINECRAFT", "Click Minecraft, then press " ToggleHotkey ".", "F4C542")
        return
    }

    if MacroRunning {
        StopMacro()
        return
    }

    ; Every new run begins at slot 1.
    CurrentSlot := 1
    SequenceStep := 1
    ChatMayBeOpen := false
    MacroRunning := true
    SlotRangeList.Enabled := false
    SetUiStatus("RUNNING", "Selling hotbar slot 1 of " SlotsToSell ".", "5DDF72")
    SetTimer SellNextStep, -1
}

StopMacro(UpdateUi := true) {
    global MacroRunning, CurrentSlot, SequenceStep, ChatMayBeOpen
    global ToggleHotkey, SlotRangeList

    MacroRunning := false
    SetTimer SellNextStep, 0

    ; If stopped between T and Enter, close the unfinished chat command so the
    ; next run can really begin by selecting slot 1.
    if ChatMayBeOpen && IsMinecraftActive()
        SendEvent "{Esc}"

    ChatMayBeOpen := false
    CurrentSlot := 1
    SequenceStep := 1
    SlotRangeList.Enabled := true

    if UpdateUi
        SetUiStatus("STOPPED", "Press " ToggleHotkey " in Minecraft to restart at slot 1.", "FF7B72")
}

SellNextStep() {
    global MacroRunning, CurrentSlot, SequenceStep, ChatMayBeOpen
    global SlotsToSell
    global DelayAfterSlotSelection, DelayAfterOpeningChat
    global DelayAfterPaste, DelayAfterEnter, MinecraftFocusCheckDelay

    if !MacroRunning
        return

    ; Pause without sending anything whenever Minecraft is not active.
    if !IsMinecraftActive() {
        SetUiStatus("PAUSED", "Minecraft is not the active window.", "F4C542")
        ScheduleNextStep(MinecraftFocusCheckDelay)
        return
    }

    SetUiStatus("RUNNING", "Selling hotbar slot " CurrentSlot " of " SlotsToSell ".", "5DDF72")

    switch SequenceStep {
        case 1:
            SendHotbarSlot(CurrentSlot)
            SequenceStep := 2
            ScheduleNextStep(DelayAfterSlotSelection)

        case 2:
            ChatMayBeOpen := true
            SendEvent "t"
            SequenceStep := 3
            ScheduleNextStep(DelayAfterOpeningChat)

        case 3:
            SendEvent "^v"
            SequenceStep := 4
            ScheduleNextStep(DelayAfterPaste)

        case 4:
            ChatMayBeOpen := false
            SendEvent "{Enter}"
            soldSlot := CurrentSlot
            CurrentSlot := (CurrentSlot = SlotsToSell) ? 1 : CurrentSlot + 1
            SequenceStep := 1
            SetUiStatus("WAITING ON SERVER", "Sold slot " soldSlot "; next is slot " CurrentSlot ".", "4FC3F7")
            ScheduleNextStep(DelayAfterEnter)
    }
}

SendHotbarSlot(SlotNumber) {
    global HotbarKeyCodes, KeyPressDuration

    keyCode := HotbarKeyCodes[SlotNumber]
    SendEvent "{" keyCode " down}"
    Sleep KeyPressDuration
    SendEvent "{" keyCode " up}"
}

ScheduleNextStep(DelayMilliseconds) {
    global MacroRunning

    if MacroRunning
        SetTimer SellNextStep, -Max(1, DelayMilliseconds)
}

IsMinecraftActive() {
    ; Java Edition normally uses javaw.exe; Bedrock uses Minecraft.Windows.exe.
    return WinActive("ahk_exe javaw.exe")
        || WinActive("ahk_exe Minecraft.Windows.exe")
}

SetUiStatus(StatusText, DetailText, Color) {
    global StatusLabel, StatusDetail, LastUiStatus

    signature := StatusText "`n" DetailText "`n" Color
    if signature = LastUiStatus
        return

    LastUiStatus := signature
    StatusLabel.Text := StatusText
    StatusLabel.SetFont("c" Color)
    StatusDetail.Text := DetailText
}

SaveSlotRange(SlotRangeControl, *) {
    global SlotsToSell, SettingsFile, ToggleHotkey

    SlotsToSell := SlotRangeControl.Value
    IniWrite SlotsToSell, SettingsFile, "Settings", "SlotsToSell"

    rangeDescription := SlotsToSell = 1
        ? "slot 1 only"
        : "slots 1 through " SlotsToSell
    SetUiStatus(
        "RANGE SAVED",
        "Will sell " rangeDescription ". Focus Minecraft and press " ToggleHotkey ".",
        "5DDF72"
    )
}

CaptureToggleKey(*) {
    global MacroRunning, ToggleHotkey, SettingsFile
    global CapturedHotkey, ToggleKeyLabel

    if MacroRunning
        StopMacro(false)

    ; Prevent the old toggle from firing while it is being reassigned.
    Hotkey ToggleHotkey, ToggleMacro, "Off"
    CapturedHotkey := ""
    SetUiStatus("PRESS YOUR NEW TOGGLE", "Press Fn+U or another key. Press Escape to cancel.", "F4C542")

    capture := InputHook()
    capture.KeyOpt("{All}", "NS")
    capture.OnKeyDown := RecordCapturedKey
    capture.Start()
    capture.Wait()

    if CapturedHotkey = "" {
        Hotkey ToggleHotkey, ToggleMacro, "On"
        SetUiStatus("CANCELLED", "The saved toggle is still " ToggleHotkey ".", "F4C542")
        return
    }

    if CapturedHotkey = "__PLAIN_U__" {
        Hotkey ToggleHotkey, ToggleMacro, "On"
        SetUiStatus("U ALONE IS NOT ALLOWED", "Fn+U produced only U, so Windows cannot distinguish it.", "FF7B72")
        return
    }

    try {
        Hotkey CapturedHotkey, ToggleMacro, "On"
    } catch as ErrorObject {
        Hotkey ToggleHotkey, ToggleMacro, "On"
        SetUiStatus("KEY NOT SUPPORTED", "Try a function, media, or different keyboard key.", "FF7B72")
        return
    }

    ToggleHotkey := CapturedHotkey
    IniWrite ToggleHotkey, SettingsFile, "Settings", "ToggleHotkey"
    ToggleKeyLabel.Text := "Saved toggle input: " ToggleHotkey
    SetUiStatus("TOGGLE SAVED", "Focus Minecraft and press " ToggleHotkey " to start.", "5DDF72")
}

RecordCapturedKey(CaptureHook, VirtualKey, ScanCode) {
    global CapturedHotkey

    keyCode := Format("vk{:02X}sc{:03X}", VirtualKey, ScanCode)
    keyName := GetKeyName(keyCode)
    if keyName = ""
        keyName := keyCode

    ; Wait for a non-modifier key so Ctrl+key, Alt+key, etc. can be captured.
    if RegExMatch(keyName, "i)^(L|R)?(Control|Ctrl|Shift|Alt|Win)$")
        return

    if keyName = "Escape" || keyName = "Esc" {
        CapturedHotkey := ""
        CaptureHook.Stop()
        return
    }

    modifiers := ""
    if GetKeyState("Ctrl", "P")
        modifiers .= "^"
    if GetKeyState("Alt", "P")
        modifiers .= "!"
    if GetKeyState("Shift", "P")
        modifiers .= "+"
    if GetKeyState("LWin", "P") || GetKeyState("RWin", "P")
        modifiers .= "#"

    ; Fn is normally invisible to Windows. If Fn+U produces only an ordinary
    ; U event, binding it would also bind U alone, which is intentionally blocked.
    if modifiers = "" && (StrLower(keyName) = "u" || ScanCode = 0x016) {
        CapturedHotkey := "__PLAIN_U__"
        CaptureHook.Stop()
        return
    }

    CapturedHotkey := modifiers keyName
    CaptureHook.Stop()
}

ExitMacro(*) {
    ExitApp
}

CleanupBeforeExit(*) {
    global MacroRunning, ChatMayBeOpen, MacroMutexHandle

    if MacroRunning || ChatMayBeOpen
        StopMacro(false)

    if MacroMutexHandle {
        DllCall("CloseHandle", "Ptr", MacroMutexHandle)
        MacroMutexHandle := 0
    }
}
