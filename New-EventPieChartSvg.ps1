function New-EventPieChartSvg {

    [CmdletBinding()]
    PARAM(
		
		# Input full name 
		[Parameter(Mandatory=$true)]
        [string]$CsvPath ,
		
		# Output full name 
        [Parameter(Mandatory=$true)]
        [string]$SvgPath ,

		[Parameter(Mandatory=$false)]
		[uint32]$Height = 1600 ,

		[Parameter(Mandatory=$false)]
		[uint32]$Width = [MATH]::Round(( 1.6 * $Height ),0) -as [uint32] ,

		# Do not use signal colors, as default
		# if true --> add dark/medium/light for red,orange,yellow,green
		[Parameter(Mandatory=$false)]
		[boolean]$SignalColors = $false ,
		
		# Csv delimiter
		[Parameter(Mandatory=$false)]
		[ValidateSet(",", ";" )]
		[string]$CsvDelimiter = ','

	)

	write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) CSV input file full name: '$($CsvPath)' ."
	
	$SvgFileName = $SvgPath.replace('FileSystem::','')
	
	write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Graph output file full name: '$($SvgPath)' ."

    if (!(Test-Path $CsvPath)) {

        write-error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) CSV file not found: $CsvPath"
		RETURN

	}

	if ( (Get-Childitem $CsvPath).length -lt 1 ) {

        write-error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) CSV file exists, but is empty, 0 bytes of data: $CsvPath"
		RETURN

	}

	write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) SvgFileName == $SvgFileName"
    
    $lines = [System.IO.File]::ReadAllLines($SvgFileName)
	
	
	if ($lines.Count -lt 2) {

        write-error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) CSV contains no data rows."
		RETURN

	}

    $headerLine = $lines[0]

    $lastLine = $lines | Where-Object { $_.Trim() } | Select-Object -Last 1
	
	[string]$d = $CsvDelimiter
	
    $headers = $headerLine.Split("$($d)")
    $values  = $lastLine.Split("$($d)")

    if ($headers.Count -ne $values.Count) {

        write-error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Header/data column count mismatch."
		RETURN

	}

    $eventData = @()

    for ($i = 2; $i -lt $headers.Count; $i++) {

        $eventData += [PSCustomObject]@{
            Name  = $headers[$i]
            Value = [int]$values[$i]
        }
    }

    $total = ($eventData | Measure-Object Value -Sum).Sum

	[uint32]$Width = [MATH]::Round(( 1.6 * $Height ),0) -as [uint32]
	write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Width x Height: $($width) x $($heigth) [pixels] ."

    $centerX = 250
    $centerY = 300
    $radius = 180

    $Colors = @(

		'#00008B' , # BlueDark
		'#1E90FF' , # BlueMedium
		'#ADD8E6' , # BlueLight

		'#505050' , # GreyDark
		'#808080' , # GreyMedium
		'#D3D3D3' , # GreyLight

		'#654321' , # BrownDark
		'#8B5A2B' , # BrownMedium
		'#C4A484' , # BrownLight

		'#800080' , # Purple
		'#FFC0CB'   # Pink

	)


	if( $SignalColors ){

		$Colors += @(

				'#006400' , # GreenDark
				'#228B22' , # GreenMedium
				'#90EE90' , # Green Light
				'#00FF00' , # Lime Green

				'#C00000', # SignalRedDark
				'#FF0000', # SignalRedMedium
				'#FF9999', # SignalRedLight

				'#CC6600', # SignalOrangeDark
				'#FF9900', # SignalOrangeMedium
				'#FFCC80', # SignalOrangeLight

				'#CCAA00', # SignalYellowDark
				'#FFFF00', # SignalYellowMedium
				'#FFFFCC'  # SignalYellowLight

		)

		write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Signal colors added ."

	}

    $svg = [System.Text.StringBuilder]::new()

    [void]$svg.AppendLine(
        "<svg xmlns='http://www.w3.org/2000/svg' width='$width' height='$height'>"
    )

    [void]$svg.AppendLine(@"
<style>
text{
    font-family:Segoe UI,Arial,sans-serif;
    font-size:12px;
}
.title{
    font-size:20px;
    font-weight:bold;
}
</style>
"@)

    [void]$svg.AppendLine(
        "<rect width='$width' height='$height' fill='white' />"
    )

    [void]$svg.AppendLine(
        "<text class='title' x='20' y='30'>Windows Event Distribution </text>"
    )

    if ($total -le 0) {

        [void]$svg.AppendLine(
            "<circle cx='$centerX' cy='$centerY' r='$radius' fill='#DDDDDD' stroke='#888888' />"
        )

        [void]$svg.AppendLine(
            "<text x='$($centerX-30)' y='$centerY'>No Events</text>"
        )
    }
    else {

        $startAngle = 0.0
        $legendY = 80
        $colorIndex = 0

        foreach ($item in ($eventData | Where-Object Value -gt 0))
        {
            $percentage = $item.Value / $total
            $sweepAngle = $percentage * 360.0
            $endAngle = $startAngle + $sweepAngle

            $startRad = ($startAngle - 90) * [Math]::PI / 180
            $endRad   = ($endAngle   - 90) * [Math]::PI / 180

            $x1 = $centerX + ($radius * [Math]::Cos($startRad))
            $y1 = $centerY + ($radius * [Math]::Sin($startRad))

            $x2 = $centerX + ($radius * [Math]::Cos($endRad))
            $y2 = $centerY + ($radius * [Math]::Sin($endRad))

            $largeArc = if ($sweepAngle -gt 180) { 1 } else { 0 }

            $color = $colors[$colorIndex % $colors.Count]

            $path = @"
<path d='M $centerX $centerY
         L $x1 $y1
         A $radius $radius 0 $largeArc 1 $x2 $y2
         Z'
      fill='$color'
      stroke='white'
      stroke-width='2' />
"@

            [void]$svg.AppendLine($path)

            $percentText = "{0:N1}" -f ($percentage * 100)

            [void]$svg.AppendLine(
                "<rect x='520' y='$legendY' width='20' height='20' fill='$color' />"
            )

            [void]$svg.AppendLine(
                "<text x='550' y='$($legendY+15)'>$($item.Name): $($item.Value) ($percentText%)</text>"
            )

            $legendY += 30
            $startAngle = $endAngle
            $colorIndex++
        }
    }
	
	Try{
		
		[void]$svg.AppendLine("</svg>")

		[System.IO.File]::WriteAllText(
			$SvgFileName,
			$svg.ToString(),
			[System.Text.Encoding]::UTF8
		)
	
	}
	Catch [System.UnauthorizedAccessException]{
		
		Write-Error "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) Failed write to $SvgFileName ."
		Get-Acl $SvgFileName | select-object Path,Owner,Access,Sddl | ConvertTo-Json -Depth 3 | Write-Debug 
		
	}
	Catch{
		
		Write-Error $_
		
	}
	
	write-verbose "$(Get-DateTimeFQDN) $($myInvocation.myCommand.name) SVG graph saved to file $SvgFileName ."

}