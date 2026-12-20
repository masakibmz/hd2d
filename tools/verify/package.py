"""Pack only the standalone release. Verify CRC, filenames and extracted bytes."""
from pathlib import Path
from zipfile import ZipFile,ZIP_DEFLATED
from hashlib import sha256
root=Path(__file__).resolve().parents[2]
src=root/'build/R9'
bundle=root/'build/槐渡问剑_第一章_Windows_x64_R9.zip'
files=[src/n for n in ("启动槐渡问剑.cmd","槐渡问剑.exe","槐渡问剑.pck","游玩说明.pdf","游玩说明.txt")]+list(sorted((src/'许可').glob("*.txt")))
assert len(files)==14
def digest(p):
 h=sha256()
 with p.open("rb") as f:
  for chunk in iter(lambda:f.read(1048576),b""):h.update(chunk)
 return h.hexdigest()
d=root/'制作记录/R9/发行复测'
d.mkdir(parents=True,exist_ok=True)
with ZipFile(bundle,'w',compression=ZIP_DEFLATED,compresslevel=7) as z:
 for p in files:z.write(p,'槐渡问剑_R9/'+p.relative_to(src).as_posix())
with ZipFile(bundle) as z:
 assert z.testzip() is None
 assert len(set(z.namelist()))==len(files)
 for p in files:
  member="槐渡问剑_R9/"+p.relative_to(src).as_posix()
  assert member in z.namelist() and '..' not in member
  dest=Path(z.extract(member,d))
  assert digest(dest)==digest(p)
  print(member,p.stat().st_size,digest(p))
print("PASS",len(files),bundle.stat().st_size,digest(bundle))

