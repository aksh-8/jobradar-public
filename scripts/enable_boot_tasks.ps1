#Requires -RunAsAdministrator
$ErrorActionPreference = 'Stop'
$api = 'JobRadar API - At Logon'
$discovery = 'JobRadar Discovery - Every 2 Hours'

foreach ($name in @($api, $discovery)) {
    [xml]$definition = Export-ScheduledTask -TaskName $name -TaskPath '\'
    $definition.Task.Principals.Principal.LogonType = 'S4U'
    if ($name -ne $discovery) {
        $start = (Get-Date).AddMinutes(5).ToString('yyyy-MM-ddTHH:mm:ss')
        $definition.Task.Triggers.InnerXml = @"
<BootTrigger><Enabled>true</Enabled></BootTrigger>
<TimeTrigger>
  <Repetition><Interval>PT5M</Interval><StopAtDurationEnd>false</StopAtDurationEnd></Repetition>
  <StartBoundary>$start</StartBoundary>
  <Enabled>true</Enabled>
</TimeTrigger>
"@
        $settings = $definition.Task.Settings
        $settings.MultipleInstancesPolicy = 'IgnoreNew'
        if (-not $settings.SelectSingleNode("*[local-name()='StartWhenAvailable']")) {
            $null = $settings.AppendChild($definition.CreateElement('StartWhenAvailable', $settings.NamespaceURI))
        }
        $settings.StartWhenAvailable = 'true'
    }
    Register-ScheduledTask -TaskName $name -TaskPath '\' -Xml $definition.OuterXml -Force | Out-Null
}

Stop-ScheduledTask -TaskName $api -TaskPath '\'
Start-ScheduledTask -TaskName $api -TaskPath '\'
foreach ($name in @($api, $discovery)) {
    $task = Get-ScheduledTask -TaskName $name -TaskPath '\'
    [pscustomobject]@{
        Name = $task.TaskName
        State = $task.State
        Logon = $task.Principal.LogonType
        Priority = $task.Settings.Priority
        Intervals = ($task.Triggers.Repetition.Interval | Where-Object { $_ }) -join ', '
    }
}
