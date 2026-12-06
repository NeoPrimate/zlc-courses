import openpyxl,sys,os
sys.stdout.reconfigure(encoding='utf-8')
d=sys.argv[1]
L=[r for r in openpyxl.load_workbook(os.path.join(d,'Lost demand for each destination region..xlsx'),data_only=True).worksheets[0].iter_rows(values_only=True)]
D=[r for r in openpyxl.load_workbook(os.path.join(d,'Demand for each destination region..xlsx'),data_only=True).worksheets[0].iter_rows(values_only=True)]
S=[r for r in openpyxl.load_workbook(os.path.join(d,'Shipments for the Fast segment out of the Calopeia warehouse, for each destination region..xlsx'),data_only=True).worksheets[0].iter_rows(values_only=True)]
print('lost file first rows',L[:3]); print('demand file first rows',D[:3])
num=lambda v:v if isinstance(v,(int,float)) else 0
print('sums: lost col B',sum(num(r[1]) for r in L[1:731]),'| lost col C',sum(num(r[2]) for r in L[1:731]),'| lost col D',sum(num(r[3]) for r in L[1:731]),'| demand col B',sum(num(r[1]) for r in D[1:731]),'| shipped',sum(num(r[1]) for r in S[1:731]))
bad=[(D[i][0],D[i][1],S[i][1],L[i][1]) for i in range(1,731) if num(D[i][1])!=num(S[i][1])+num(L[i][1])][:5]; print('first mismatches day,demand,shipped,lost:',bad)
