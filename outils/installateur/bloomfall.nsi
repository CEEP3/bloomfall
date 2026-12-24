; L'installateur Windows de Bloomfall (NSIS). Fabriqué par le Dockerfile :
;   makensis -INPUTCHARSET UTF8 -DVERSION=1.4 -DVERSION4=1.4.0.0 -DJEU=/chemin/Bloomfall.exe -DSORTIE=/chemin/Bloomfall-Installer.exe bloomfall.nsi
; Sans droits administrateur : tout va dans le compte de la personne. Les parties enregistrées
; (%APPDATA%\Godot\app_userdata\Bloomfall) ne sont jamais touchées, ni à la mise à jour ni à la désinstallation.
Unicode true
SetCompressor /SOLID lzma
SetCompressorDictSize 32
ManifestDPIAware true
RequestExecutionLevel user

!include MUI2.nsh
!include LogicLib.nsh
!include Sections.nsh

!define CLE "Software\CEEP3\Bloomfall"
!define CLE_WINDOWS "Software\Microsoft\Windows\CurrentVersion\Uninstall\Bloomfall"

Name "Bloomfall"
OutFile "${SORTIE}"
InstallDir "$LOCALAPPDATA\Programs\Bloomfall"
InstallDirRegKey HKCU "${CLE}" "Dossier"
BrandingText "Bloomfall ${VERSION} · CEEP3 Studio"

VIProductVersion "${VERSION4}"
VIAddVersionKey /LANG=1036 "ProductName" "Bloomfall"
VIAddVersionKey /LANG=1036 "FileDescription" "Installateur de Bloomfall"
VIAddVersionKey /LANG=1036 "CompanyName" "CEEP3 Studio"
VIAddVersionKey /LANG=1036 "LegalCopyright" "CEEP3 Studio"
VIAddVersionKey /LANG=1036 "FileVersion" "${VERSION}"
VIAddVersionKey /LANG=1036 "ProductVersion" "${VERSION}"

!define MUI_ICON "..\icone\bloomfall.ico"
!define MUI_UNICON "..\icone\bloomfall.ico"
!define MUI_WELCOMEFINISHPAGE_BITMAP "cote.bmp"
!define MUI_UNWELCOMEFINISHPAGE_BITMAP "cote.bmp"
!define MUI_HEADERIMAGE
!define MUI_HEADERIMAGE_RIGHT
!define MUI_HEADERIMAGE_BITMAP "entete.bmp"
!define MUI_HEADERIMAGE_UNBITMAP "entete.bmp"
!define MUI_ABORTWARNING

!define MUI_WELCOMEPAGE_TITLE "Bienvenue dans Bloomfall"
!define MUI_WELCOMEPAGE_TEXT "Une planète morte t'attend, et tu as un arrosoir.$\r$\n$\r$\nCe programme installe Bloomfall ${VERSION} sur ton PC. Si le jeu est déjà installé, il est mis à jour et ta partie est conservée.$\r$\n$\r$\nClique sur Suivant pour continuer."
!insertmacro MUI_PAGE_WELCOME
!define MUI_PAGE_HEADER_TEXT "Les raccourcis"
!define MUI_PAGE_HEADER_SUBTEXT "Choisis où tu veux retrouver le jeu."
!define MUI_COMPONENTSPAGE_SMALLDESC
!define MUI_COMPONENTSPAGE_TEXT_TOP "Décoche ce que tu ne veux pas, puis clique sur Suivant."
!define MUI_COMPONENTSPAGE_TEXT_COMPLIST "À installer :"
!insertmacro MUI_PAGE_COMPONENTS
!define MUI_PAGE_HEADER_TEXT "Le dossier"
!define MUI_PAGE_HEADER_SUBTEXT "Choisis où ranger le jeu."
!define MUI_DIRECTORYPAGE_TEXT_TOP "Le dossier proposé convient très bien. Pour en changer, clique sur Parcourir. Clique ensuite sur Installer."
!define MUI_PAGE_CUSTOMFUNCTION_LEAVE verifier_dossier
!insertmacro MUI_PAGE_DIRECTORY
!define MUI_PAGE_HEADER_TEXT "Installation en cours"
!define MUI_PAGE_HEADER_SUBTEXT "Encore quelques secondes."
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_TITLE "Bloomfall est installé"
!define MUI_FINISHPAGE_TEXT "Bonne pousse !"
!define MUI_FINISHPAGE_RUN "$INSTDIR\Bloomfall.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Lancer Bloomfall"
!insertmacro MUI_PAGE_FINISH

!define MUI_UNCONFIRMPAGE_TEXT_TOP "Bloomfall va être retiré de ton PC. Tes parties enregistrées sont conservées : tu les retrouveras si tu réinstalles le jeu."
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "French"

; Attend que le jeu soit fermé : Windows interdit de remplacer un programme ouvert.
!macro JEU_FERME
	${If} ${FileExists} "$INSTDIR\Bloomfall.exe"
		${Do}
			ClearErrors
			FileOpen $0 "$INSTDIR\Bloomfall.exe" a
			${IfNot} ${Errors}
				FileClose $0
				${Break}
			${EndIf}
			MessageBox MB_RETRYCANCEL|MB_ICONEXCLAMATION "Bloomfall est ouvert. Ferme le jeu, puis clique sur Réessayer." /SD IDCANCEL IDRETRY +2
			Abort "Bloomfall est resté ouvert : rien n'a été changé."
		${Loop}
	${EndIf}
!macroend

Section "Bloomfall (le jeu)" S_JEU
	SectionIn RO
	!insertmacro JEU_FERME
	SetOutPath "$INSTDIR"
	File "/oname=Bloomfall.exe" "${JEU}"
	WriteUninstaller "$INSTDIR\Desinstaller.exe"
	WriteRegStr HKCU "${CLE}" "Dossier" "$INSTDIR"
	WriteRegStr HKCU "${CLE_WINDOWS}" "DisplayName" "Bloomfall"
	WriteRegStr HKCU "${CLE_WINDOWS}" "DisplayVersion" "${VERSION}"
	WriteRegStr HKCU "${CLE_WINDOWS}" "Publisher" "CEEP3 Studio"
	WriteRegStr HKCU "${CLE_WINDOWS}" "DisplayIcon" "$INSTDIR\Bloomfall.exe"
	WriteRegStr HKCU "${CLE_WINDOWS}" "InstallLocation" "$INSTDIR"
	WriteRegStr HKCU "${CLE_WINDOWS}" "UninstallString" '"$INSTDIR\Desinstaller.exe"'
	WriteRegStr HKCU "${CLE_WINDOWS}" "QuietUninstallString" '"$INSTDIR\Desinstaller.exe" /S'
	WriteRegDWORD HKCU "${CLE_WINDOWS}" "NoModify" 1
	WriteRegDWORD HKCU "${CLE_WINDOWS}" "NoRepair" 1
	SectionGetSize ${S_JEU} $0
	WriteRegDWORD HKCU "${CLE_WINDOWS}" "EstimatedSize" $0
SectionEnd

Section "Icône sur le bureau" S_BUREAU
	CreateShortcut "$DESKTOP\Bloomfall.lnk" "$INSTDIR\Bloomfall.exe"
SectionEnd

Section "Menu Démarrer" S_MENU
	CreateShortcut "$SMPROGRAMS\Bloomfall.lnk" "$INSTDIR\Bloomfall.exe"
SectionEnd

; Retient les choix, et retire un raccourci décoché lors d'une mise à jour.
Section "-choix"
	${If} ${SectionIsSelected} ${S_BUREAU}
		WriteRegDWORD HKCU "${CLE}" "Bureau" 1
	${Else}
		WriteRegDWORD HKCU "${CLE}" "Bureau" 0
		Delete "$DESKTOP\Bloomfall.lnk"
	${EndIf}
	${If} ${SectionIsSelected} ${S_MENU}
		WriteRegDWORD HKCU "${CLE}" "Menu" 1
	${Else}
		WriteRegDWORD HKCU "${CLE}" "Menu" 0
		Delete "$SMPROGRAMS\Bloomfall.lnk"
	${EndIf}
SectionEnd

!insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
	!insertmacro MUI_DESCRIPTION_TEXT ${S_JEU} "Le jeu lui-même."
	!insertmacro MUI_DESCRIPTION_TEXT ${S_BUREAU} "Une icône Bloomfall sur ton bureau."
	!insertmacro MUI_DESCRIPTION_TEXT ${S_MENU} "Bloomfall dans la liste des applis du menu Démarrer."
!insertmacro MUI_FUNCTION_DESCRIPTION_END

Function .onInit
	; Une clé absente laisse la case cochée.
	ClearErrors
	ReadRegDWORD $0 HKCU "${CLE}" "Bureau"
	${IfNot} ${Errors}
	${AndIf} $0 == 0
		!insertmacro UnselectSection ${S_BUREAU}
	${EndIf}
	ClearErrors
	ReadRegDWORD $0 HKCU "${CLE}" "Menu"
	${IfNot} ${Errors}
	${AndIf} $0 == 0
		!insertmacro UnselectSection ${S_MENU}
	${EndIf}
FunctionEnd

; Sans droits administrateur, certains dossiers (Program Files) refusent l'écriture : autant le dire tout de suite.
Function verifier_dossier
	StrCpy $1 0
	${IfNot} ${FileExists} "$INSTDIR\*.*"
		StrCpy $1 1
	${EndIf}
	ClearErrors
	CreateDirectory "$INSTDIR"
	FileOpen $0 "$INSTDIR\essai-bloomfall.tmp" w
	${If} ${Errors}
		MessageBox MB_OK|MB_ICONEXCLAMATION "Windows ne permet pas d'écrire dans ce dossier. Choisis-en un autre, ou garde celui proposé au départ."
		Abort
	${EndIf}
	FileClose $0
	Delete "$INSTDIR\essai-bloomfall.tmp"
	${If} $1 == 1
		RMDir "$INSTDIR"
	${EndIf}
FunctionEnd

Section "Uninstall"
	!insertmacro JEU_FERME
	; Seulement nos fichiers : le dossier ne part que s'il est vide.
	Delete "$INSTDIR\Bloomfall.exe"
	Delete "$INSTDIR\Desinstaller.exe"
	RMDir "$INSTDIR"
	Delete "$DESKTOP\Bloomfall.lnk"
	Delete "$SMPROGRAMS\Bloomfall.lnk"
	DeleteRegKey HKCU "${CLE_WINDOWS}"
	DeleteRegKey HKCU "${CLE}"
	DeleteRegKey /ifempty HKCU "Software\CEEP3"
SectionEnd
