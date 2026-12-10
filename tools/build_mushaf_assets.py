"""Builds assets/mushaf/hafs/NNN.svgz (604 pages, gzip) from the quran-svg repository.

Usage (run from the project root, after cloning the repository):
    git clone --depth 1 --filter=blob:none --sparse https://github.com/quran-ws/quran-svg.git
    cd quran-svg && git sparse-checkout set mushafs/hafs/kfqc && cd ..
    python tools/build_mushaf_assets.py path/to/quran-svg/mushafs/hafs/kfqc/svg
"""
import gzip
import os
import shutil
import sys

if len(sys.argv) != 2:
    sys.exit(__doc__)

src = sys.argv[1]
dst = os.path.join(os.path.dirname(__file__), '..', 'assets', 'mushaf', 'hafs')
os.makedirs(dst, exist_ok=True)

count = 0
for page in range(1, 605):
    name = f'{page:03d}'
    source = os.path.join(src, f'{name}.svg')
    if not os.path.exists(source):
        sys.exit(f'missing page file: {source}')
    with open(source, 'rb') as f, gzip.open(os.path.join(dst, f'{name}.svgz'), 'wb', compresslevel=9) as out:
        shutil.copyfileobj(f, out)
    count += 1

print(f'written {count} pages to {os.path.normpath(dst)}')
