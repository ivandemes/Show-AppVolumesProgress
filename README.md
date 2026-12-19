# Omnissa App Volumes – Application Attach Progress

A lightweight PowerShell script that provides end users with a graphical indication of application attachment progress during Windows logon. It is particularly useful in virtual desktop environments where Omnissa App Volumes applications are attached dynamically.

## Overview

Users may reach their Windows desktop before all App Volumes applications have been attached. This script provides visual feedback during that process, helping users understand when their applications are ready.

The script monitors the local App Volumes AppTracker registry key and displays a Windows Forms progress window in the bottom-right corner of the primary screen.

## Features

- Real-time monitoring of App Volumes application attachment status.
- Application counter showing how many detected applications are ready.
- Progress bar and percentage indicator.
- Lightweight, borderless, always-on-top window, hidden from the taskbar.
- Automatic completion detection after a one-second stabilization period.
- Success notification displayed for two seconds before the window closes automatically.
- No additional PowerShell modules, external services or registry modifications required.

## Requirements

- Microsoft Windows with an interactive desktop session.
- Windows PowerShell 5.1 (recommended).
- Omnissa App Volumes Agent exposing application status through the AppTracker registry key described below.
- Read access to the AppTracker registry key and its subkeys.
- .NET assemblies `System.Windows.Forms` and `System.Drawing`.

Run the script in the logged-on user's context, preferably using 64-bit Windows PowerShell. Administrative privileges are not inherently required, provided the user has sufficient registry read permissions.

## How it works

The script monitors the following registry location:

```text
HKEY_LOCAL_MACHINE\SOFTWARE\Omnissa\AppVolumes\AppTracker
```

Each immediate subkey is treated as an application tracking entry. The script reads its `Status` property and uses the following interpretation:

| Status | Interpretation by the script |
| --- | --- |
| `3` | Application ready |
| Any other or missing value | Application pending |
| No entries detected | Waiting for App Volumes |

The registry is polled approximately every 100 milliseconds, excluding processing time. Progress is calculated as the number of ready entries divided by the total number of detected entries, multiplied by 100 and rounded to the nearest whole percentage.

When at least one entry exists and all detected entries remain ready for at least one second across successive polls, the script displays a completion message for two seconds and then closes the window.

The script assumes that `Status = 3` represents a ready application. Validate this interpretation against the App Volumes Agent version used in your environment.

## User experience

| Phase | Display |
| --- | --- |
| Waiting | `Waiting for App Volumes...` and `0%` |
| Attaching | `Attaching applications`, a ready counter (for example, `3 of 5 ready`) and a progress percentage |
| Completed | `Applications attached`, `All applications have been attached.` and `100%` |

The window measures 240 × 300 pixels and is positioned 10 pixels from the right and bottom edges of the primary screen's working area.

## Installation and usage

Save the PowerShell script as `Show-AppVolumesProgress.ps1` in a location accessible to the user.

To test the script manually, run the following command from an interactive Windows PowerShell session:

```powershell
& 'C:\Scripts\Show-AppVolumesProgress.ps1'
```

To launch it without displaying a PowerShell console window, use:

```powershell
powershell.exe -NoProfile -WindowStyle Hidden -File "C:\Scripts\Show-AppVolumesProgress.ps1"
```

Adjust the path to match your deployment location. Ensure that the script complies with your organization's PowerShell execution policy and application control requirements.

## Deployment in a virtual desktop environment

The script is intended to run asynchronously during user logon, so that the desktop remains available while applications are being attached.

Possible deployment methods include:

- Omnissa Dynamic Environment Manager (DEM): configure an asynchronous logon task using the command above.
- Windows Task Scheduler: configure an at-logon trigger and select **Run only when user is logged on**.
- Windows Startup folder: create a shortcut that launches the script using the command above.
- Group Policy: configure a user logon script with asynchronous execution as appropriate.

Avoid running the script as `SYSTEM` or in a non-interactive session, because the progress window must be visible to the end user. Ensure only one instance is launched per intended user session.

## Customization

The script can be customized directly without additional configuration files.

| Setting | Default | Location in the script |
| --- | --- | --- |
| Registry path | `HKLM:\SOFTWARE\Omnissa\AppVolumes\AppTracker` | `$Path` |
| Window dimensions | 240 × 300 pixels | `$form.Size` |
| Screen offset | 10 pixels | `$form.Location` |
| Font | Segoe UI | Label font definitions |
| Display language | English | Label `.Text` properties |
| Polling interval | 100 ms | `Start-Sleep -Milliseconds 100` |
| Ready stabilization period | 1,000 ms | `TotalMilliseconds -ge 1000` |
| Completion message duration | 2 seconds | `$timer.Elapsed.TotalSeconds -lt 2` |

## Troubleshooting

### The window remains at 0%

Verify that the AppTracker registry key exists and contains application tracking entries:

```powershell
$Path = 'HKLM:\SOFTWARE\Omnissa\AppVolumes\AppTracker'
Test-Path $Path
Get-ChildItem -Path $Path
```

Check the status of each detected entry:

```powershell
Get-ChildItem -Path $Path | ForEach-Object {
    Get-ItemProperty -Path $_.PSPath |
        Select-Object PSChildName, Status
}
```

Run these commands in the same user context and PowerShell architecture as the deployed script.

### The progress window is not visible

Verify that the script runs in the interactive user session, that execution is permitted and that the Windows Forms assemblies can be loaded.

### The progress window does not close

Check whether any entries have a status other than `3`, whether registry access is permitted and whether the App Volumes Agent is functioning correctly.

## Known limitations

- There is no timeout. If no applications are detected, registry access fails or an entry never reaches status `3`, the script may continue running indefinitely.
- Completion is based only on currently detected registry entries. Applications registered after the stabilization period may not be reflected in the progress window.
- The total application count can change during attachment, so the percentage may decrease as new entries appear.
- The script does not independently verify application launchability or distinguish attachment failures from pending applications.
- The machine-wide registry location is not filtered by user or session. Validate suitability for multi-session environments before deployment.
- The window uses the primary screen and fixed dimensions; multi-monitor positioning and DPI scaling are not explicitly handled.
- There is no built-in logging, cancellation button or duplicate-instance protection.

## Compatibility and support

This script relies on the AppTracker registry structure and status values exposed by the installed App Volumes Agent. Test it with your specific App Volumes version, desktop configuration and application assignment model before deploying it to production.

This is a community-oriented utility and is not an official Omnissa product feature or support tool.
