$TaskName = 'Get-WinEventLogParallel'

Get-ScheduledTask -TaskName $TaskName | Unregister-ScheduledTask -Confirm:$false 
