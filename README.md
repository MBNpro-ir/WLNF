# Windows Local Network Fixer (WLNF)

A simple Batch tool for Windows that uses a step-by-step menu to troubleshoot and quickly fix common local network (LAN) issues, file/printer sharing problems, and network printer errors.  
This script bundles multiple common repairs in one place (services, firewall rules, DNS/NetBIOS cleanup, some printer-related registry changes, and network settings resets).

## What does this project do?

WLNF provides a ready-to-use repair menu and applies the required changes using built-in Windows tools such as `netsh`, `sc`, `ipconfig`, `reg`, `dism`, and PowerShell.  
It requires Administrator privileges to run, and if it’s not launched as admin, it will display an error message automatically.

## Features (menu options)

- Fix printer error **0x0000011B** by setting `RpcAuthnLevelPrivacyEnabled=0` and restarting the Print Spooler service. [web:16][web:20][web:24]
- Fix network path errors **0x80070035 / 0x80070043 / 0x800704CF / 0x8007003A** by starting required services, enabling firewall rule groups (File and Printer Sharing / Network Discovery), and flushing DNS and NetBIOS
- Fix share access errors such as **0x80004005 / 0x80070005** by removing previous connections (`net use * /delete`) and refreshing the NetBIOS cache
- Fix printer error **0x00000709** (RPC actions + registry preparation + clearing the print queue and restarting Spooler)
- Disable Password Protected Sharing (only for secure/trusted networks)
- Enable File and Printer Sharing + Network Discovery (services + firewall)
- Full network reset (Winsock/IP/DNS) and notifying that a restart is required afterward
- Firewall menu: reset to defaults, turn firewall off/on (all profiles)
- Start services related to sharing and networking (such as Server/Workstation/Discovery/DHCP/DNS/Spooler, etc.)
- Advanced/**dangerous** options: fully open Share and NTFS permissions, enable SMB1, and reduce SMB Client Signing strictness and enable insecure Guest Logon

## Requirements

- Windows + Administrator access (the script checks privilege level using `net session`)
- Some options require PowerShell (SMB and permissions settings)

## How to use

1. Download/clone the repository
2. Right-click `sharefix.bat` and choose **Run as administrator**
3. Select the appropriate option and follow the prompts
4. If you run the network reset option, make sure to restart Windows

## Important security notes

Some options intentionally reduce security and are labeled in the menu as **DANGEROUS** or **NOT RECOMMENDED**.  
For example, SMB1 is old and high-risk, and you should only enable it temporarily if you truly need it for very old devices. [web:18][web:30]  
Also, the 0x0000011B fix (changing `RpcAuthnLevelPrivacyEnabled`) can lower protection, so only apply it on trusted networks and revert it when it’s no longer needed. [web:24][web:20]

## Disclaimer

This tool makes changes to services, firewall settings, the registry, and network configuration.  
Use it at your own risk, and it’s recommended to create a restore point before using advanced options.
