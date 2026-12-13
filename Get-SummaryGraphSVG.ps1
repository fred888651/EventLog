<#

# Write SVG block graph from nested hashtable
# Graph1 System Error/Warning/Information count 
# Graph2 Application Error/Warning/Information count 
# Graph3 Security count 

@{

'DateTime'='2026-12-11 11:15'
'FQDN'=$env:COMPUTERNAME

'System'=@{ 

    'Error'=@{ Count = '11' }
    'Warning'=@{ Count = '22' }
    'Information'=@{ Count = '123' }

}

'Application'=@{ 

    'Error'=@{ Count = '0' }
    'Warning'=@{ Count = '44' }
    'Information'=@{ Count = '7' }

}

'Security'=@{ Count = '231' }

} | Get-SummaryGraphSVG -OutputPath 'C:\testolle\testolle.svg' 
 
#>

Function Get-SummaryGraphSVG{

    [CmdletBinding()]
    PARAM(
        [Parameter(Mandatory=$false,ValueFromPipeline)]
        [System.Collections.Hashtable]$InputObject ,

        [Parameter(Mandatory=$false)]
        [string]$OutputPath = (Join-Path $graphDir "Summary-$($start2).SVG" ) ,
		
		[Parameter(Mandatory=$false)]
		[uint32]$Height = 1600 ,

		[Parameter(Mandatory=$false)]
		[uint32]$Width = [MATH]::Round(( 1.6 * $Height ),0) -as [uint32]
    )

    $ChartHeight = 200
    $ChartWidth  = 1000

    $LeftMargin = 100
    $BarWidth = 120

    $SystemData = @{
        Error       = [int]$InputObject.System.Error.Count
        Warning     = [int]$InputObject.System.Warning.Count
        Information = [int]$InputObject.System.Information.Count
    }

    $ApplicationData = @{
        Error       = [int]$InputObject.Application.Error.Count
        Warning     = [int]$InputObject.Application.Warning.Count
        Information = [int]$InputObject.Application.Information.Count
    }

    $SecurityData = @{
        Count = [int]$InputObject.Security.Count
    }
	
	$FQDN = [system.net.dns]::GetHostByName($env:COMPUTERNAME).HostName
	
    $Charts = @(
        @{
            Title = "$($FQDN)System Events"
            Data  = $SystemData
            Top   = 50
        }
        @{
            Title = "$($FQDN) Application Events"
            Data  = $ApplicationData
            Top   = 330
        }
        @{
            Title = "$($FQDN) System Events"
            Data  = $SecurityData
            Top   = 610
        }
    )

    $Svg = New-Object System.Text.StringBuilder

    [void]$Svg.AppendLine(
        "<svg xmlns='http://www.w3.org/2000/svg' width='$Width' height='$Height'>"
    )

    [void]$Svg.AppendLine(
        "<rect width='100%' height='100%' fill='white'/>"
    )

    foreach ($Chart in $Charts) {

        $Top = $Chart.Top
        $Data = $Chart.Data

        $MaxValue = ($Data.Values | Measure-Object -Maximum).Maximum

        if ($MaxValue -lt 1) {
            $MaxValue = 1
        }

        [void]$Svg.AppendLine(
            "<text x='20' y='$($Top-15)' font-size='22' font-weight='bold'>$($Chart.Title)</text>"
        )

        #
        # Grid and Y-axis
        #
        for ($i = 0; $i -le 5; $i++) {

            $GridY = $Top + $ChartHeight - (($i / 5) * $ChartHeight)

            $Value = [math]::Round(($MaxValue / 5) * $i)

            [void]$Svg.AppendLine(
                "<line x1='$LeftMargin' y1='$GridY' x2='$($LeftMargin+$ChartWidth)'
                    y2='$GridY' stroke='#dddddd' stroke-dasharray='4,4' />"
            )

            [void]$Svg.AppendLine(
                "<text x='$($LeftMargin-10)' y='$($GridY+4)'
                    font-size='10' text-anchor='end'>$Value</text>"
            )
        }

        #
        # Axes
        #
        [void]$Svg.AppendLine(
            "<line x1='$LeftMargin' y1='$Top'
                x2='$LeftMargin' y2='$($Top+$ChartHeight)'
                stroke='black' />"
        )

        [void]$Svg.AppendLine(
            "<line x1='$LeftMargin' y1='$($Top+$ChartHeight)'
                x2='$($LeftMargin+$ChartWidth)' y2='$($Top+$ChartHeight)'
                stroke='black' />"
        )

        $Index = 0

        foreach ($Item in $Data.GetEnumerator()) {

            $Value = [int]$Item.Value

            $BarHeight = ($Value / $MaxValue) * ($ChartHeight - 20)

            $X = $LeftMargin + 100 + ($Index * 250)

            $Y = $Top + $ChartHeight - $BarHeight

            switch ($Item.Key) {
                'Error'       { $Color = '#d9534f' }
                'Warning'     { $Color = '#f0ad4e' }
                'Information' { $Color = '#5cb85c' }
                Default       { $Color = '#0275d8' }
            }

            [void]$Svg.AppendLine(
                "<rect x='$X'
                       y='$Y'
                       width='$BarWidth'
                       height='$BarHeight'
                       fill='$Color'
                       stroke='black' />"
            )

            #
            # Value over bar
            #
            [void]$Svg.AppendLine(
                "<text x='$($X + ($BarWidth/2))'
                       y='$($Y-5)'
                       text-anchor='middle'
                       font-size='14'
                       font-weight='bold'>$Value</text>"
            )

            #
            # Label under bar
            #
            [void]$Svg.AppendLine(
                "<text x='$($X + ($BarWidth/2))'
                       y='$($Top+$ChartHeight+20)'
                       text-anchor='middle'
                       font-size='12'>$($Item.Key)</text>"
            )

            $DateTimeText = [string]$InputObject.DateTime

            [void]$Svg.AppendLine(
                "<text x='$($LeftMargin + ($ChartWidth / 2))'
                       y='$($Top + $ChartHeight + 50)'
                       text-anchor='middle'
                       font-size='12'
                       fill='#666666'>$DateTimeText</text>"
            )

            $Index++
        }
    }

    [void]$Svg.AppendLine("</svg>")

	Try{
    
		$Svg.ToString() | Set-Content -Encoding UTF8 -Path $OutputPath -EA STOP
		Write-Verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) SVG --> '$($outPutPath)' ."

	}
	Catch{
		
		Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Failed to write new SVG file --> '$($outPutPath)' ."
		Write-Error $_
		
	}
	
}