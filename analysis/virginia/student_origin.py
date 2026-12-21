import pandas as pd, numpy as np
pd.set_option('display.width',250)
D="Project Data/Data/"
st=pd.read_csv(D+"CollegeMarketShares_state.csv",encoding="latin-1")
m=pd.read_csv(D+"InstitutionFile.csv",encoding="latin-1")
ml=m[m.linkedin_flagd==1].copy()
u=st.drop_duplicates('unitid').set_index('unitid'); ml['tot']=ml.unitid.map(u.alum_uscount)
W='Washington D.C. Metro Area'
ar=ml.groupby('ownnear_geo_text').tot.sum(); ml['area_al']=ml.ownnear_geo_text.map(ar)
top30=ar.nlargest(30).index
t=ml[ml.ownnear_geo_text.isin(top30)].copy(); t['grp']=np.where(t.ownnear_geo_text==W,'Wash','Other')
wm=lambda q,c='pginmsa': (q[c]*q.tot).sum()/q.tot.sum()
g=t.groupby(['grp','inst_control']).apply(lambda q: pd.Series({'n':len(q),'al':q.tot.sum(),'own':wm(q)}))
g['share']=100*g.al/g.groupby(level=0).al.transform('sum'); print(g.round(1))
# by level too
g=t.groupby(['grp','inst_iclevel','inst_control']).apply(lambda q: pd.Series({'n':len(q),'al':q.tot.sum(),'own':wm(q)}))
g['share']=100*g.al/g.groupby(level=0).al.transform('sum'); print(g.round(1))
# peer test: 4yr private, pfinstate<25, in top-30 metros
p=t[(t.inst_iclevel==1)&(t.inst_control==2)&(t.pfinstate<25)&(t.tot>5000)]
print('national-draw privates (pfinstate<25, >5k alumni) own-metro: Wash %.1f (n=%d) Other %.1f (n=%d)'%(wm(p[p.grp=='Wash']),(p.grp=='Wash').sum(),wm(p[p.grp=='Other']),(p.grp=='Other').sum()))
print(p[p.grp=='Other'].groupby('ownnear_geo_text').apply(lambda q: pd.Series({'n':len(q),'own':wm(q),'pfin':wm(q[q.pfinstate.notna()],'pfinstate')})).round(1).to_string())
# regression national: pginmsa ~ pfinstate + 2yr + private + log area alumni, weighted by tot
r=ml[ml.pfinstate.notna()&ml.pginmsa.notna()].copy()
X=np.c_[np.ones(len(r)),r.pfinstate,(r.inst_iclevel==2)*1.0,(r.inst_control==2)*1.0,np.log(r.area_al)]
w=np.sqrt(r.tot.values); b=np.linalg.lstsq(X*w[:,None],r.pginmsa.values*w,rcond=None)[0]; r['pred']=X@b; print('coef const,pfinstate,2yr,private,logarea',b.round(2))
rw=r[r.ownnear_geo_text==W]
print(rw.groupby('stabbr').apply(lambda q: pd.Series({'n':len(q),'actual':wm(q),'pred':wm(q,'pred')})).round(1))
# public 4yr only in Wash metro by state vs top30 public 4yr
q=t[(t.inst_iclevel==1)&(t.inst_control==1)]
print('4yr public own-metro: other top30 %.1f; GMU %.1f; UMD-CP %.1f'%(wm(q[q.grp=='Other']), ml[ml.instnm=='George Mason University'].pginmsa.iloc[0], ml[ml.instnm=='University of Maryland-College Park'].pginmsa.iloc[0]))
q2=t[(t.inst_iclevel==2)]; print('2yr own-metro other top30 %.1f ; Wash VA 2yr %.1f ; Wash MD 2yr %.1f'%(wm(q2[q2.grp=='Other']),wm(q2[(q2.grp=='Wash')&(q2.stabbr=='VA')]),wm(q2[(q2.grp=='Wash')&(q2.stabbr=='MD')])))
