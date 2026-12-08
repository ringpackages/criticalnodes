# ringpm run criticalnodes : starts the application (installed in ring/applications/criticalnodes)

func main
	? "CriticalNodes : critical nodes analysis for wireless networks"
	? "The application : ring/applications/criticalnodes"
	? "Starting the application"
	cDir = CurrentDir()
	chdir(exefolder() + "../applications/criticalnodes")
	system('"' + exefilename() + '" main.ring')
	chdir(cDir)
