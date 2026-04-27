const express = require('express');
const cors = require('cors');
const fs = require('fs');
const path = require('path');

const app = express();
const port = process.env.PORT || 4000;
const dataFile = path.join(__dirname, 'sync-data.json');

app.use(cors());
app.use(express.json({ limit: '2mb' }));

function ensureStore() {
  if (!fs.existsSync(dataFile)) {
    const seed = {
      products: [
        {
          id: 'prd-001',
          name: 'Blue Band Margarine 500g',
          barcode: '620100100001',
          price: 4500,
          stock_quantity: 50,
          category: 'Grocery',
          updated_at: '2026-04-01T00:00:00.000Z',
          is_deleted: 0
        }
      ],
      sales: []
    };
    fs.writeFileSync(dataFile, JSON.stringify(seed, null, 2));
  }
}

function readStore() {
  ensureStore();
  return JSON.parse(fs.readFileSync(dataFile, 'utf8'));
}

function writeStore(payload) {
  fs.writeFileSync(dataFile, JSON.stringify(payload, null, 2));
}

app.get('/health', (_req, res) => {
  res.json({ ok: true, serverTime: new Date().toISOString() });
});

app.get('/products', (_req, res) => {
  const store = readStore();
  res.json(store.products);
});

app.post('/sync/sales', (req, res) => {
  const store = readStore();
  const incomingSales = Array.isArray(req.body) ? req.body : [];
  store.sales.push(...incomingSales);
  writeStore(store);
  res.json({ synced: incomingSales.length });
});

app.listen(port, () => {
  console.log(`POS sync server running on http://localhost:${port}`);
});
