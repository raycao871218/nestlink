#!/usr/bin/env python3
"""Print a NestLink "scan to download Planet" link for a hosted planet file.

Usage: python3 tools/planet_qr.py https://example.com/planet [path/to/planet]

With the local planet file, the link pins its SHA-256 so devices reject any other
file served at that URL. Plain http:// URLs require the planet file (the pin). Turn the printed text into a QR code with any generator,
for example: qrencode -o planet-qr.png "<link>"
"""
import hashlib, pathlib, sys, urllib.parse

def main():
    if len(sys.argv) not in (2, 3):
        sys.exit(__doc__)
    url = sys.argv[1]
    parts = urllib.parse.urlsplit(url)
    if parts.scheme not in ('https', 'http') or not parts.hostname or parts.username or parts.password or len(url) > 2048:
        sys.exit('The Planet URL must be http(s) without user credentials.')
    if parts.scheme == 'http' and len(sys.argv) != 3:
        sys.exit('An http:// URL needs the planet file so the link can pin its SHA-256.')
    link = 'harborlink://planet?url=' + urllib.parse.quote(url, safe='-._~')
    if len(sys.argv) == 3:
        data = pathlib.Path(sys.argv[2]).read_bytes()
        if not 178 <= len(data) <= 16384 or data[0] != 1:
            sys.exit('Not a binary Planet file (178 bytes to 16 KiB, starting with type 1).')
        link += '&sha256=' + hashlib.sha256(data).hexdigest()
    print(link)

if __name__ == '__main__':
    main()
