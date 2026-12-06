Function Set-Path{
        


        $path = @{

            'homeDir'    = @{ FolderFullName = "FileSystem::$env:SYSTEMDRIVE\SCRIPTS\Get-WinEventLogParallel" }

        }
        
        $path += @{

            'logDir'     = @{ FolderFullName= Join-Path $path.homeDir.folderfullname "Log" }
		    'dataDir'    = @{ FolderFullName = Join-Path $path.homeDir.folderfullname "cliXML" }
		    'CsvDir'     = @{ FolderFullName = Join-Path $path.homeDir.folderfullname "CSV" }
		    'GraphDir'   = @{ FolderFullName = Join-Path $path.homeDir.folderfullname "Graph" }
		    'zipDir'     = @{ FolderFullName = Join-Path $path.homeDir.folderfullname "Archive" }
		    'SummaryDir' = @{ FolderFullName = Join-Path $path.homeDir.folderfullname "Summary" }
		    'SecDir'     = @{ FolderFullName = Join-Path $path.homeDir.folderfullname "SecurityRisk" }
            'Testolle'   = @{ FolderFullName = Join-Path $path.homeDir.folderfullname "Testolle" }

        }

    RETURN $path 

}