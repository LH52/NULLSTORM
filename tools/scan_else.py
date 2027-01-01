# finds "if a: x; if b: y" followed by else/elif on the next line of the same depth: GDScript gives that else to the inner if
import re,glob
for f in glob.glob('**/*.gd',recursive=True):
    L=open(f).read().split('\n')
    for i,l in enumerate(L[:-1]):
        t=l.split('#')[0].rstrip(); ind=len(l)-len(l.lstrip('\t')); n=L[i+1]
        if len(n)-len(n.lstrip('\t'))==ind and re.match(r'\t*(else|elif)\b',n) and re.match(r'\t*(if|elif|else)\b',l) and re.search(r'[:;]\s*(if|for|while)\b[^;]*:',t): print(f'{f}:{i+1}: {t.strip()[:170]}\n      {n.strip()[:110]}')
