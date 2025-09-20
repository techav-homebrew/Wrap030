$file = "AsmMandelbrotANSI"
$fileOut = "FPBRTCLR.BAS"

# assemble to S-Record
..\..\Utilities\vasm\vasmm68k_mot.exe -Fsrec -L "$($file).L68" -o "$($file).S68" -m68030 -m68882 -s28 -exec=start "$($file).X68"

$filedat = Get-Content -Path "$($file).S68"

$lineNum = 1000

$pgm  = 'NEW' + "`r`n"
$pgm += "5 REM $($file) `r`n" 
$pgm += '10 PRINT "LOADING ..."' + "`r`n"
$pgm += '20 RESTORE ' + "$($lineNum)`r`n"
$pgm += '30 READ by' + "`r`n"
$pgm += '40 DO' + "`r`n"
$pgm += '50 ca$ = ca$ + CHR$(by)' + "`r`n"
$pgm += '60 READ by' + "`r`n"
$pgm += '70 LOOP UNTIL by = -1' + "`r`n"
$pgm += '80 PRINT "STARTING ... "' + "`r`n"
$pgm += '90 CALL(SADD(ca$))' + "`r`n"
$pgm += '100 END'

Write-Output "$($pgm)" | Out-File "$($fileOut)"

foreach ($line in $filedat)
{
    if( $line.StartsWith("S2")) 
    {
        $count = [System.Convert]::ToInt32($line.Substring(2,2),16)
        $data = $line.Substring(10,(($count-4)*2))
        # write-host $data
        $pattern = "([0-9A-F][0-9A-F])"
        $basicLine = ""
        Select-String $pattern -input $data -AllMatches | foreach {$basicLine += "$" + $_.matches.Value}
        $basicLine = $basicLine.Replace(" ",",$")
        if ($basicLine.Length -gt 64)
        {
            # split up the line
            $line1 = $basicLine.Substring(0,63)
            $line2 = $basicLine.Substring(64,$basicLine.Length-64)
            Write-Output  "$($lineNum) DATA $($line1)" | Out-File "$($fileOut)" -append
            $lineNum += 10
            Write-Output  "$($lineNum) DATA $($line2)" | Out-File "$($fileOut)" -append
            $lineNum += 10
        }
        else
        {
            Write-Output  "$($lineNum) DATA $($basicLine)" | Out-File "$($fileOut)" -append
            $lineNum += 10
        }
    }
}

# add termination marker to end of data
Write-Output "$($lineNum) DATA -1" | Out-File "$($fileOut)" -append
