# ring tests/test_excel.ring  (run from the tests folder)
load "../xlsxlib/xlsxlib.ring"
oBook = new ExcelWriter()
oBook.addSheet("Sheet1")
oBook.setCell(1, 1, "Number of nodes")
oBook.setCell(1, 2, "7")
oBook.setCell(2, 1, "Accuracy (1-hop)")
oBook.setCell(2, 2, "42.86%")
oBook.save("_test.xlsx")
see "exists: " + fexists("_test.xlsx") + " size: " + len(read("_test.xlsx")) + nl
remove("_test.xlsx")
