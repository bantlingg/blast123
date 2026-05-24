import os
import zipfile

f = 'ml-service/best.pt'
print(f'File size: {os.path.getsize(f):,} bytes')

try:
    with zipfile.ZipFile(f) as z:
        names = z.namelist()
        print(f'Zip entries: {len(names)}')
        for n in names:
            info = z.getinfo(n)
            print(f'  {n}: {info.file_size:,} bytes (compressed: {info.compress_size:,})')
except Exception as e:
    print(f'Zip error: {e}')

print()
print('Trying torch.load...')
import torch
try:
    ckpt = torch.load(f, map_location='cpu', weights_only=False)
    print(f'Loaded! Keys: {list(ckpt.keys()) if isinstance(ckpt, dict) else type(ckpt)}')
    if isinstance(ckpt, dict):
        model = ckpt.get('model')
        if model:
            print(f'Model type: {type(model)}')
            try:
                print(f'Model names: {model.names}')
            except Exception:
                pass
except Exception as e:
    print(f'torch.load error: {e}')
