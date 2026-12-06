import openpyxl,sys,os,json
d=sys.argv[1]
r=list(openpyxl.load_workbook(os.path.join(d,'Demand for each destination region. (1).xlsx'),data_only=True).worksheets[0].iter_rows(values_only=True))[1:]
hist=[]
for j in range(1,6):
    rows=[(int(x[0]),int(x[j] or 0)) for x in r if j==1 or int(x[0])>=640]
    hist.append('day,demand\n'+'\n'.join(f'{a},{b}' for a,b in rows))
open(sys.argv[2],'w',encoding='utf-8').write('/* Demand downloaded from team leanmachine\'s 3-day game (Headquarters, plot demand), 30 Nov 2026.\n   Calopeia: days 1-730. New markets: days 640-730 (tracking began on day 640). */\nconst HIST3='+json.dumps(hist)+';\n')
print([len(h.splitlines())-1 for h in hist])
