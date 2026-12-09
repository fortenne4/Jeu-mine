# Extraction des textes du jeu (src/) : chaînes littérales, string.format et concaténations « a .. x .. b » -> modèles « a {1} b ».
# Usage : python outils/traduction/extraire.py  (depuis la racine du dépôt) -> écrit outils/traduction/a_traduire.json (textes sans traduction)
import re,os,sys,json
KW={'and','or','not','then','do','end','if','else','elseif','local','function','return','for','while','in','until','repeat','break','continue','nil','true','false'}
def lex(src):
    i=0;n=len(src);toks=[]
    while i<n:
        c=src[i]
        if c in ' \t\r\n': i+=1;continue
        if src.startswith('--',i):
            m=re.match(r'--\[(=*)\[',src[i:])
            if m:
                e=src.find(']'+m.group(1)+']',i); i=n if e<0 else e+len(m.group(1))+2
            else:
                e=src.find('\n',i); i=n if e<0 else e
            continue
        m=re.match(r'\[(=*)\[',src[i:])
        if m:
            e=src.find(']'+m.group(1)+']',i+len(m.group(0)))
            s=src[i+len(m.group(0)):e]; toks.append(('S',s,src.count('\n',0,i)+1)); i=e+len(m.group(1))+2;continue
        if c in '"\'':
            j=i+1;buf=[]
            while j<n and src[j]!=c:
                if src[j]=='\\':
                    nx=src[j+1]
                    buf.append({'n':'\n','t':'\t','"':'"',"'":"'",'\\':'\\'}.get(nx,'\\'+nx));j+=2
                elif src[j]=='\n': break
                else: buf.append(src[j]);j+=1
            toks.append(('S',''.join(buf),src.count('\n',0,i)+1));i=j+1;continue
        if c=='`':
            j=src.find('`',i+1); toks.append(('I',src[i:j+1],0)); i=j+1;continue
        m=re.match(r'[A-Za-z_][A-Za-z0-9_]*',src[i:])
        if m: w=m.group(0);toks.append(('K' if w in KW else 'N',w,0));i+=len(w);continue
        m=re.match(r'0[xX][0-9a-fA-F_]+|\d[\d_]*(\.\d+)?([eE][-+]?\d+)?|\.\d+',src[i:])
        if m: toks.append(('X',m.group(0),0));i+=len(m.group(0));continue
        for op in ('...','..=','..','==','~=','<=','>=','//','+=','-=','*=','/=','::','->'):
            if src.startswith(op,i): toks.append(('O',op,0));i+=len(op);break
        else: toks.append(('O',c,0));i+=1
    return toks
STOP_OPS={',',';','=','==','~=','<','>','<=','>=','..=','+=','-=','*=','/=',':','::'}
OPEN={'(':')','[':']','{':'}'}
def operand_end(t,k,direction):
    # returns index past operand starting at k going forward
    depth=0;j=k
    while j<len(t):
        ty,v,_=t[j]
        if ty=='O' and v in OPEN: depth+=1
        elif ty=='O' and v in (')',']','}'):
            if depth==0: return j
            depth-=1
        elif depth==0:
            if ty=='O' and (v=='..' or v in STOP_OPS): return j
            if ty=='K' and v not in ('not','nil','true','false','function'): return j
            if ty in('N','S','X','I') and j>k:
                pt=t[j-1]
                if pt[0] in('N','S','X','I') or (pt[0]=='O' and pt[1] in(')',']','}')):
                    if not(ty=='S' and pt[0]=='N') : return j
        j+=1
    return j
fmtre=re.compile(r'%[-+ #0]*\d*(\.\d+)?[dsifgxXq]')
def fmt2tpl(s):
    out=[];k=[0]
    def rep(m):
        k[0]+=1;return '{%d}'%k[0]
    s=s.replace('%%','\x00')
    s=fmtre.sub(rep,s)
    return s.replace('\x00','%')
def extract(path):
    src=open(path,encoding='utf-8').read()
    t=lex(src); lits=set(); tpls=set()
    for idx,(ty,v,ln) in enumerate(t):
        if ty=='S': lits.add(v)
        if ty=='I':
            inner=v[1:-1]; c=[0]
            def r(m): c[0]+=1;return '{%d}'%c[0]
            tpls.add(re.sub(r'\{[^}]*\}',r,inner))
    # format
    for idx in range(len(t)-3):
        if t[idx][1] in('format',) and t[idx+1][1]=='(' and t[idx+2][0]=='S':
            tpls.add(fmt2tpl(t[idx+2][1]))
        if t[idx][0]=='S' and t[idx+1][1]==':' and t[idx+2][1]=='format':
            tpls.add(fmt2tpl(t[idx][1]))
    # concat chains
    j=0
    while j<len(t):
        if t[j][0]=='O' and t[j][1]=='..':
            # find chain start: walk back operand
            # find start of left operand by scanning back
            depth=0;k=j-1
            while k>=0:
                ty,v,_=t[k]
                if ty=='O' and v in(')',']','}'): depth+=1
                elif ty=='O' and v in OPEN:
                    if depth==0: break
                    depth-=1
                elif depth==0:
                    if ty=='O' and v in STOP_OPS|{'..'}: break
                    if ty=='K' and v not in('nil','true','false'): break
                    if ty=='O' and v not in('.',':','#','-','+','*','/','%','^'): break
                    if ty in('N','S','X','I') and k<j-1:
                        nt=t[k+1]
                        if nt[0] in('N','S','X','I') or (nt[0]=='O' and nt[1] in OPEN and not (ty=='N')):
                            break
                k-=1
            start=k+1
            parts=[];p=start
            while True:
                e=operand_end(t,p,1)
                seg=t[p:e]
                if len(seg)==1 and seg[0][0]=='S': parts.append(('L',seg[0][1]))
                elif len(seg)==3 and seg[0][1]=='(' and seg[1][0]=='S': parts.append(('L',seg[1][1]))
                else: parts.append(('V',None))
                if e<len(t) and t[e][1]=='..': p=e+1
                else: break
            out='';c=0
            for ty,v in parts:
                if ty=='L': out+=v
                else:
                    c+=1; out+='{%d}'%c
            if any(ty=='L' for ty,_ in parts): tpls.add(out)
            j=e
        else: j+=1
    return lits,tpls
def garder(s,src):
    if 'BancSons' in src or 'Mesures' in src: return False
    core=re.sub(r'\{\d+\}','',s)
    core2=re.sub(r'<[^>]*>','',core)
    if not re.search(r'[A-Za-zÀ-ÿ]{2,}',core2): return False
    st=s.strip()
    if re.match(r'^\[[^\]]+\]',st): return False
    if re.search(r'rbxasset|https?:|rbxthumb|^#?[0-9a-fA-F]{6}$',st): return False
    if re.search(r'%[adlswpucx]|%[\.\(\)\[\]]|\^|\$$',st) : return False
    w=core2.strip()
    if re.fullmatch(r'[A-Za-z0-9_\.]+',w):
        if re.search(r'[a-z][A-Z]|\d|_|\.',w): return False
        if w.islower(): return False
        if len(w)<3: return False
    # contains code-ish
    if re.search(r'[=;]\s|\bthen\b|\bend\b|function|\(\)|:\w+\(',st): return False
    if re.fullmatch(r'[A-Z][a-z]+(Gui|Label|Button|Frame|Part|Folder|Model|Value|Event|Service|Script)',w): return False
    return True
if __name__=='__main__':
    ici=os.path.dirname(os.path.abspath(__file__))
    racine=os.path.join(ici,'..','..','src')
    L={};T={}
    for d,_,fs in os.walk(racine):
        if 'Voxels' in d or d.endswith('Langue'): continue
        for f in fs:
            if f.endswith('.lua'):
                p=os.path.join(d,f);rp=os.path.relpath(p,racine)
                try: l,tp=extract(p)
                except Exception as ex: print('ERREUR',rp,ex);continue
                for s in l:
                    if garder(s,rp): L.setdefault(s,rp)
                for s in tp:
                    if garder(s,rp): T.setdefault(s,rp)
    tout={**L, **T}
    connus=json.load(open(os.path.join(ici,'traductions_en.json'),encoding='utf-8'))
    manque={k:tout[k] for k in sorted(tout) if k not in connus}
    json.dump(manque,open(os.path.join(ici,'a_traduire.json'),'w',encoding='utf-8'),ensure_ascii=False,indent=1)
    print(len(tout),'textes trouvés,',len(manque),'sans traduction -> a_traduire.json')
