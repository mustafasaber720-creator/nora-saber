#!/usr/bin/env python3
"""Fetch the Amiri woff2 subsets and turn them into a CSS block with data URIs.

    python3 fetch-fonts.py fonts/fonts.css
"""
import base64
import os
import re
import sys
import urllib.request

CSS_URL = 'https://fonts.googleapis.com/css2?family=Amiri:wght@400;700&display=swap'
UA = ('Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0 Safari/537.36')
KEEP = {('arabic', '400'), ('latin', '400'), ('arabic', '700'), ('latin', '700')}


def main(out_path):
    req = urllib.request.Request(CSS_URL, headers={'User-Agent': UA})
    css = urllib.request.urlopen(req, timeout=60).read().decode('utf-8')
    blocks = re.findall(r'/\* (\S+) \*/\s*@font-face \{(.*?)\}', css, re.S)
    faces = []
    for subset, body in blocks:
        weight = re.search(r'font-weight: (\d+)', body).group(1)
        url = re.search(r'url\((https://[^)]+)\)', body).group(1)
        rng = re.search(r'unicode-range: ([^;]+);', body).group(1).strip()
        if (subset, weight) not in KEEP:
            continue
        data = urllib.request.urlopen(url, timeout=60).read()
        faces.append(
            "@font-face{font-family:'Amiri';font-style:normal;font-weight:%s;"
            "font-display:block;src:url(data:font/woff2;base64,%s) format('woff2');"
            'unicode-range:%s;}' % (weight, base64.b64encode(data).decode(), rng))
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    with open(out_path, 'w', encoding='utf-8') as fh:
        fh.write('\n'.join(faces))
    print('wrote', out_path, len(faces), 'faces')


if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else 'fonts/fonts.css')
