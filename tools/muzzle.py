"""Extract the curved bridge of the first-person wolf's muzzle from our sculpt."""
import numpy as np
with open('art/wolfhero.bin','rb') as f:
    n,m=np.fromfile(f,'<i4',2)
    data=[np.fromfile(f,'<f4',n*k).reshape(-1,k) for k in (3,3,2,2,4)]
    faces=np.fromfile(f,'<i4',m).reshape(-1,3)
mask=np.all((data[0][faces,2]<-.883),axis=1)&np.all(data[0][faces,1]>.924,axis=1)
ids,rev=np.unique(faces[mask].ravel(),return_inverse=True)
# The camera is at eye height and just behind the bridge.
data[0]-=[0,1.053,-.773]
with open('art/muzzle.bin','wb') as f:
    np.array([len(ids),rev.size],'<i4').tofile(f)
    for a in data:a[ids].tofile(f)
    rev.astype('<i4').tofile(f)
