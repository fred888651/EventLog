function New-EventSummarySvg {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [object[]]$InputData,

        [Parameter(Mandatory = $true)]
        [string]$SvgPath,

        [Parameter()]
        [ValidateRange(600, 4000)]
        [int]$Width = 1200,

        [Parameter()]
        [ValidateRange(600, 4000)]
        [int]$Height = 900
    )

    if ($InputData.Count -eq 0) {
        throw 'InputData must contain at least one event-count snapshot.'
    }

    $snapshots = [System.Collections.Generic.List[object]]::new()
    $index = 0

    foreach ($record in $InputData) {
        if ($record -isnot [System.Collections.IDictionary]) {
            throw "InputData item $index must be a hashtable or another IDictionary."
        }

        $valuesByName = @{}
        foreach ($requiredName in @('DateTime', 'FQDN', 'System', 'Application', 'Security')) {
            $matchingKey = $record.Keys |
                Where-Object { [string]$_ -ieq $requiredName } |
                Select-Object -First 1

            if ($null -eq $matchingKey) {
                throw "InputData item $index is missing the '$requiredName' key."
            }

            $valuesByName[$requiredName] = $record[$matchingKey]
        }

        $date = [datetime]::MinValue
        if (-not [datetime]::TryParse(
                [string]$valuesByName.DateTime,
                [Globalization.CultureInfo]::InvariantCulture,
                [Globalization.DateTimeStyles]::AssumeLocal,
                [ref]$date
            )) {
            throw "InputData item $index has an invalid DateTime value."
        }

        $countPaths = @(
            'System.Error.Count',
            'System.Warning.Count',
            'System.Information.Count',
            'Application.Error.Count',
            'Application.Warning.Count',
            'Application.Information.Count',
            'Security.Count'
        )
        $counts = @{}

        foreach ($countPath in $countPaths) {
            $parts = $countPath.Split('.')
            $container = $valuesByName[$parts[0]]

            if ($container -isnot [System.Collections.IDictionary]) {
                throw "InputData item $index '$($parts[0])' must be a hashtable."
            }

            if ($parts.Count -eq 3) {
                $categoryKey = $container.Keys |
                    Where-Object { [string]$_ -ieq $parts[1] } |
                    Select-Object -First 1

                if ($null -eq $categoryKey -or $container[$categoryKey] -isnot [System.Collections.IDictionary]) {
                    throw "InputData item $index is missing the '$($parts[0]).$($parts[1])' hashtable."
                }

                $container = $container[$categoryKey]
            }

            $countKey = $container.Keys |
                Where-Object { [string]$_ -ieq 'Count' } |
                Select-Object -First 1

            if ($null -eq $countKey) {
                throw "InputData item $index is missing '$countPath'."
            }

            $count = [decimal]0
            if (-not [decimal]::TryParse(
                    [string]$container[$countKey],
                    [Globalization.NumberStyles]::Number,
                    [Globalization.CultureInfo]::InvariantCulture,
                    [ref]$count
                ) -or $count -lt 0) {
                throw "InputData item $index '$countPath' must be a non-negative number."
            }

            $counts[$countPath] = $count
        }

        $snapshots.Add([pscustomobject]@{
            DateTime = $date
            FQDN = [string]$valuesByName.FQDN
            Counts = $counts
        })
        $index++
    }

    $snapshots = @($snapshots | Sort-Object DateTime)
    $sameDay = ($snapshots.DateTime | ForEach-Object Date) | Select-Object -Unique
    $timeLabels = @(
        foreach ($snapshot in $snapshots) {
            if (@($sameDay).Count -eq 1) {
                $snapshot.DateTime.ToString('HH:mm', [Globalization.CultureInfo]::InvariantCulture)
            }
            else {
                $snapshot.DateTime.ToString('MM-dd HH:mm', [Globalization.CultureInfo]::InvariantCulture)
            }
        }
    )

    $panelSpecs = @(
        [pscustomobject]@{
            Title = 'System events'
            Series = @(
                [pscustomobject]@{ Name = 'Error'; Key = 'System.Error.Count'; Color = '#c0392b' }
                [pscustomobject]@{ Name = 'Warning'; Key = 'System.Warning.Count'; Color = '#e67e22' }
                [pscustomobject]@{ Name = 'Information'; Key = 'System.Information.Count'; Color = '#2980b9' }
            )
        }
        [pscustomobject]@{
            Title = 'Application events'
            Series = @(
                [pscustomobject]@{ Name = 'Error'; Key = 'Application.Error.Count'; Color = '#c0392b' }
                [pscustomobject]@{ Name = 'Warning'; Key = 'Application.Warning.Count'; Color = '#e67e22' }
                [pscustomobject]@{ Name = 'Information'; Key = 'Application.Information.Count'; Color = '#2980b9' }
            )
        }
        [pscustomobject]@{
            Title = 'Security events'
            Series = @(
                [pscustomobject]@{ Name = 'Security'; Key = 'Security.Count'; Color = '#7040a0' }
            )
        }
    )

    $panelHeight = ($Height - 64) / 3
    $left = 78
    $right = 28
    $plotWidth = $Width - $left - $right
    $plotHeight = $panelHeight - 92
    $svg = [System.Text.StringBuilder]::new()
    [void]$svg.AppendLine("<svg xmlns='http://www.w3.org/2000/svg' width='$Width' height='$Height' viewBox='0 0 $Width $Height'>")
    [void]$svg.AppendLine("<rect width='100%' height='100%' fill='white'/>")

    $computerNames = @($snapshots.FQDN | Where-Object { $_ } | Select-Object -Unique)
    $subtitle = if ($computerNames.Count -eq 1) { $computerNames[0] } else { 'Event counts by computer' }
    [void]$svg.AppendLine("<text x='$left' y='30' font-family='Segoe UI,Arial,sans-serif' font-size='20' font-weight='bold'>Windows event counts</text>")
    [void]$svg.AppendLine("<text x='$left' y='50' font-family='Segoe UI,Arial,sans-serif' font-size='12' fill='#555'>$([System.Net.WebUtility]::HtmlEncode($subtitle))</text>")

    for ($panelIndex = 0; $panelIndex -lt $panelSpecs.Count; $panelIndex++) {
        $panel = $panelSpecs[$panelIndex]
        $panelTop = 64 + ($panelIndex * $panelHeight)
        $plotTop = $panelTop + 40
        $plotBottom = $plotTop + $plotHeight
        $seriesValues = @(
            foreach ($series in $panel.Series) {
                foreach ($snapshot in $snapshots) {
                    $snapshot.Counts[$series.Key]
                }
            }
        )
        $axisMaximum = [decimal](($seriesValues | Measure-Object -Maximum).Maximum)
        if ($axisMaximum -le 0) {
            $axisMaximum = 1
        }

        [void]$svg.AppendLine("<text x='$left' y='$($panelTop + 18)' font-family='Segoe UI,Arial,sans-serif' font-size='15' font-weight='bold'>$($panel.Title)</text>")

        for ($tick = 0; $tick -le 4; $tick++) {
            $value = $axisMaximum * $tick / 4
            $y = $plotBottom - ($plotHeight * $tick / 4)
            $yText = [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:0.##}', $y)
            $valueText = [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:0.##}', $value)
            [void]$svg.AppendLine("<line x1='$left' y1='$yText' x2='$($left + $plotWidth)' y2='$yText' stroke='#ddd' stroke-width='1'/>")
            [void]$svg.AppendLine("<text x='$($left - 10)' y='$([string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:0.##}', ($y + 4)))' text-anchor='end' font-family='Segoe UI,Arial,sans-serif' font-size='10' fill='#555'>$valueText</text>")
        }

        [void]$svg.AppendLine("<line x1='$left' y1='$plotTop' x2='$left' y2='$plotBottom' stroke='#555'/>")
        [void]$svg.AppendLine("<line x1='$left' y1='$plotBottom' x2='$($left + $plotWidth)' y2='$plotBottom' stroke='#555'/>")

        for ($seriesIndex = 0; $seriesIndex -lt $panel.Series.Count; $seriesIndex++) {
            $series = $panel.Series[$seriesIndex]
            $points = [System.Collections.Generic.List[string]]::new()

            for ($pointIndex = 0; $pointIndex -lt $snapshots.Count; $pointIndex++) {
                $x = if ($snapshots.Count -eq 1) {
                    $left + ($plotWidth / 2)
                }
                else {
                    $left + ($plotWidth * $pointIndex / ($snapshots.Count - 1))
                }
                $count = $snapshots[$pointIndex].Counts[$series.Key]
                $y = $plotBottom - ($plotHeight * [double]$count / [double]$axisMaximum)
                $xText = [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:0.##}', $x)
                $yText = [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:0.##}', $y)
                $points.Add("$xText,$yText")

                $countText = [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:0.##}', $count)
                [void]$svg.AppendLine("<circle cx='$xText' cy='$yText' r='4' fill='$($series.Color)'><title>$($series.Name): $countText at $($timeLabels[$pointIndex])</title></circle>")
            }

            if ($points.Count -gt 1) {
                [void]$svg.AppendLine("<polyline points='$([string]::Join(' ', $points))' fill='none' stroke='$($series.Color)' stroke-width='2'/>")
            }

            $legendX = $left + ($seriesIndex * 150)
            [void]$svg.AppendLine("<line x1='$legendX' y1='$($panelTop + 30)' x2='$($legendX + 18)' y2='$($panelTop + 30)' stroke='$($series.Color)' stroke-width='3'/>")
            [void]$svg.AppendLine("<text x='$($legendX + 24)' y='$($panelTop + 34)' font-family='Segoe UI,Arial,sans-serif' font-size='11'>$($series.Name)</text>")
        }

        $labelInterval = [math]::Max(1, [math]::Ceiling($snapshots.Count / 8))
        for ($pointIndex = 0; $pointIndex -lt $snapshots.Count; $pointIndex++) {
            if (($pointIndex % $labelInterval) -ne 0 -and $pointIndex -ne ($snapshots.Count - 1)) {
                continue
            }

            $x = if ($snapshots.Count -eq 1) {
                $left + ($plotWidth / 2)
            }
            else {
                $left + ($plotWidth * $pointIndex / ($snapshots.Count - 1))
            }
            $xText = [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:0.##}', $x)
            $label = [System.Net.WebUtility]::HtmlEncode($timeLabels[$pointIndex])
            [void]$svg.AppendLine("<text x='$xText' y='$($plotBottom + 18)' text-anchor='middle' font-family='Segoe UI,Arial,sans-serif' font-size='10' fill='#555'>$label</text>")
        }
    }

    [void]$svg.AppendLine('</svg>')

    $nativeSvgPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($SvgPath)
    $outputDirectory = [System.IO.Path]::GetDirectoryName($nativeSvgPath)
    if ($outputDirectory) {
        [void][System.IO.Directory]::CreateDirectory($outputDirectory)
    }

    [System.IO.File]::WriteAllText(
        $nativeSvgPath,
        $svg.ToString(),
        [System.Text.UTF8Encoding]::new($false)
    )

    Write-Verbose "Wrote event summary SVG to '$nativeSvgPath'."
    Get-Item -LiteralPath $nativeSvgPath
}
