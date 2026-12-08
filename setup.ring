# Installing the package = extracting one zip file into the Ring folder (faster than copying many files)
#	applications/criticalnodes/		the application, its libraries (DBFLib, XLSXLib), samples and tests
load "stdlibcore.ring"
load "ziplib.ring"

func main
	? "Extracting File : criticalnodes.zip"
	cDir = CurrentDir()
	chdir(exefolder() + "../package")
	zip_extract_allfiles("criticalnodes.zip", "..")
	remove("criticalnodes.zip")
	chdir(cDir)
