-- SmartDespensa - Esquema de la base de datos (MySQL 8.0)
-- TFC 2º DAM - Derlis Enríquez Quevedo

CREATE DATABASE IF NOT EXISTS smartdespensa
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;

USE smartdespensa;

-- 1. USUARIOS Y HOGARES 

CREATE TABLE usuario (
    id                BIGINT       NOT NULL AUTO_INCREMENT,
    nombre            VARCHAR(80)  NOT NULL,
    email             VARCHAR(190) NOT NULL,
    password_hash     VARCHAR(100) NOT NULL,              -- nunca la contraseña en claro
    rol               ENUM('USUARIO', 'ADMIN') NOT NULL DEFAULT 'USUARIO',
    activo            BOOLEAN      NOT NULL DEFAULT TRUE, -- FALSE = dado de baja
    reset_codigo_hash VARCHAR(100) NULL,                  -- olvido de contraseña
    reset_expira_en   DATETIME     NULL,
    reset_intentos    TINYINT      NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    CONSTRAINT uq_usuario_email UNIQUE (email)
);

CREATE TABLE hogar (
    id                BIGINT      NOT NULL AUTO_INCREMENT,
    nombre            VARCHAR(80) NOT NULL,
    codigo_invitacion VARCHAR(20) NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uq_hogar_codigo UNIQUE (codigo_invitacion)
);

-- Relación N:M: un usuario puede estar en varios hogares.
CREATE TABLE miembro_hogar (
    usuario_id BIGINT NOT NULL,
    hogar_id   BIGINT NOT NULL,
    rol        ENUM('PROPIETARIO', 'MIEMBRO') NOT NULL DEFAULT 'MIEMBRO',
    PRIMARY KEY (usuario_id, hogar_id),
    CONSTRAINT fk_miembro_usuario FOREIGN KEY (usuario_id) REFERENCES usuario (id),
    CONSTRAINT fk_miembro_hogar   FOREIGN KEY (hogar_id)   REFERENCES hogar (id)
);

-- 2. CATÁLOGO DE PRODUCTOS

-- Lo que pide una receta: "arroz".
CREATE TABLE ingrediente (
    id        BIGINT       NOT NULL AUTO_INCREMENT,
    nombre_es VARCHAR(100) NOT NULL,
    nombre_en VARCHAR(100) NULL,                          -- para buscar en Spoonacular
    PRIMARY KEY (id),
    CONSTRAINT uq_ingrediente_nombre UNIQUE (nombre_es)
);

-- Lo que se compra: "Arroz blanco 1 kg" (contenido 1000, unidad G).
CREATE TABLE producto (
    id             BIGINT        NOT NULL AUTO_INCREMENT,
    hogar_id       BIGINT        NULL,                    -- NULL = catálogo común
    ingrediente_id BIGINT        NULL,
    nombre         VARCHAR(150)  NOT NULL,
    categoria      ENUM('LACTEOS', 'CARNE', 'PESCADO', 'FRUTA', 'VERDURA', 'CEREALES',
                        'CONSERVAS', 'CONGELADOS', 'BEBIDAS', 'LIMPIEZA', 'OTROS')
                                 NOT NULL DEFAULT 'OTROS',
    contenido      DECIMAL(10,3) NOT NULL DEFAULT 1,
    unidad         ENUM('G', 'ML', 'UD') NOT NULL DEFAULT 'UD',
    kcal_ref       DECIMAL(7,2)  NULL,                    -- por 100 g, 100 ml o por unidad
    PRIMARY KEY (id),
    CONSTRAINT fk_producto_hogar       FOREIGN KEY (hogar_id)       REFERENCES hogar (id),
    CONSTRAINT fk_producto_ingrediente FOREIGN KEY (ingrediente_id) REFERENCES ingrediente (id),
    CONSTRAINT ck_producto_contenido   CHECK (contenido > 0)
);

-- 3. RECETAS 

-- Receta propia: con título. Receta externa: basta con su spoonacular_id.
CREATE TABLE receta (
    id             BIGINT       NOT NULL AUTO_INCREMENT,
    titulo         VARCHAR(150) NULL,
    spoonacular_id BIGINT       NULL,
    instrucciones  TEXT         NULL,
    raciones       SMALLINT     NULL,
    PRIMARY KEY (id),
    CONSTRAINT uq_receta_spoonacular UNIQUE (spoonacular_id),
    CONSTRAINT ck_receta_origen CHECK (titulo IS NOT NULL OR spoonacular_id IS NOT NULL)
);

CREATE TABLE receta_ingrediente (
    receta_id      BIGINT        NOT NULL,
    ingrediente_id BIGINT        NOT NULL,
    cantidad       DECIMAL(10,3) NOT NULL,
    unidad         ENUM('G', 'ML', 'UD') NOT NULL,
    PRIMARY KEY (receta_id, ingrediente_id),
    CONSTRAINT fk_recing_receta      FOREIGN KEY (receta_id)      REFERENCES receta (id),
    CONSTRAINT fk_recing_ingrediente FOREIGN KEY (ingrediente_id) REFERENCES ingrediente (id),
    CONSTRAINT ck_recing_cantidad    CHECK (cantidad > 0)
);

-- 4. TICKETS CON IA 

CREATE TABLE ticket (
    id           BIGINT        NOT NULL AUTO_INCREMENT,
    hogar_id     BIGINT        NOT NULL,
    usuario_id   BIGINT        NOT NULL,                  -- quién lo subió
    estado       ENUM('PROCESANDO', 'PENDIENTE_VALIDACION', 'CONFIRMADO', 'ERROR')
                               NOT NULL DEFAULT 'PROCESANDO',
    imagen_ruta  VARCHAR(255)  NOT NULL,
    imagen_hash  CHAR(64)      NOT NULL,                  -- SHA-256, detecta fotos repetidas
    comercio     VARCHAR(100)  NULL,
    fecha_compra DATE          NULL,
    total        DECIMAL(10,2) NULL,
    creado_en    DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_ticket_hogar   FOREIGN KEY (hogar_id)   REFERENCES hogar (id),
    CONSTRAINT fk_ticket_usuario FOREIGN KEY (usuario_id) REFERENCES usuario (id)
);

CREATE TABLE ticket_linea (
    id             BIGINT        NOT NULL AUTO_INCREMENT,
    ticket_id      BIGINT        NOT NULL,
    producto_id    BIGINT        NULL,                    -- NULL hasta que se asocia a un producto
    nombre         VARCHAR(150)  NOT NULL,
    cantidad_ia    DECIMAL(10,3) NULL,                    -- NULL = añadida a mano
    cantidad_final DECIMAL(10,3) NOT NULL,                -- 0 = descartada por el usuario
    precio_total   DECIMAL(10,2) NULL,
    PRIMARY KEY (id),
    CONSTRAINT fk_linea_ticket   FOREIGN KEY (ticket_id)   REFERENCES ticket (id),
    CONSTRAINT fk_linea_producto FOREIGN KEY (producto_id) REFERENCES producto (id),
    CONSTRAINT ck_linea_cantidad CHECK (cantidad_final >= 0)
);

-- 5. DESPENSA, LISTA DE LA COMPRA Y CONSUMO

-- Un producto en la despensa de un hogar. Su stock es la suma de sus lotes.
CREATE TABLE inventario (
    id           BIGINT        NOT NULL AUTO_INCREMENT,
    hogar_id     BIGINT        NOT NULL,
    producto_id  BIGINT        NOT NULL,
    stock_minimo DECIMAL(10,3) NOT NULL DEFAULT 1,
    PRIMARY KEY (id),
    CONSTRAINT uq_inventario_hogar_producto UNIQUE (hogar_id, producto_id),
    CONSTRAINT fk_inventario_hogar    FOREIGN KEY (hogar_id)    REFERENCES hogar (id),
    CONSTRAINT fk_inventario_producto FOREIGN KEY (producto_id) REFERENCES producto (id),
    CONSTRAINT ck_inventario_minimo   CHECK (stock_minimo >= 0)
);

CREATE TABLE lote (
    id              BIGINT        NOT NULL AUTO_INCREMENT,
    inventario_id   BIGINT        NOT NULL,
    ticket_linea_id BIGINT        NULL,                   -- NULL = añadido sin ticket
    cantidad        DECIMAL(10,3) NOT NULL,               -- lo que queda, en unidades de producto
    ubicacion       ENUM('DESPENSA', 'NEVERA', 'CONGELADOR') NOT NULL DEFAULT 'DESPENSA',
    fecha_caducidad DATE          NULL,
    PRIMARY KEY (id),
    CONSTRAINT fk_lote_inventario FOREIGN KEY (inventario_id)   REFERENCES inventario (id),
    CONSTRAINT fk_lote_linea      FOREIGN KEY (ticket_linea_id) REFERENCES ticket_linea (id),
    CONSTRAINT ck_lote_cantidad   CHECK (cantidad >= 0)   -- el stock nunca es negativo (CU005)
);

CREATE TABLE lista_compra (
    id              BIGINT        NOT NULL AUTO_INCREMENT,
    hogar_id        BIGINT        NOT NULL,
    producto_id     BIGINT        NOT NULL,
    ticket_linea_id BIGINT        NULL,                   -- compra que lo tachó (CU004)
    cantidad        DECIMAL(10,3) NOT NULL DEFAULT 1,
    estado          ENUM('PENDIENTE', 'COMPRADO') NOT NULL DEFAULT 'PENDIENTE',
    origen          ENUM('AUTOMATICO', 'MANUAL')  NOT NULL DEFAULT 'MANUAL',
    PRIMARY KEY (id),
    CONSTRAINT fk_lista_hogar    FOREIGN KEY (hogar_id)        REFERENCES hogar (id),
    CONSTRAINT fk_lista_producto FOREIGN KEY (producto_id)     REFERENCES producto (id),
    CONSTRAINT fk_lista_linea    FOREIGN KEY (ticket_linea_id) REFERENCES ticket_linea (id),
    CONSTRAINT ck_lista_cantidad CHECK (cantidad > 0)
);

-- Un producto solo puede estar PENDIENTE una vez por hogar.
-- Si está COMPRADO, el CASE devuelve NULL, y UNIQUE permite repetir los NULL:
-- así se conserva el historial de compras.
CREATE UNIQUE INDEX uq_lista_pendiente
    ON lista_compra (hogar_id, (CASE WHEN estado = 'PENDIENTE' THEN producto_id END));

-- Historial: quién gastó qué, cuándo, cuánto y por qué.
CREATE TABLE consumo (
    id         BIGINT        NOT NULL AUTO_INCREMENT,
    lote_id    BIGINT        NOT NULL,
    usuario_id BIGINT        NOT NULL,
    receta_id  BIGINT        NULL,                        -- solo si el motivo es RECETA
    motivo     ENUM('CONSUMO', 'RECETA', 'CADUCADO') NOT NULL DEFAULT 'CONSUMO',
    cantidad   DECIMAL(10,3) NOT NULL,
    kcal       DECIMAL(9,2)  NULL,
    fecha      DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_consumo_lote     FOREIGN KEY (lote_id)    REFERENCES lote (id),
    CONSTRAINT fk_consumo_usuario  FOREIGN KEY (usuario_id) REFERENCES usuario (id),
    CONSTRAINT fk_consumo_receta   FOREIGN KEY (receta_id)  REFERENCES receta (id),
    CONSTRAINT ck_consumo_cantidad CHECK (cantidad > 0)
);

-- Comprobación: deben salir 13 tablas.
SHOW TABLES;
