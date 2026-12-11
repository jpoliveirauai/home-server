"""Guarda diretórios e links das bibliotecas sem abrir os arquivos de mídia."""
import json
import os
import sys
from pathlib import Path

roots = ('blackhole', 'books', 'data', 'downloads', 'movies', 'music', 'photos', 'tvshows', 'sftpgo/data')
home = Path.home()
if sys.argv[1] == 'save':
    records = []
    def fail(error):
        raise error
    for name in roots:
        if not (home / name).exists():
            continue
        for base, dirs, files in os.walk(home / name, onerror=fail):
            records.append([str(Path(base).relative_to(home)), None])
            for child in dirs + files:
                path = Path(base, child)
                if path.is_symlink():
                    records.append([str(path.relative_to(home)), os.readlink(path)])
    json.dump(records, sys.stdout)
elif sys.argv[1] == 'restore':
    for name, target in json.load(sys.stdin):
        path = home / name
        if Path(name).is_absolute() or '..' in Path(name).parts or not any(name == r or name.startswith(r + '/') for r in roots):
            raise ValueError(name)
        if target is None:
            path.mkdir(parents=True, exist_ok=True)
        elif not os.path.lexists(path):
            path.symlink_to(target)
        elif not path.is_symlink() or os.readlink(path) != target:
            raise FileExistsError(path)
