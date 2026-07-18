---
name: windows-bluetooth-hfp-quality-fix
description: Diagnose and fix Windows Bluetooth headphones that switch from high-quality stereo playback to low-quality hands-free audio when a game, voice-chat app, or other program activates the headset microphone. Use for HFP/HSP, Hands-Free AG, headset microphone, A2DP quality, or game-launch audio degradation problems, including reversible disable and restore workflows.
---

# Fix Windows Bluetooth HFP Quality

Diagnose the active Bluetooth profiles, then disable only the selected headset's Hands-Free Audio Gateway when the user prefers high-quality playback and can use another microphone.

## Safety boundary

- Explain before changing anything that disabling HFP removes access to the headset's built-in microphone.
- Preserve the high-quality A2DP/media device and every unrelated Bluetooth device.
- Match by both user-supplied headset name and the HFP AG service UUID `0000111E`; never reuse a captured device instance ID from another machine.
- Start with `Status`, use `-WhatIf` before `Disable` or `Enable`, and obtain approval before rebooting.
- Avoid registry ACL or `MMDevices` GUID edits. Those identifiers are machine-specific and are unnecessary for this repair.
- Do not disable HFP if the user must keep using the headset microphone. Instead, select another input device in the game or Windows, use a separate microphone, or use hardware that supports high-quality bidirectional audio.

## Workflow

1. Confirm the symptom: playback is high quality until an application opens the Bluetooth headset microphone.
2. Ask which headset to target and whether losing its microphone is acceptable.
3. Inspect the matching HFP devices from an ordinary PowerShell session:

   ```powershell
   .\scripts\manage-bluetooth-hfp.ps1 -HeadsetName 'WH-1000XM6' -Action Status
   ```

4. Check that the output contains exactly one `Hands-Free AG` device whose instance ID starts with `BTHENUM\{0000111E-`. If there are zero or multiple matches, stop and refine `-HeadsetName`.
5. Preview the change from an elevated PowerShell session:

   ```powershell
   .\scripts\manage-bluetooth-hfp.ps1 -HeadsetName 'WH-1000XM6' -Action Disable -WhatIf
   ```

6. After approval, run the same command without `-WhatIf`. Treat exit code `3010` as success requiring a restart.
7. Restart only with approval. Re-run `Status` and verify the HFP AG reports `CM_PROB_DISABLED` while the normal media device remains available.
8. Launch the triggering application and verify that playback stays in stereo/high-quality mode.

## Restore the headset microphone

Run the reversible action from an elevated PowerShell session:

```powershell
.\scripts\manage-bluetooth-hfp.ps1 -HeadsetName 'WH-1000XM6' -Action Enable -WhatIf
.\scripts\manage-bluetooth-hfp.ps1 -HeadsetName 'WH-1000XM6' -Action Enable
```

Restart or disconnect and reconnect the headset if Windows reports that a restart is required. Confirm that the Hands-Free AG device returns to `CM_PROB_NONE` before testing its microphone.

## Interpret results

- `CM_PROB_DISABLED`: the intended HFP AG device is disabled; the low-quality automatic switch should be blocked.
- `CM_PROB_NONE`: the HFP AG device is active and applications can trigger hands-free mode.
- `CM_PROB_PHANTOM` on a `BTHHFENUM` media endpoint after disabling the AG: expected stale endpoint state; do not edit its registry entry.
- `pnputil` exit code `3010`: the requested device change succeeded and Windows requires a restart.
- Access denied: reopen PowerShell as administrator. Do not work around it by taking ownership of audio registry keys.

## Script

Use `scripts/manage-bluetooth-hfp.ps1` for status, disable, and restore operations. It targets only the Bluetooth Hands-Free Audio Gateway associated with the supplied headset name and emits the before/after device state.
