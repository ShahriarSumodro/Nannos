-- Nannos core schema (Cloudflare D1 / SQLite)

CREATE TABLE users (
  id TEXT PRIMARY KEY,
  email TEXT NOT NULL UNIQUE COLLATE NOCASE,
  name TEXT NOT NULL,
  password_hash TEXT NOT NULL,
  role TEXT NOT NULL DEFAULT 'customer' CHECK (role IN ('customer', 'admin')),
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'disabled', 'spam')),
  phone TEXT,
  created_at INTEGER NOT NULL,
  last_login_at INTEGER
);
CREATE INDEX idx_users_created ON users (created_at);

CREATE TABLE sessions (
  id TEXT PRIMARY KEY,               -- SHA-256 of the session token
  user_id TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  kind TEXT NOT NULL DEFAULT 'web',  -- web | app
  user_agent TEXT,
  created_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL
);
CREATE INDEX idx_sessions_user ON sessions (user_id);

CREATE TABLE designs (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  config TEXT NOT NULL,              -- JSON NannosConfig
  created_at INTEGER NOT NULL
);
CREATE INDEX idx_designs_user ON designs (user_id);

CREATE TABLE orders (
  id TEXT PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,         -- human readable, e.g. NN-24817
  user_id TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  config TEXT NOT NULL,              -- JSON NannosConfig
  quantity INTEGER NOT NULL DEFAULT 1,
  unit_price_cents INTEGER NOT NULL,
  status TEXT NOT NULL DEFAULT 'requested'
    CHECK (status IN ('requested', 'confirmed', 'printing', 'assembling', 'shipped', 'delivered', 'cancelled')),
  ship_name TEXT NOT NULL,
  ship_phone TEXT,
  ship_address TEXT NOT NULL,
  ship_city TEXT NOT NULL,
  ship_country TEXT NOT NULL,
  ship_postcode TEXT,
  notes TEXT,
  admin_note TEXT,
  tracking_number TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);
CREATE INDEX idx_orders_user ON orders (user_id);
CREATE INDEX idx_orders_created ON orders (created_at);
CREATE INDEX idx_orders_status ON orders (status);

CREATE TABLE order_events (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  order_id TEXT NOT NULL REFERENCES orders (id) ON DELETE CASCADE,
  status TEXT NOT NULL,
  note TEXT,
  created_at INTEGER NOT NULL
);
CREATE INDEX idx_order_events_order ON order_events (order_id);

CREATE TABLE devices (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  serial TEXT NOT NULL UNIQUE,       -- printed on the device / advertised over BLE
  name TEXT NOT NULL,
  config TEXT,                       -- JSON NannosConfig (looks)
  firmware TEXT,
  order_id TEXT REFERENCES orders (id) ON DELETE SET NULL,
  last_seen_at INTEGER,
  created_at INTEGER NOT NULL
);
CREATE INDEX idx_devices_user ON devices (user_id);

CREATE TABLE audit_log (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  actor_id TEXT,
  actor_email TEXT,
  action TEXT NOT NULL,
  target TEXT,
  detail TEXT,
  created_at INTEGER NOT NULL
);
CREATE INDEX idx_audit_created ON audit_log (created_at);

CREATE TABLE page_views (
  day TEXT NOT NULL,                 -- YYYY-MM-DD (UTC)
  path TEXT NOT NULL,
  views INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (day, path)
);
