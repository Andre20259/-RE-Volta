"""Builds assets/products.json (the app's catalogue) from the drinks CSV.

Run from the revolta folder after editing the CSV:
    python tool/build_products.py [path/to/bebidas_elcorteingles.csv]

The CSV must be saved as UTF-8 ("CSV UTF-8" in Excel); `;` or `,` separators both work.
"""
import csv
import json
import re
import sys

src = sys.argv[1] if len(sys.argv) > 1 else '../bebidas_elcorteingles.csv'
with open(src, encoding='utf-8-sig', newline='') as f:
    text = f.read()
delimiter = ';' if ';' in text.split('\n', 1)[0] else ','
rows = [r for r in csv.DictReader(text.splitlines(), delimiter=delimiter) if r['ean']]


def liters(formato):
    m = re.search(r'([\d.,]+)\s*(ml|cl|l)\b', formato.split('|')[-1], re.I)
    if not m:
        return 0
    return round(float(m[1].replace(',', '.')) / {'ml': 1000, 'cl': 100, 'l': 1}[m[2].lower()], 3)


def material(row, deposit):
    kind = row['formato'].split('|')[0].strip().lower()
    if 'lata' in kind or '-lata-' in row['url']:
        return 'metal'
    if deposit or kind == 'garrafão':
        return 'plastic'  # Volta only takes plastic and metal
    if kind == 'garrafa':
        return 'glass'  # a bottle without deposit is almost always glass
    return 'other'


products = []
for row in rows:
    deposit = round(float(row['deposito_eur'].replace(',', '.') or 0) * 100)
    size = row['formato'].split('|')[-1].strip() if '|' in row['formato'] else ''
    products.append({
        'ean': row['ean'],
        'name': f"{row['descricao']} {size}".strip() if 'null' not in size else row['descricao'],
        'material': material(row, deposit),
        'liters': liters(row['formato']),
        'depositCents': deposit,
    })

with open('assets/products.json', 'w', encoding='utf-8', newline='') as f:
    json.dump(products, f, ensure_ascii=False, separators=(',', ':'))
print(f'{len(products)} products, {sum(p["depositCents"] > 0 for p in products)} with Volta deposit')
