$Path = 'HKLM:\SOFTWARE\Omnissa\AppVolumes\AppTracker'
 
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
 
# ------------------------------------------------------------
# FORM
# ------------------------------------------------------------
 
$form = New-Object System.Windows.Forms.Form
$form.Size = New-Object System.Drawing.Size(240,300)
$form.FormBorderStyle = 'None'
$form.BackColor = 'White'
$form.TopMost = $true
$form.ShowInTaskbar = $false
 
# Draw a 1-pixel black border around the window
$form.Add_Paint({
    param($sender, $e)
 
    $borderPen = New-Object System.Drawing.Pen(
        [System.Drawing.Color]::Black,
        1
    )
 
    $e.Graphics.DrawRectangle(
        $borderPen,
        0,
        0,
        ($sender.ClientSize.Width - 1),
        ($sender.ClientSize.Height - 1)
    )
 
    $borderPen.Dispose()
})
 
# Bottom-right, 10 pixels above the taskbar
$workingArea = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
 
$form.StartPosition = 'Manual'
$form.Location = New-Object System.Drawing.Point(
    ($workingArea.Right - $form.Width - 10),
    ($workingArea.Bottom - $form.Height - 10)
)
 
# ------------------------------------------------------------
# TITLE
# ------------------------------------------------------------
 
$title = New-Object System.Windows.Forms.Label
$title.Location = New-Object System.Drawing.Point(15,20)
$title.Size = New-Object System.Drawing.Size(210,30)
$title.Text = 'Attaching applications'
$title.TextAlign = 'MiddleCenter'
$title.Font = New-Object System.Drawing.Font(
    'Segoe UI',
    12,
    [System.Drawing.FontStyle]::Bold
)
$title.ForeColor = [System.Drawing.Color]::FromArgb(40,40,40)
$title.BackColor = 'White'
 
$form.Controls.Add($title)
 
# ------------------------------------------------------------
# STATUS TEXT
# ------------------------------------------------------------
 
$statusLabel = New-Object System.Windows.Forms.Label
$statusLabel.Location = New-Object System.Drawing.Point(15,70)
$statusLabel.Size = New-Object System.Drawing.Size(210,55)
$statusLabel.Text = "App Volumes applications`nare being attached..."
$statusLabel.TextAlign = 'MiddleCenter'
$statusLabel.Font = New-Object System.Drawing.Font(
    'Segoe UI',
    10
)
$statusLabel.ForeColor = [System.Drawing.Color]::FromArgb(70,70,70)
$statusLabel.BackColor = 'White'
 
$form.Controls.Add($statusLabel)
 
# ------------------------------------------------------------
# COUNTER
# ------------------------------------------------------------
 
$counterLabel = New-Object System.Windows.Forms.Label
$counterLabel.Location = New-Object System.Drawing.Point(15,140)
$counterLabel.Size = New-Object System.Drawing.Size(210,40)
$counterLabel.Text = 'Waiting for App Volumes...'
$counterLabel.TextAlign = 'MiddleCenter'
$counterLabel.Font = New-Object System.Drawing.Font(
    'Segoe UI',
    11,
    [System.Drawing.FontStyle]::Bold
)
$counterLabel.ForeColor = [System.Drawing.Color]::FromArgb(40,40,40)
$counterLabel.BackColor = 'White'
 
$form.Controls.Add($counterLabel)
 
# ------------------------------------------------------------
# PROGRESS BAR
# ------------------------------------------------------------
 
$progressBar = New-Object System.Windows.Forms.ProgressBar
$progressBar.Location = New-Object System.Drawing.Point(20,200)
$progressBar.Size = New-Object System.Drawing.Size(200,20)
$progressBar.Minimum = 0
$progressBar.Maximum = 100
$progressBar.Value = 0
$progressBar.Style = 'Continuous'
 
$form.Controls.Add($progressBar)
 
# ------------------------------------------------------------
# PERCENTAGE
# ------------------------------------------------------------
 
$percentageLabel = New-Object System.Windows.Forms.Label
$percentageLabel.Location = New-Object System.Drawing.Point(15,230)
$percentageLabel.Size = New-Object System.Drawing.Size(210,30)
$percentageLabel.Text = '0%'
$percentageLabel.TextAlign = 'MiddleCenter'
$percentageLabel.Font = New-Object System.Drawing.Font(
    'Segoe UI',
    10
)
$percentageLabel.ForeColor = [System.Drawing.Color]::FromArgb(90,90,90)
$percentageLabel.BackColor = 'White'
 
$form.Controls.Add($percentageLabel)
 
# ------------------------------------------------------------
# DISPLAY WINDOW
# ------------------------------------------------------------
 
$form.Show()
[System.Windows.Forms.Application]::DoEvents()
 
# ------------------------------------------------------------
# APP VOLUMES MONITORING
# ------------------------------------------------------------
 
$ReadySince = $null
 
while ($true) {
 
    $Apps = @(
        Get-ChildItem $Path -ErrorAction SilentlyContinue
    )
 
    $Ready   = 0
    $Pending = 0
 
    foreach ($App in $Apps) {
 
        $Data = Get-ItemProperty `
            -Path $App.PSPath `
            -ErrorAction SilentlyContinue
 
        if ($Data.Status -eq 3) {
            $Ready++
        }
        else {
            $Pending++
        }
    }
 
    # --------------------------------------------------------
    # UPDATE GUI
    # --------------------------------------------------------
 
    if ($Apps.Count -gt 0) {
 
        $Percentage = [math]::Round(
            ($Ready / $Apps.Count) * 100
        )
 
        if ($Percentage -gt 100) {
            $Percentage = 100
        }
 
        $progressBar.Value = $Percentage
 
        $counterLabel.Text = "$Ready of $($Apps.Count) ready"
        $percentageLabel.Text = "$Percentage%"
 
        $statusLabel.Text = "App Volumes applications`nare being attached..."
    }
    else {
 
        $counterLabel.Text = 'Waiting for App Volumes...'
        $percentageLabel.Text = '0%'
        $progressBar.Value = 0
    }
 
    [System.Windows.Forms.Application]::DoEvents()
 
    # --------------------------------------------------------
    # DETECT ALL APPLICATIONS READY
    # --------------------------------------------------------
 
    if (
        $Apps.Count -gt 0 -and
        $Pending -eq 0
    ) {
 
        if ($null -eq $ReadySince) {
            $ReadySince = Get-Date
        }
 
        # All applications must remain Status 3 for 1 second
        if (
            ((Get-Date) - $ReadySince).TotalMilliseconds -ge 1000
        ) {
            break
        }
    }
    else {
        $ReadySince = $null
    }
 
    Start-Sleep -Milliseconds 100
}
 
# ------------------------------------------------------------
# COMPLETED
# ------------------------------------------------------------
 
$progressBar.Value = 100
 
$title.Text = 'Applications attached'
 
$statusLabel.Text = "All applications have`nbeen attached."
 
$counterLabel.Text = "$Ready of $($Apps.Count) ready"
 
$percentageLabel.Text = '100%'
 
[System.Windows.Forms.Application]::DoEvents()
 
# Keep success message visible for 2 seconds
$timer = [System.Diagnostics.Stopwatch]::StartNew()
 
while ($timer.Elapsed.TotalSeconds -lt 2) {
 
    [System.Windows.Forms.Application]::DoEvents()
    Start-Sleep -Milliseconds 50
}
 
$form.Close()
$form.Dispose()
