# Removes what setup.ring extracted : the application folder

func main
	? "Removing the CriticalNodes package"
	cDir = CurrentDir()
	chdir(exefolder() + "../")
	OSDeleteFolder("applications/criticalnodes")
	chdir(cDir)

func OSDeleteFolder cFolder
	if isWindows()
		system("rd /s /q " + substr(cFolder, "/", "\") + " >nul 2>nul")
	else
		system("rm -r " + cFolder + " > /dev/null")
	ok
