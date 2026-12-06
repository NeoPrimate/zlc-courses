import openpyxl
def rows(f): 
    ws=openpyxl.load_workbook(f,data_only=True).worksheets[0]; return list(ws.iter_rows(values_only=True))[1:]
dem=rows('Demand for each destination region..xlsx'); lost=rows('Lost demand for each destination region..xlsx'); shp=rows('Shipments for the Fast segment out of the Calopeia warehouse, for each destination region..xlsx')
D=[r[1] or 0 for r in dem]; L=[r[1] or 0 for r in lost]; S=[r[1] or 0 for r in shp]
print('days',len(D),'demand sum',sum(D),'lost',sum(L),'shipped',sum(S),'shipped+lost',sum(S)+sum(L))
print('mean demand/day %.2f'%(sum(D)/len(D)))
for y,(a,b) in enumerate([(0,365),(365,730)]):
    print('year',y+1,'mean %.2f'%(sum(D[a:b])/(b-a)),'lost',sum(L[a:b]))
# monthly profile (30-day blocks) averaged over both years
import statistics
prof=[]
for m in range(12):
    v=[x for y in (0,365) for x in D[y+m*30:y+m*30+30]]
    prof.append(round(sum(v)/len(v),1))
print('30-day block means (days 1-30, 31-60, ...):',prof)
print('max 30-day block mean',max(prof),'min',min(prof))
# year-over-year correlation of 30-day means
y1=[sum(D[m*30:m*30+30])/30 for m in range(12)]; y2=[sum(D[365+m*30:365+m*30+30])/30 for m in range(12)]
print('y1',[round(x,1) for x in y1]); print('y2',[round(x,1) for x in y2])
nz=[x for x in D if x>0]; print('days with zero demand',sum(1 for x in D if x==0))
print('max day',max(D))
wh=rows('Finished Goods Inventory at or destined for the warehouse in Calopeia, by current location.xlsx'); print('last FGI rows',wh[-3:])
wip=rows('WIP inventory in the Calopeia factory, for each warehouse destination.xlsx'); print('last WIP rows',wip[-5:])
tr=rows('Inventory in trucks en route to the warehouse in Calopeia, for each factory origin.xlsx'); print('last truck rows',tr[-4:])
# batch start times from WIP jumps
starts=[r[0] for i,r in enumerate(wip) if i>0 and (r[1] or 0)>(wip[i-1][1] or 0)]
print('batches started',len(starts),'last 4 start days',starts[-4:])
