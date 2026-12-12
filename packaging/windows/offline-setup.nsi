Unicode true
RequestExecutionLevel user
ManifestDPIAware true
SetCompressor /SOLID lzma

!include "MUI2.nsh"
!include "x64.nsh"

!define APP "Horizon Offline Edition"
!define UNINSTALL_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\HorizonOfflineEdition"

Name "${APP}"
OutFile "${PAYLOAD}\Horizon-Offline-Setup-x64.exe"
InstallDir "$LOCALAPPDATA\Programs\${APP}"
InstallDirRegKey HKCU "${UNINSTALL_KEY}" "InstallLocation"
!define MUI_ICON "packaging\icons\horizon.ico"
!define MUI_UNICON "packaging\icons\horizon.ico"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Spanish"

Var LauncherData
Var GameVersion

Function .onInit
  ${IfNot} ${RunningX64}
    MessageBox MB_ICONSTOP "Este instalador requiere Windows de 64 bits." /SD IDOK
    SetErrorLevel 1
    Abort
  ${EndIf}
FunctionEnd

Section "Instalar"
  SetShellVarContext current
  StrCpy $LauncherData "$LOCALAPPDATA\${APP}\Launcher"
  StrCpy $GameVersion "$LauncherData\versions\developer-${REVISION}"
  System::Call 'kernel32::SetEnvironmentVariableW(w "HORIZON_LAUNCHER_HOME", w "$LauncherData") i .r0'
  StrCmp $0 0 failed
  System::Call 'kernel32::SetEnvironmentVariableW(w "HORIZON_HOME", w "$LOCALAPPDATA\${APP}\Game") i .r0'
  StrCmp $0 0 failed
  System::Call 'kernel32::SetEnvironmentVariableW(w "HORIZON_LAUNCHER_NO_SELF_UPDATE", w "1") i .r0'
  StrCmp $0 0 failed

  ClearErrors
  SetOutPath "$INSTDIR"
  File "${PAYLOAD}\horizon-launcher.exe"
  File /oname=Abrir-Horizon.cmd "packaging\windows\offline-launch.cmd"
  IfErrors failed

  IfFileExists "$GameVersion\.installed" profile
  ClearErrors
  SetOutPath "$GameVersion"
  File /r "${PAYLOAD}\game\*"
  IfErrors failed
  FileOpen $0 "$GameVersion\.installed" w
  IfErrors failed
  FileClose $0

profile:
  IfFileExists "$LauncherData\instances.json" shortcuts
  ExecWait '"$INSTDIR\horizon-launcher.exe" instance local-profile horizon Player' $0
  IfErrors failed
  StrCmp $0 0 +2
  Goto failed

shortcuts:
  ExecWait '"$INSTDIR\horizon-launcher.exe" instance version horizon developer-${REVISION}' $0
  IfErrors failed
  StrCmp $0 0 +2
  Goto failed

  ClearErrors
  SetOutPath "$INSTDIR"
  WriteUninstaller "$INSTDIR\Desinstalar.exe"
  IfErrors failed
  CreateShortCut "$SMPROGRAMS\${APP}.lnk" "$INSTDIR\Abrir-Horizon.cmd" "" "$INSTDIR\horizon-launcher.exe"
  IfErrors failed
  WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayName" "${APP}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "UninstallString" '"$INSTDIR\Desinstalar.exe"'
  Goto done

failed:
  SetErrorLevel 1
  Abort "La instalación se interrumpió. Cierra Horizon Offline Edition y vuelve a ejecutar el instalador."
done:
SectionEnd

Section "Uninstall"
  SetShellVarContext current
  Delete "$SMPROGRAMS\${APP}.lnk"
  Delete "$INSTDIR\Abrir-Horizon.cmd"
  Delete "$INSTDIR\horizon-launcher.exe"
  Delete "$INSTDIR\Desinstalar.exe"
  RMDir "$INSTDIR"
  DeleteRegKey HKCU "${UNINSTALL_KEY}"
SectionEnd
