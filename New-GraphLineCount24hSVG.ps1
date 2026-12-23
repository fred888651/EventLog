function New-GraphLine24hSVG {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$CsvPath = $(if (Get-Variable -Name CsvDir -Scope Script -ErrorAction SilentlyContinue) { Join-Path $CsvDir 'welp15m.csv' } elseif (Get-Variable -Name CsvDir -Scope Global -ErrorAction SilentlyContinue) { Join-Path $CsvDir 'welp15m.csv' } else { Join-Path (Join-Path $PSScriptRoot 'CSV') 'welp15m.csv' }),

        [Parameter()]
        [string]$SvgPath = '',

        [Parameter()]
        [ValidateRange(1, 10000)]
        [int]$Last = 96,

        [Parameter(mandatory=$false)]
        [ValidateRange(200, 9600)]
        [uint32]$Width = 1600 ,

        [Parameter(mandatory=$false)]
        [uint32]$Height = [MATH]::Round(( 1.6 * $Width ),0) -as [uint32] ,

        [Parameter()]
        [ValidateSet(',', ';')]
        [string]$Delimiter = $(if (Get-Variable -Name CsvDelimiter -Scope Script -ErrorAction SilentlyContinue) { $CsvDelimiter } elseif (Get-Variable -Name CsvDelimiter -Scope Global -ErrorAction SilentlyContinue) { $CsvDelimiter } else { ',' })
    )

	Set-Location $homeDir 
	. .\ColorHEX.ps1 
	

    $resolvedCsvPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($CsvPath)
    if (-not [System.IO.File]::Exists($resolvedCsvPath)) {
        throw "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand.Name) CSV file not found: '$CsvPath'."
    }

    if ([string]::IsNullOrWhiteSpace($SvgPath)) {
        $graphDirectory = if (Get-Variable -Name GraphDir -Scope Script -ErrorAction SilentlyContinue) {
            $GraphDir
        }
        elseif (Get-Variable -Name GraphDir -Scope Global -ErrorAction SilentlyContinue) {
            $GraphDir
        }
        else {
            [System.IO.Path]::GetDirectoryName($resolvedCsvPath)
        }

        $dateName = if (Get-Variable -Name start3 -Scope Script -ErrorAction SilentlyContinue) {
            $start3
        }
        elseif (Get-Variable -Name start3 -Scope Global -ErrorAction SilentlyContinue) {
            $start3
        }
        else {
            (Get-Date).ToString('yyyy-MM-dd')
        }

        $hostName = if (Get-Variable -Name fqdn -Scope Script -ErrorAction SilentlyContinue) {
            $fqdn
        }
        elseif (Get-Variable -Name fqdn -Scope Global -ErrorAction SilentlyContinue) {
            $fqdn
        }
        else {
            [System.Net.Dns]::GetHostName()
        }

        $SvgPath = Join-Path $graphDirectory "Graph_24h_$($dateName)_$($hostName).SVG"
    }
    $resolvedSvgPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($SvgPath)

    $requiredColumns = @(
        'StartTime',
        'SystemError',
        'ApplicationError',
        'SystemWarning',
        'ApplicationWarning',
        'SystemInformation',
        'ApplicationInformation',
        'Security'
    )
    $rows = @(Import-Csv -LiteralPath $resolvedCsvPath -Delimiter $Delimiter -Encoding UTF8 -ErrorAction Stop)
    if ($rows.Count -eq 0) {
        throw "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand.Name) CSV file contains no data rows: '$CsvPath'."
    }

    $availableColumns = @($rows[0].PSObject.Properties.Name)
    foreach ($column in $requiredColumns) {
        if ($column -notin $availableColumns) {
            throw "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand.Name) CSV file is missing the required '$column' column."
        }
    }

    $culture = [System.Globalization.CultureInfo]::InvariantCulture
    $dateFormat = 'yyyy-MM-dd_HHmm'
    $parsedRows = [System.Collections.Generic.List[object]]::new()
    $rowNumber = 1

    foreach ($row in $rows) {
        $rowNumber++
        $dateText = [string]$row.StartTime
        $timestamp = [datetime]::MinValue
        if (-not [datetime]::TryParseExact(
                $dateText,
                $dateFormat,
                $culture,
                [System.Globalization.DateTimeStyles]::None,
                [ref]$timestamp
            )) {
            throw "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand.Name) CSV row $rowNumber has an invalid StartTime '$dateText'; expected '$dateFormat'."
        }

        $counts = @{}
        foreach ($column in $requiredColumns | Select-Object -Skip 1) {
            $rawValue = [string]$row.$column
            if ([string]::IsNullOrWhiteSpace($rawValue)) {
                $counts[$column] = [long]0
                continue
            }

            $count = [long]0
            if (-not [long]::TryParse(
                    $rawValue.Trim(),
                    [System.Globalization.NumberStyles]::Integer,
                    $culture,
                    [ref]$count
                ) -or $count -lt 0) {
                throw "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand.Name) CSV row $rowNumber column '$column' must contain a non-negative whole number or be blank."
            }
            $counts[$column] = $count
        }

        $parsedRows.Add([pscustomobject]@{
            StartTime = $timestamp
            Counts = $counts
        })
    }

    $points = @($parsedRows | Sort-Object StartTime | Select-Object -Last $Last)
    if ($points.Count -eq 0) {
        throw "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand.Name) CSV file contains no usable data rows: '$CsvPath'."
    }

    $seriesByPanel = @(
        [pscustomobject]@{
            Title = 'System'
            Series = @(
                [pscustomobject]@{ Name = 'Error'; Column = 'SystemError'; Color = $colorHEX.PinkLight }
                [pscustomobject]@{ Name = 'Warning'; Column = 'SystemWarning'; Color = $colorHEX.BlueLight }
                [pscustomobject]@{ Name = 'Information'; Column = 'SystemInformation'; Color = $colorHEX.GreenLight }
            )
        }
        [pscustomobject]@{
            Title = 'Application'
            Series = @(
                [pscustomobject]@{ Name = 'Error'; Column = 'ApplicationError'; Color = $colorHEX.PinkMedium }
                [pscustomobject]@{ Name = 'Warning'; Column = 'ApplicationWarning'; Color = $colorHEX.BlueMedium }
                [pscustomobject]@{ Name = 'Information'; Column = 'ApplicationInformation'; Color = $colorHEX.GreenMedium }
            )
        }
        [pscustomobject]@{
            Title = 'Security'
            Series = @(
                [pscustomobject]@{ Name = 'Security'; Column = 'Security'; Color = $colorHEX.BrownDark }
            )
        }
    )
	
	$t0 = [datetime]::ParseExact( ($rows.starttime | Select-Object -Last $last)[0] , 'yyyy-MM-dd_HHmm' , $null ).tostring("yyyy-MM-dd HH:mm:ss")
	$t1 = [datetime]::ParseExact( ($rows.starttime | Select-Object -Last $last)[-1] , 'yyyy-MM-dd_HHmm' , $null ).tostring("yyyy-MM-dd HH:mm:ss")
	
    $left = 92
    $right = 36
    $plotWidth = $Width - $left - $right
    $panelTopStart = 56
    $panelSpacing = [int][math]::Floor(($Height - 56) / 3)
    $plotTopOffset = 51
    $plotHeight = [int][math]::Max(100, $panelSpacing - 102)
    $svg = [System.Text.StringBuilder]::new()
    [void]$svg.AppendLine("<svg xmlns='http://www.w3.org/2000/svg' width='$Width' height='$Height' viewBox='0 0 $Width $Height'>")
    [void]$svg.AppendLine("<rect width='100%' height='100%' fill='white'/>")
    [void]$svg.AppendLine("<text x='$left' y='30' font-family='Segoe UI,Arial,sans-serif' font-size='20' font-weight='bold'>[ $($(Get-FQDN)) $($t0) - $($t1) ] Event counts</text>")

    for ($panelIndex = 0; $panelIndex -lt $seriesByPanel.Count; $panelIndex++) {
        $panel = $seriesByPanel[$panelIndex]
        $panelTop = $panelTopStart + ($panelIndex * $panelSpacing)
        $plotTop = $panelTop + $plotTopOffset
        $plotBottom = $plotTop + $plotHeight
        $panelValues = @(
            foreach ($series in $panel.Series) {
                foreach ($point in $points) {
                    $point.Counts[$series.Column]
                }
            }
        )
        $maximum = [long](($panelValues | Measure-Object -Maximum).Maximum)
        $tickStep = if ($maximum -le 100) { [long]10 } else { [long]100 }
        $axisMaximum = [long]([math]::Ceiling([double]$maximum / $tickStep) * $tickStep)
        if ($axisMaximum -eq 0) {
            $axisMaximum = $tickStep
        }

        [void]$svg.AppendLine("<text x='$left' y='$($panelTop + 18)' font-family='Segoe UI,Arial,sans-serif' font-size='16' font-weight='bold'>$($panel.Title)</text>")
        $legendX = $left
        foreach ($series in $panel.Series) {
            [void]$svg.AppendLine("<line x1='$legendX' y1='$($panelTop + 36)' x2='$($legendX + 18)' y2='$($panelTop + 36)' stroke='$($series.Color)' stroke-width='3'/>")
            [void]$svg.AppendLine("<text x='$($legendX + 24)' y='$($panelTop + 40)' font-family='Segoe UI,Arial,sans-serif' font-size='11'>$($series.Name)</text>")
            $legendX += 135
        }

        for ($tick = 0; $tick -le $axisMaximum; $tick += $tickStep) {
            $y = $plotBottom - ($plotHeight * [double]$tick / $axisMaximum)
            $yText = [string]::Format($culture, '{0:0.##}', $y)
            [void]$svg.AppendLine("<line x1='$left' y1='$yText' x2='$($left + $plotWidth)' y2='$yText' stroke='#dddddd' stroke-width='1'/>")
            [void]$svg.AppendLine("<text x='$($left - 10)' y='$([string]::Format($culture, '{0:0.##}', ($y + 4)))' text-anchor='end' font-family='Segoe UI,Arial,sans-serif' font-size='10' fill='#555'>$tick</text>")
        }

        [void]$svg.AppendLine("<line x1='$left' y1='$plotTop' x2='$left' y2='$plotBottom' stroke='#555'/>")
        [void]$svg.AppendLine("<line x1='$left' y1='$plotBottom' x2='$($left + $plotWidth)' y2='$plotBottom' stroke='#555'/>")
        [void]$svg.AppendLine("<text transform='translate(20 $([string]::Format($culture, '{0:0.##}', ($plotTop + ($plotHeight / 2)))) rotate(-90)' text-anchor='middle' font-family='Segoe UI,Arial,sans-serif' font-size='12'>Event count</text>")

        foreach ($series in $panel.Series) {
            $coordinates = [System.Collections.Generic.List[string]]::new()
            for ($pointIndex = 0; $pointIndex -lt $points.Count; $pointIndex++) {
                $x = if ($points.Count -eq 1) {
                    $left + ($plotWidth / 2)
                }
                else {
                    $left + ($plotWidth * $pointIndex / ($points.Count - 1))
                }
                $value = $points[$pointIndex].Counts[$series.Column]
                $y = $plotBottom - ($plotHeight * [double]$value / $axisMaximum)
                $xText = [string]::Format($culture, '{0:0.##}', $x)
                $yText = [string]::Format($culture, '{0:0.##}', $y)
                $coordinates.Add("$xText,$yText")
                [void]$svg.AppendLine("<circle cx='$xText' cy='$yText' r='2.5' fill='$($series.Color)'/>")
            }

            if ($coordinates.Count -gt 1) {
                [void]$svg.AppendLine("<polyline points='$([string]::Join(' ', $coordinates))' fill='none' stroke='$($series.Color)' stroke-width='2'/>")
            }
        }

        $labelIndexes = [System.Collections.Generic.List[int]]::new()
        for ($pointIndex = 0; $pointIndex -lt $points.Count; $pointIndex += 16) {
            $labelIndexes.Add($pointIndex)
        }
        if ($labelIndexes.Count -eq 0 -or $labelIndexes[$labelIndexes.Count - 1] -ne ($points.Count - 1)) {
            $labelIndexes.Add($points.Count - 1)
        }

        foreach ($pointIndex in $labelIndexes) {
            $x = if ($points.Count -eq 1) {
                $left + ($plotWidth / 2)
            }
            else {
                $left + ($plotWidth * $pointIndex / ($points.Count - 1))
            }
            $xText = [string]::Format($culture, '{0:0.##}', $x)
            $label = $points[$pointIndex].StartTime.ToString('MM-dd HH:mm', $culture)
            [void]$svg.AppendLine("<line x1='$xText' y1='$plotBottom' x2='$xText' y2='$($plotBottom + 4)' stroke='#555'/>")
            [void]$svg.AppendLine("<text x='$xText' y='$($plotBottom + 17)' text-anchor='middle' font-family='Segoe UI,Arial,sans-serif' font-size='10' fill='#555'>$label</text>")
        }
    }

    [void]$svg.AppendLine('</svg>')
    $outputDirectory = [System.IO.Path]::GetDirectoryName($resolvedSvgPath)
    if ($outputDirectory) {
        [void][System.IO.Directory]::CreateDirectory($outputDirectory)
    }
    [System.IO.File]::WriteAllText(
        $resolvedSvgPath,
        $svg.ToString(),
        [System.Text.UTF8Encoding]::new($false)
    )

    Write-Verbose "$(Get-DateTimeFQDN) $($MyInvocation.MyCommand.Name) Wrote 24-hour event-count SVG for '$($points.Count)' data rows to '$resolvedSvgPath'."
    Get-Item -LiteralPath $resolvedSvgPath
}
