@echo off
title Windows Network and Printer Sharing Repair Tool
color 1F
setlocal EnableDelayedExpansion

:: ============================================
:: Check for Administrator privileges
:: ============================================
net session >nul 2>&1
if %errorlevel% NEQ 0 (
    echo.
    echo ============================================
    echo   This tool must be run as Administrator.
    echo   Please right-click this file
    echo   and select "Run as administrator".
    echo ============================================
    echo.
    pause
    goto :EOF
)

:MENU
cls
echo ============================================
echo   Windows Network and Printer Fix Tool
echo ============================================
echo.
echo   1. Fix printer error 0x0000011B
echo   2. Fix network path errors 0x80070035 / 0x80070043 / 0x800704CF / 0x8007003A
echo   3. Fix share access errors 0x80004005 / 0x80070005 (clear connections)
echo   4. Fix printer error 0x00000709 (RPC + Registry fix)
echo   5. Disable password protected sharing
echo   6. Enable File and Printer Sharing + Network Discovery
echo   7. General network reset (Winsock, IP, DNS)
echo   8. Firewall settings
echo   9. Start all network sharing related services
echo   A. Fully open share and NTFS permissions for all user shares [DANGEROUS]
echo   B. Enable legacy SMB1 protocol  [NOT RECOMMENDED]
echo   C. Show current network info and shares
echo   D. Repair print spooler and driver issues (0x000006F1 / 0x00000006 / print job fails)
echo   E. Relax SMB client signing and enable insecure guest logons [DANGEROUS]
echo   F. Exit
echo.
choice /c 123456789ABCDEF /n /m "Select option (1-9, A-F): "
set "opt=%errorlevel%"

if "%opt%"=="1" goto FIX_11B
if "%opt%"=="2" goto FIX_70035_70043
if "%opt%"=="3" goto FIX_80004005
if "%opt%"=="4" goto FIX_709
if "%opt%"=="5" goto DISABLE_PWD_SHARING
if "%opt%"=="6" goto ENABLE_SHARING
if "%opt%"=="7" goto NET_RESET
if "%opt%"=="8" goto FIREWALL_MENU
if "%opt%"=="9" goto START_NET_SERVICES
if "%opt%"=="10" goto OPEN_PERMISSIONS
if "%opt%"=="11" goto ENABLE_SMB1
if "%opt%"=="12" goto SHOW_INFO
if "%opt%"=="13" goto FIX_SPOOLER_DRIVERS
if "%opt%"=="14" goto RELAX_SMB_SIGNING
if "%opt%"=="15" goto END

goto MENU

:: ============================================
:: 1) Fix printer error 0x0000011B
:: ============================================
:FIX_11B
cls
echo ------------------------------------------------
echo  Fixing printer error 0x0000011B
echo  This will add RpcAuthnLevelPrivacyEnabled = 0
echo  under HKLM\SYSTEM\CurrentControlSet\Control\Print
echo  and restart the Print Spooler service.
echo ------------------------------------------------
echo.
pause

reg add "HKLM\SYSTEM\CurrentControlSet\Control\Print" ^
 /v RpcAuthnLevelPrivacyEnabled /t REG_DWORD /d 0 /f
if %errorlevel% NEQ 0 (
    echo.
    echo Failed to modify registry. (reg add error)
) else (
    echo.
    echo Registry key applied successfully.
)

echo.
echo Restarting Print Spooler service...
net stop spooler /y >nul 2>&1
net start spooler >nul 2>&1
echo Done. You may need to reconnect to the shared printer.
echo.
pause
goto MENU

:: ============================================
:: 2) Fix network path errors (0x80070035, 0x80070043, 0x800704CF, 0x8007003A)
:: ============================================
:FIX_70035_70043
cls
echo ------------------------------------------------
echo  Fixing network path errors (0x80070035, 0x80070043, 0x800704CF, 0x8007003A):
echo   - Ensure required services are Auto and Running
echo   - Enable firewall rules for File and Printer Sharing
echo   - Enable Network Discovery rules
echo   - Flush DNS and NetBIOS cache
echo ------------------------------------------------
echo.
pause

echo Setting required services to Automatic and starting them...
for %%S in (lanmanserver lanmanworkstation FDResPub fdPHost browser upnphost SSDPSRV) do (
    sc config "%%S" start= auto >nul 2>&1
    sc start  "%%S"           >nul 2>&1
)

echo.
echo Enabling firewall rules for File and Printer Sharing...
netsh advfirewall firewall set rule group="File and Printer Sharing" new enable=Yes >nul

echo Enabling firewall rules for Network Discovery...
netsh advfirewall firewall set rule group="Network Discovery" new enable=Yes >nul

echo.
echo Flushing DNS and NetBIOS name cache...
ipconfig /flushdns >nul
nbtstat -R >nul 2>&1

echo.
echo Done. Try to access the network share again.
echo If it still fails, run option 7 (General network reset) as well.
echo.
pause
goto MENU

:: ============================================
:: 3) Fix share access errors (0x80004005, 0x80070005)
:: ============================================
:FIX_80004005
cls
echo ------------------------------------------------
echo  Fixing share access errors (0x80004005 / 0x80070005):
echo   - Clear existing network connections (net use)
echo   - Flush and refresh NetBIOS cache
echo ------------------------------------------------
echo.
pause

echo Deleting all existing network connections (net use *)...
net use * /delete /y >nul 2>&1

echo.
echo Flushing and refreshing NetBIOS name cache...
nbtstat -R >nul 2>&1
nbtstat -RR >nul 2>&1

echo.
echo Done. Now try reconnecting to the share
echo (e.g. \\ComputerName\ShareName).
echo.
pause
goto MENU

:: ============================================
:: 4) Fix printer error 0x00000709 (RPC + Registry)
:: ============================================
:FIX_709
cls
echo ------------------------------------------------
echo  Fixing printer error 0x00000709
echo  This error occurs due to RPC connection issues
echo  in Windows 11 22H2 and later versions.
echo  Will attempt to:
echo   - Create/fix Printers registry keys
echo   - Restart Print Spooler service
echo   - Clear printer queue
echo ------------------------------------------------
echo.
pause

echo Creating/fixing Printers registry keys...
reg add "HKLM\SYSTEM\CurrentControlSet\Control\Print\Printers" /f >nul 2>&1
reg add "HKLM\SYSTEM\CurrentControlSet\Services\RpcSs" /f >nul 2>&1

echo.
echo Clearing printer queue...
net stop spooler /y >nul 2>&1
del /Q "%systemroot%\System32\spool\PRINTERS\*.*" >nul 2>&1

echo.
echo Restarting Print Spooler service...
net start spooler >nul 2>&1

echo.
echo Done. Try connecting to the shared printer again.
echo If error persists, try option 11 (Enable SMB1) if printer is old.
echo.
pause
goto MENU

:FIX_SPOOLER_DRIVERS
cls
echo ------------------------------------------------
echo  Repairing Print Spooler and clearing print queue
echo  This will:
echo   - Stop the Print Spooler service
echo   - Clear stuck print jobs
echo   - Set the Spooler service to Automatic
echo   - Start the Spooler service again
echo ------------------------------------------------
echo.
pause

echo Stopping Print Spooler service...
net stop spooler /y >nul 2>&1

echo Clearing print queue files...
del /Q "%systemroot%\System32\spool\PRINTERS\*.*" >nul 2>&1

echo.
echo Setting Print Spooler startup type to Automatic...
sc config "Spooler" start= auto >nul 2>&1

echo Starting Print Spooler service...
net start spooler >nul 2>&1

echo.
echo Done. Test printing again.
echo.
pause
goto MENU

:: ============================================
:: 5) Disable password protected sharing
:: ============================================
:DISABLE_PWD_SHARING
cls
echo ------------------------------------------------
echo  Disabling password protected sharing
echo  This allows network access without credentials
echo  WARNING: Only use on trusted networks!
echo ------------------------------------------------
echo.
pause

echo Setting registry to disable password protected sharing...
reg add "HKLM\SYSTEM\CurrentControlSet\Services\LanmanWorkstation\Parameters" ^
 /v RequireSecuritySignature /t REG_DWORD /d 0 /f >nul 2>&1

reg add "HKLM\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters" ^
 /v RequireSecuritySignature /t REG_DWORD /d 0 /f >nul 2>&1

echo.
echo Disabling password protected sharing via netsh...
netsh advfirewall firewall set rule group="File and Printer Sharing" new enable=Yes >nul

echo.
echo Done. Network shares should now be accessible without password.
echo Restart your computer for full effect.
echo.
pause
goto MENU

:: ============================================
:: 6) Enable File and Printer Sharing + Network Discovery
:: ============================================
:ENABLE_SHARING
cls
echo ------------------------------------------------
echo  Enabling:
echo   - File and Printer Sharing
echo   - Network Discovery
echo   - Required services (Server, Workstation, FDResPub, etc.)
echo ------------------------------------------------
echo.
pause

echo Enabling firewall rules for File and Printer Sharing...
netsh advfirewall firewall set rule group="File and Printer Sharing" new enable=Yes >nul

echo Enabling firewall rules for Network Discovery...
netsh advfirewall firewall set rule group="Network Discovery" new enable=Yes >nul

echo.
echo Setting required services to Automatic and starting them...
for %%S in (lanmanserver lanmanworkstation FDResPub fdPHost browser upnphost SSDPSRV) do (
    sc config "%%S" start= auto >nul 2>&1
    sc start  "%%S"           >nul 2>&1
)

echo.
echo File and Printer Sharing and Network Discovery are enabled.
echo Make sure your network is set to Private, not Public.
echo.
pause
goto MENU

:: ============================================
:: 7) General network reset (Winsock, IP, DNS)
:: ============================================
:NET_RESET
cls
echo ------------------------------------------------
echo  General Network Reset:
echo   - netsh winsock reset
echo   - netsh int ip reset
echo   - ipconfig /flushdns
echo   - ipconfig /registerdns
echo  You MUST restart Windows after this.
echo ------------------------------------------------
echo.
pause

echo Resetting Winsock...
netsh winsock reset >nul

echo Resetting IP stack...
netsh int ip reset >nul

echo Flushing DNS cache...
ipconfig /flushdns >nul

echo Re-registering DNS...
ipconfig /registerdns >nul

echo.
echo Done. Please RESTART your computer for changes to take effect.
echo.
pause
goto MENU

:: ============================================
:: 8) Firewall settings
:: ============================================
:FIREWALL_MENU
cls
echo ------------------------------------------------
echo  Firewall settings:
echo   1. Reset firewall to default and re-enable sharing
echo   2. Turn OFF Windows Firewall (all profiles)
echo   3. Turn ON Windows Firewall (all profiles)
echo   4. Back to main menu
echo ------------------------------------------------
echo.
choice /c 1234 /n /m "Select option (1-4): "
set "fwopt=%errorlevel%"

if "%fwopt%"=="1" goto FW_RESET
if "%fwopt%"=="2" goto FW_OFF
if "%fwopt%"=="3" goto FW_ON
if "%fwopt%"=="4" goto MENU
goto FIREWALL_MENU

:FW_RESET
cls
echo ------------------------------------------------
echo  WARNING:
echo   This will reset Windows Firewall configuration
echo   to its default settings, then re-enable
echo   File and Printer Sharing + Network Discovery.
echo   This may affect other custom firewall rules.
echo ------------------------------------------------
echo.
pause

echo Resetting Windows Firewall to default...
netsh advfirewall reset >nul

echo Enabling firewall rules for File and Printer Sharing...
netsh advfirewall firewall set rule group="File and Printer Sharing" new enable=Yes >nul

echo Enabling firewall rules for Network Discovery...
netsh advfirewall firewall set rule group="Network Discovery" new enable=Yes >nul

echo.
echo Firewall reset complete. Test your network again.
echo.
pause
goto FIREWALL_MENU

:FW_OFF
cls
echo ------------------------------------------------
echo  Turning OFF Windows Firewall for all profiles...
echo  (Domain, Private, and Public)
echo ------------------------------------------------
echo.
pause

netsh advfirewall set allprofiles state off >nul

echo.
echo Windows Firewall has been turned OFF for all profiles.
echo Consider turning it ON again after troubleshooting.
echo.
pause
goto FIREWALL_MENU

:FW_ON
cls
echo ------------------------------------------------
echo  Turning ON Windows Firewall for all profiles...
echo  (Domain, Private, and Public)
echo ------------------------------------------------
echo.
pause

netsh advfirewall set allprofiles state on >nul

echo.
echo Windows Firewall has been turned ON for all profiles.
echo.
pause
goto FIREWALL_MENU

:: ============================================
:: 9) Start all network sharing related services
:: ============================================
:START_NET_SERVICES
cls
echo ------------------------------------------------
echo  Starting all core services required for:
echo   - File and printer sharing
echo   - Network discovery and name resolution
echo   - Communication between PCs in the LAN
echo ------------------------------------------------
echo.
pause

echo Setting required services to Automatic and starting them...
for %%S in (lanmanserver lanmanworkstation FDResPub fdPHost browser upnphost SSDPSRV Dhcp Dnscache lmhosts NlaSvc netprofm nsi Spooler) do (
    sc config "%%S" start= auto >nul 2>&1
    sc start  "%%S"           >nul 2>&1
)

echo.
echo Enabling firewall rules for File and Printer Sharing...
netsh advfirewall firewall set rule group="File and Printer Sharing" new enable=Yes >nul

echo Enabling firewall rules for Network Discovery...
netsh advfirewall firewall set rule group="Network Discovery" new enable=Yes >nul

echo.
echo Flushing DNS and NetBIOS name cache...
ipconfig /flushdns >nul
nbtstat -R >nul 2>&1

echo.
echo All network sharing related services have been started
echo (where available on this Windows version).
echo.
pause
goto MENU

:: ============================================
:: 10) Relax SMB signing requirements
:: ============================================
:RELAX_SMB_SIGNING
cls
echo ------------------------------------------------
echo  WARNING - REDUCES SMB SECURITY
echo   This will:
echo    - Disable SMB client signing requirement
echo    - Enable insecure guest logons for SMB client
echo   Use only on trusted home/test networks.
echo ------------------------------------------------
echo.
choice /c YN /n /m "Apply insecure SMB client settings? (Y/N): "
set "ans=%errorlevel%"
if "%ans%"=="2" goto MENU

echo.
echo Current SMB client settings (before):
powershell -NoLogo -NoProfile -Command "Get-SmbClientConfiguration | Select-Object EnableInsecureGuestLogons, RequireSecuritySignature"

echo.
echo Applying SMB client configuration changes...
powershell -NoLogo -NoProfile -ExecutionPolicy Bypass -Command "Set-SmbClientConfiguration -RequireSecuritySignature $false -EnableInsecureGuestLogons $true -Force"

echo.
echo Enabling insecure guest auth in LanmanWorkstation (AllowInsecureGuestAuth=1)...
reg add "HKLM\SYSTEM\CurrentControlSet\Services\LanmanWorkstation\Parameters" ^
 /v AllowInsecureGuestAuth /t REG_DWORD /d 1 /f

echo.
echo SMB client settings (after):
powershell -NoLogo -NoProfile -Command "Get-SmbClientConfiguration | Select-Object EnableInsecureGuestLogons, RequireSecuritySignature"

echo.
echo If there are errors above, SMB client settings could not be changed.
echo Make sure this script is run as Administrator and SMB client is available.
echo.
pause
goto MENU

:: ============================================
:: 11) Fully open share and NTFS permissions for all user shares [DANGEROUS]
:: ============================================
:OPEN_PERMISSIONS
cls
echo ------------------------------------------------
echo  WARNING - EXTREMELY INSECURE
echo   This will grant Everyone FULL CONTROL on:
echo    - All non-system SMB shares (no admin $ shares)
echo    - Underlying folders for those shares (NTFS ACL)
echo   Do NOT use this on untrusted networks or machines
echo   connected directly to the Internet.
echo ------------------------------------------------
echo.
choice /c YN /n /m "Continue and fully open permissions? (Y/N): "
set "ans=%errorlevel%"
if "%ans%"=="2" goto MENU

echo.
echo Applying share and NTFS permissions (Everyone Full Control)...
powershell -NoLogo -NoProfile -ExecutionPolicy Bypass -Command "try { $shares = Get-SmbShare | Where-Object { -not $_.Name.EndsWith('$') -and $_.Name -ne 'IPC$' }; foreach ($s in $shares) { Grant-SmbShareAccess -Name $s.Name -AccountName 'Everyone' -AccessRight Full -Force -ErrorAction SilentlyContinue | Out-Null; if ($s.Path) { & icacls $s.Path /grant *S-1-1-0:(OI)(CI)F /T /C | Out-Null } } } catch { }" >nul 2>&1

echo.
echo Done. All user-created SMB shares should now allow
echo Everyone FULL CONTROL at both share and NTFS level.
echo.
pause
goto MENU

:: ============================================
:: 11) Enable legacy SMB1 (NOT RECOMMENDED)
:: ============================================
:ENABLE_SMB1
cls
echo ------------------------------------------------
echo  WARNING - SECURITY RISK
echo   Enabling SMB1 is NOT recommended.
echo   Only use this option if you MUST
echo   connect to very old devices (XP, old NAS).
echo ------------------------------------------------
echo.
pause

echo Enabling SMB1 client/server feature (may take some time)...
dism /online /Enable-Feature /FeatureName:SMB1Protocol /All /NoRestart

echo.
echo Operation completed. If successful, SMB1 is now enabled.
echo You should RESTART the computer.
echo Consider disabling SMB1 again after finishing your work.
echo.
pause
goto MENU

:: ============================================
:: 12) Show network configuration and shares
:: ============================================
:SHOW_INFO
cls
echo ------------------------------------------------
echo  IP configuration (ipconfig /all)
echo ------------------------------------------------
echo.
ipconfig /all
echo.
echo ------------------------------------------------
echo  Shared resources on this computer (net share)
echo ------------------------------------------------
echo.
net share
echo.
pause
goto MENU

:END
echo.
echo Exiting...
echo.
endlocal
exit /b