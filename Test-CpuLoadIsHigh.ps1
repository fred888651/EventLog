Function Test-CpuLoadIsHigh{

    [CmdletBinding()]
    [OutputType([boolean])]

    PARAM(

        # Max Cpu Load %
        [Parameter(Mandatory=$false)]
        [double]
        $MaxCpuLoad = 50 ,

        # Number of samples, with random delays
        [Parameter(Mandatory=$false)]
        [ValidateRange( 1 , 7 )]
        [double]
        $Samples = 3

    )

    [System.Collections.ArrayList]$cpu = @()

    For($i = 1 ; $i -le $samples ; $i++){

        $cpu += (Get-CimInstance win32_processor).loadPercentage
		write-verbose  "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) $($cpu[-1]) %"
        Start-Sleep -Milliseconds (Get-Random -Minimum 0 -Maximum 250)

    }

    RETURN ( ($maxCpuLoad | Measure-Object -Average).Average -ge $MaxCpuLoad )

}