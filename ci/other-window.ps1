# A window of another process: activating it deactivates the repro's window the way a user's click elsewhere would
Add-Type -AssemblyName System.Windows.Forms
$form = [System.Windows.Forms.Form]@{ Text = 'Another app'; Width = 300; Height = 150; StartPosition = 'Manual'; Left = 750; Top = 450 }
$form.Add_Shown({ $form.Activate() })
[System.Windows.Forms.Application]::Run($form)
