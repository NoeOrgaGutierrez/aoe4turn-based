import sys
C="rus francia inglaterra china alemania japon mongolia otomanos".split()
s,n,cap=int(sys.argv[1]),int(sys.argv[2]),sys.argv[3]
maps=['continental','lagos','continental','rios','continental','montanas','continental','arido']
for i in range(n):
    k=1+(i//8)%7
    a,b=C[i%8],C[(i+k)%8]
    if i%16>=8:a,b=b,a
    print(s+i,a,b,maps[(i//8+i)%8],'hard' if i%5==4 else 'normal','normal',cap)
