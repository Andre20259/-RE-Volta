"""Uploads assets/products.json to the shared Firestore database, so the app
finds every product online and only uses the bundled file when offline.

Run from the revolta folder, once and again after rebuilding products.json:
    pip install firebase-admin
    python tool/upload_products.py path/to/service-account-key.json

The key comes from Firebase console > Project settings > Service accounts >
Generate new private key. It gives full access to the project: keep it outside
this repo and never commit or share it.

Each product goes to products/{ean without leading zeros}, the id the app looks
up. Products people added in the app keep their documents; a catalogue product
with the same barcode replaces it. Products removed from the CSV are not
deleted from the database (do that in the console).
"""
import json
import sys

import firebase_admin
from firebase_admin import credentials, firestore

if len(sys.argv) != 2:
    sys.exit(__doc__)
firebase_admin.initialize_app(credentials.Certificate(sys.argv[1]))
db = firestore.client()
with open('assets/products.json', encoding='utf-8') as f:
    products = json.load(f)

batch, writes, keys = db.batch(), 0, set()
for product in products:
    key = product['ean'].strip().lstrip('0')
    if not key:
        continue
    # A barcode listed twice: the last row wins, as in the app's Catalog.
    batch.set(db.collection('products').document(key), product)
    keys.add(key)
    writes += 1
    if writes % 500 == 0:  # Firestore's limit per batch
        batch.commit()
        batch = db.batch()
batch.commit()
print(f'{len(keys)} products uploaded to project {db.project}')
