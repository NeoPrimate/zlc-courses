import openpyxl,glob,sys
for f in sorted(glob.glob('*.xlsx')):
    wb=openpyxl.load_workbook(f,data_only=True)
    for ws in wb.worksheets:
        rows=list(ws.iter_rows(values_only=True))
        print('==',f,'|',ws.title,ws.max_row,'x',ws.max_column)
        for r in rows[:4]: print('  ',r)
        print('   ...')
        for r in rows[-3:]: print('  ',r)
