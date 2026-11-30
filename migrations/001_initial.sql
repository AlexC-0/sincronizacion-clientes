CREATE TABLE IF NOT EXISTS clientes (
  org_id varchar(18) NOT NULL,
  account_id varchar(18) NOT NULL,
  version integer NOT NULL CHECK (version > 0),
  nombre varchar(255) NOT NULL CHECK (length(btrim(nombre)) > 0),
  telefono varchar(40),
  operacion_id uuid NOT NULL UNIQUE,
  actualizado_en timestamptz NOT NULL DEFAULT clock_timestamp(),
  PRIMARY KEY (org_id, account_id)
);
CREATE TABLE IF NOT EXISTS operaciones (
  operacion_id uuid PRIMARY KEY,
  contenido text NOT NULL,
  http_status integer NOT NULL CHECK (http_status IN (200, 409, 422)),
  recibo jsonb NOT NULL,
  creado_en timestamptz NOT NULL DEFAULT clock_timestamp()
);
