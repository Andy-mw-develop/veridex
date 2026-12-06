-- Estructura de la base de Veridex (sin datos). Los datos iniciales los carga backend/seed.py.
--
-- PostgreSQL database dump
--

\restrict k6l1f5ZZbrR6nCRKbPfqnfPwmBYESfcWQfz9Rljg8eMjzoPfcmfoBvdB98xLvfp

-- Dumped from database version 18.6
-- Dumped by pg_dump version 18.6

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: fn_correccion_marca_pendiente(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_correccion_marca_pendiente() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    UPDATE inspecciones SET estado = 'pendiente' WHERE id = NEW.inspeccion_id;
    RETURN NEW;
END;
$$;


ALTER FUNCTION public.fn_correccion_marca_pendiente() OWNER TO postgres;

--
-- Name: fn_validacion_actualiza_estado(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_validacion_actualiza_estado() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    UPDATE inspecciones SET estado = NEW.resultado WHERE id = NEW.inspeccion_id;
    RETURN NEW;
END;
$$;


ALTER FUNCTION public.fn_validacion_actualiza_estado() OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: anotaciones_referencia; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.anotaciones_referencia (
    id integer NOT NULL,
    imagen_id integer NOT NULL,
    tipo_defecto_id integer NOT NULL,
    bounding_box jsonb,
    anotado_por integer NOT NULL
);


ALTER TABLE public.anotaciones_referencia OWNER TO postgres;

--
-- Name: anotaciones_referencia_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.anotaciones_referencia_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.anotaciones_referencia_id_seq OWNER TO postgres;

--
-- Name: anotaciones_referencia_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.anotaciones_referencia_id_seq OWNED BY public.anotaciones_referencia.id;


--
-- Name: categorias_calidad; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.categorias_calidad (
    id smallint NOT NULL,
    nombre character varying(30) NOT NULL,
    color character varying(7) NOT NULL,
    nivel smallint NOT NULL
);


ALTER TABLE public.categorias_calidad OWNER TO postgres;

--
-- Name: categorias_calidad_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.categorias_calidad_id_seq
    AS smallint
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.categorias_calidad_id_seq OWNER TO postgres;

--
-- Name: categorias_calidad_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.categorias_calidad_id_seq OWNED BY public.categorias_calidad.id;


--
-- Name: correcciones; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.correcciones (
    id integer NOT NULL,
    inspeccion_id integer NOT NULL,
    operario_id integer NOT NULL,
    categoria_sugerida_id smallint,
    ia_correcta boolean NOT NULL,
    tipo_error character varying(30),
    comentario text,
    fecha timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT correcciones_check CHECK ((ia_correcta OR (tipo_error IS NOT NULL))),
    CONSTRAINT correcciones_tipo_error_check CHECK (((tipo_error)::text = ANY ((ARRAY['deberia_ser_primera'::character varying, 'deberia_ser_tercera'::character varying, 'no_detecto_defecto'::character varying, 'falso_positivo'::character varying])::text[])))
);


ALTER TABLE public.correcciones OWNER TO postgres;

--
-- Name: correcciones_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.correcciones_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.correcciones_id_seq OWNER TO postgres;

--
-- Name: correcciones_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.correcciones_id_seq OWNED BY public.correcciones.id;


--
-- Name: dataset_imagenes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.dataset_imagenes (
    dataset_id integer NOT NULL,
    imagen_id integer NOT NULL,
    split character varying(10) DEFAULT 'train'::character varying NOT NULL,
    CONSTRAINT dataset_imagenes_split_check CHECK (((split)::text = ANY ((ARRAY['train'::character varying, 'val'::character varying, 'test'::character varying])::text[])))
);


ALTER TABLE public.dataset_imagenes OWNER TO postgres;

--
-- Name: datasets; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.datasets (
    id integer NOT NULL,
    producto_id integer NOT NULL,
    creado_por integer NOT NULL,
    nombre character varying(100) NOT NULL,
    descripcion text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.datasets OWNER TO postgres;

--
-- Name: datasets_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.datasets_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.datasets_id_seq OWNER TO postgres;

--
-- Name: datasets_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.datasets_id_seq OWNED BY public.datasets.id;


--
-- Name: entrenamientos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.entrenamientos (
    id integer NOT NULL,
    dataset_id integer NOT NULL,
    modelo_resultado_id integer,
    ejecutado_por integer NOT NULL,
    modelo_base character varying(60),
    epocas integer,
    "precision" numeric(5,4),
    recall numeric(5,4),
    estado character varying(20) DEFAULT 'en_cola'::character varying NOT NULL,
    fecha_inicio timestamp with time zone,
    fecha_fin timestamp with time zone,
    CONSTRAINT entrenamientos_estado_check CHECK (((estado)::text = ANY ((ARRAY['en_cola'::character varying, 'entrenando'::character varying, 'completado'::character varying, 'fallido'::character varying])::text[])))
);


ALTER TABLE public.entrenamientos OWNER TO postgres;

--
-- Name: entrenamientos_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.entrenamientos_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.entrenamientos_id_seq OWNER TO postgres;

--
-- Name: entrenamientos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.entrenamientos_id_seq OWNED BY public.entrenamientos.id;


--
-- Name: imagenes_referencia; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.imagenes_referencia (
    id integer NOT NULL,
    producto_id integer NOT NULL,
    categoria_id smallint NOT NULL,
    inspeccion_id integer,
    subido_por integer NOT NULL,
    imagen_url text NOT NULL,
    origen character varying(20) DEFAULT 'manual'::character varying NOT NULL,
    estado_revision character varying(20) DEFAULT 'pendiente'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT imagenes_referencia_estado_revision_check CHECK (((estado_revision)::text = ANY ((ARRAY['pendiente'::character varying, 'aprobada'::character varying, 'descartada'::character varying])::text[]))),
    CONSTRAINT imagenes_referencia_origen_check CHECK (((origen)::text = ANY ((ARRAY['manual'::character varying, 'inspeccion'::character varying, 'correccion'::character varying])::text[])))
);


ALTER TABLE public.imagenes_referencia OWNER TO postgres;

--
-- Name: imagenes_referencia_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.imagenes_referencia_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.imagenes_referencia_id_seq OWNER TO postgres;

--
-- Name: imagenes_referencia_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.imagenes_referencia_id_seq OWNED BY public.imagenes_referencia.id;


--
-- Name: inspeccion_defectos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.inspeccion_defectos (
    id integer NOT NULL,
    inspeccion_id integer NOT NULL,
    tipo_defecto_id integer NOT NULL,
    confianza numeric(5,4),
    bounding_box jsonb,
    CONSTRAINT inspeccion_defectos_confianza_check CHECK (((confianza >= (0)::numeric) AND (confianza <= (1)::numeric)))
);


ALTER TABLE public.inspeccion_defectos OWNER TO postgres;

--
-- Name: inspeccion_defectos_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.inspeccion_defectos_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.inspeccion_defectos_id_seq OWNER TO postgres;

--
-- Name: inspeccion_defectos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.inspeccion_defectos_id_seq OWNED BY public.inspeccion_defectos.id;


--
-- Name: inspecciones; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.inspecciones (
    id integer NOT NULL,
    operario_id integer NOT NULL,
    producto_id integer NOT NULL,
    linea_id integer NOT NULL,
    modelo_ia_id integer,
    categoria_ia_id smallint NOT NULL,
    confianza numeric(5,4) NOT NULL,
    imagen_url text NOT NULL,
    estado character varying(20) DEFAULT 'sin_revisar'::character varying NOT NULL,
    fecha_escaneo timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT inspecciones_confianza_check CHECK (((confianza >= (0)::numeric) AND (confianza <= (1)::numeric))),
    CONSTRAINT inspecciones_estado_check CHECK (((estado)::text = ANY ((ARRAY['sin_revisar'::character varying, 'pendiente'::character varying, 'validado'::character varying, 'rechazado'::character varying])::text[])))
);


ALTER TABLE public.inspecciones OWNER TO postgres;

--
-- Name: inspecciones_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.inspecciones_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.inspecciones_id_seq OWNER TO postgres;

--
-- Name: inspecciones_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.inspecciones_id_seq OWNED BY public.inspecciones.id;


--
-- Name: lineas_produccion; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.lineas_produccion (
    id integer NOT NULL,
    nombre character varying(50) NOT NULL
);


ALTER TABLE public.lineas_produccion OWNER TO postgres;

--
-- Name: lineas_produccion_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.lineas_produccion_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.lineas_produccion_id_seq OWNER TO postgres;

--
-- Name: lineas_produccion_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.lineas_produccion_id_seq OWNED BY public.lineas_produccion.id;


--
-- Name: modelos_ia; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.modelos_ia (
    id integer NOT NULL,
    version character varying(30) NOT NULL,
    "precision" numeric(5,4),
    fecha_entrenamiento date,
    activo boolean DEFAULT false NOT NULL
);


ALTER TABLE public.modelos_ia OWNER TO postgres;

--
-- Name: modelos_ia_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.modelos_ia_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.modelos_ia_id_seq OWNER TO postgres;

--
-- Name: modelos_ia_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.modelos_ia_id_seq OWNED BY public.modelos_ia.id;


--
-- Name: notificaciones; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.notificaciones (
    id integer NOT NULL,
    usuario_id integer NOT NULL,
    inspeccion_id integer,
    tipo character varying(30) NOT NULL,
    mensaje text NOT NULL,
    leida boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.notificaciones OWNER TO postgres;

--
-- Name: notificaciones_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.notificaciones_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.notificaciones_id_seq OWNER TO postgres;

--
-- Name: notificaciones_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.notificaciones_id_seq OWNED BY public.notificaciones.id;


--
-- Name: productos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.productos (
    id integer NOT NULL,
    codigo character varying(30) NOT NULL,
    nombre character varying(100) NOT NULL,
    activo boolean DEFAULT true NOT NULL
);


ALTER TABLE public.productos OWNER TO postgres;

--
-- Name: productos_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.productos_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.productos_id_seq OWNER TO postgres;

--
-- Name: productos_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.productos_id_seq OWNED BY public.productos.id;


--
-- Name: reportes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.reportes (
    id integer NOT NULL,
    generado_por integer NOT NULL,
    tipo character varying(30) NOT NULL,
    fecha_desde date NOT NULL,
    fecha_hasta date NOT NULL,
    archivo_url text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.reportes OWNER TO postgres;

--
-- Name: reportes_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.reportes_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.reportes_id_seq OWNER TO postgres;

--
-- Name: reportes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.reportes_id_seq OWNED BY public.reportes.id;


--
-- Name: roles; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.roles (
    id smallint NOT NULL,
    nombre character varying(30) NOT NULL
);


ALTER TABLE public.roles OWNER TO postgres;

--
-- Name: roles_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.roles_id_seq
    AS smallint
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.roles_id_seq OWNER TO postgres;

--
-- Name: roles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.roles_id_seq OWNED BY public.roles.id;


--
-- Name: tipos_defecto; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.tipos_defecto (
    id integer NOT NULL,
    nombre character varying(80) NOT NULL,
    descripcion text
);


ALTER TABLE public.tipos_defecto OWNER TO postgres;

--
-- Name: tipos_defecto_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.tipos_defecto_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.tipos_defecto_id_seq OWNER TO postgres;

--
-- Name: tipos_defecto_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.tipos_defecto_id_seq OWNED BY public.tipos_defecto.id;


--
-- Name: usuarios; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.usuarios (
    id integer NOT NULL,
    rol_id smallint NOT NULL,
    nombre character varying(100) NOT NULL,
    correo character varying(150) NOT NULL,
    password_hash character varying(255) NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.usuarios OWNER TO postgres;

--
-- Name: usuarios_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.usuarios_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.usuarios_id_seq OWNER TO postgres;

--
-- Name: usuarios_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.usuarios_id_seq OWNED BY public.usuarios.id;


--
-- Name: v_distribucion_diaria; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.v_distribucion_diaria AS
 SELECT (i.fecha_escaneo)::date AS dia,
    c.nombre AS categoria,
    count(*) AS total,
    round(((100.0 * (count(*))::numeric) / sum(count(*)) OVER (PARTITION BY ((i.fecha_escaneo)::date))), 1) AS porcentaje
   FROM (public.inspecciones i
     JOIN public.categorias_calidad c ON ((c.id = i.categoria_ia_id)))
  GROUP BY ((i.fecha_escaneo)::date), c.nombre;


ALTER VIEW public.v_distribucion_diaria OWNER TO postgres;

--
-- Name: v_pruebas_por_validar; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.v_pruebas_por_validar AS
 SELECT i.id,
    p.nombre AS producto,
    u.nombre AS operario,
    l.nombre AS linea,
    c.nombre AS categoria_ia,
    i.fecha_escaneo
   FROM ((((public.inspecciones i
     JOIN public.productos p ON ((p.id = i.producto_id)))
     JOIN public.usuarios u ON ((u.id = i.operario_id)))
     JOIN public.lineas_produccion l ON ((l.id = i.linea_id)))
     JOIN public.categorias_calidad c ON ((c.id = i.categoria_ia_id)))
  WHERE ((i.estado)::text = 'pendiente'::text)
  ORDER BY i.fecha_escaneo DESC;


ALTER VIEW public.v_pruebas_por_validar OWNER TO postgres;

--
-- Name: v_resumen_operario_hoy; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.v_resumen_operario_hoy AS
 SELECT i.operario_id,
    count(*) FILTER (WHERE (c.nivel = 1)) AS primera,
    count(*) FILTER (WHERE (c.nivel = 2)) AS segunda,
    count(*) FILTER (WHERE (c.nivel = 3)) AS tercera
   FROM (public.inspecciones i
     JOIN public.categorias_calidad c ON ((c.id = i.categoria_ia_id)))
  WHERE ((i.fecha_escaneo)::date = CURRENT_DATE)
  GROUP BY i.operario_id;


ALTER VIEW public.v_resumen_operario_hoy OWNER TO postgres;

--
-- Name: validaciones; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.validaciones (
    id integer NOT NULL,
    inspeccion_id integer NOT NULL,
    supervisor_id integer NOT NULL,
    categoria_final_id smallint NOT NULL,
    resultado character varying(20) NOT NULL,
    comentario text,
    fecha timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT validaciones_resultado_check CHECK (((resultado)::text = ANY ((ARRAY['validado'::character varying, 'rechazado'::character varying])::text[])))
);


ALTER TABLE public.validaciones OWNER TO postgres;

--
-- Name: validaciones_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.validaciones_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.validaciones_id_seq OWNER TO postgres;

--
-- Name: validaciones_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.validaciones_id_seq OWNED BY public.validaciones.id;


--
-- Name: anotaciones_referencia id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.anotaciones_referencia ALTER COLUMN id SET DEFAULT nextval('public.anotaciones_referencia_id_seq'::regclass);


--
-- Name: categorias_calidad id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorias_calidad ALTER COLUMN id SET DEFAULT nextval('public.categorias_calidad_id_seq'::regclass);


--
-- Name: correcciones id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.correcciones ALTER COLUMN id SET DEFAULT nextval('public.correcciones_id_seq'::regclass);


--
-- Name: datasets id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.datasets ALTER COLUMN id SET DEFAULT nextval('public.datasets_id_seq'::regclass);


--
-- Name: entrenamientos id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entrenamientos ALTER COLUMN id SET DEFAULT nextval('public.entrenamientos_id_seq'::regclass);


--
-- Name: imagenes_referencia id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.imagenes_referencia ALTER COLUMN id SET DEFAULT nextval('public.imagenes_referencia_id_seq'::regclass);


--
-- Name: inspeccion_defectos id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.inspeccion_defectos ALTER COLUMN id SET DEFAULT nextval('public.inspeccion_defectos_id_seq'::regclass);


--
-- Name: inspecciones id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.inspecciones ALTER COLUMN id SET DEFAULT nextval('public.inspecciones_id_seq'::regclass);


--
-- Name: lineas_produccion id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lineas_produccion ALTER COLUMN id SET DEFAULT nextval('public.lineas_produccion_id_seq'::regclass);


--
-- Name: modelos_ia id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.modelos_ia ALTER COLUMN id SET DEFAULT nextval('public.modelos_ia_id_seq'::regclass);


--
-- Name: notificaciones id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.notificaciones ALTER COLUMN id SET DEFAULT nextval('public.notificaciones_id_seq'::regclass);


--
-- Name: productos id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.productos ALTER COLUMN id SET DEFAULT nextval('public.productos_id_seq'::regclass);


--
-- Name: reportes id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reportes ALTER COLUMN id SET DEFAULT nextval('public.reportes_id_seq'::regclass);


--
-- Name: roles id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.roles ALTER COLUMN id SET DEFAULT nextval('public.roles_id_seq'::regclass);


--
-- Name: tipos_defecto id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.tipos_defecto ALTER COLUMN id SET DEFAULT nextval('public.tipos_defecto_id_seq'::regclass);


--
-- Name: usuarios id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.usuarios ALTER COLUMN id SET DEFAULT nextval('public.usuarios_id_seq'::regclass);


--
-- Name: validaciones id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.validaciones ALTER COLUMN id SET DEFAULT nextval('public.validaciones_id_seq'::regclass);


--
-- Data for Name: anotaciones_referencia; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: categorias_calidad; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: correcciones; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: dataset_imagenes; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: datasets; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: entrenamientos; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: imagenes_referencia; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: inspeccion_defectos; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: inspecciones; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: lineas_produccion; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: modelos_ia; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: notificaciones; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: productos; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: reportes; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: roles; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: tipos_defecto; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: usuarios; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: validaciones; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Name: anotaciones_referencia_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--



--
-- Name: categorias_calidad_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--



--
-- Name: correcciones_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--



--
-- Name: datasets_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--



--
-- Name: entrenamientos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--



--
-- Name: imagenes_referencia_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--



--
-- Name: inspeccion_defectos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--



--
-- Name: inspecciones_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--



--
-- Name: lineas_produccion_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--



--
-- Name: modelos_ia_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--



--
-- Name: notificaciones_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--



--
-- Name: productos_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--



--
-- Name: reportes_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--



--
-- Name: roles_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--



--
-- Name: tipos_defecto_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--



--
-- Name: usuarios_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--



--
-- Name: validaciones_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--



--
-- Name: anotaciones_referencia anotaciones_referencia_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.anotaciones_referencia
    ADD CONSTRAINT anotaciones_referencia_pkey PRIMARY KEY (id);


--
-- Name: categorias_calidad categorias_calidad_nivel_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorias_calidad
    ADD CONSTRAINT categorias_calidad_nivel_key UNIQUE (nivel);


--
-- Name: categorias_calidad categorias_calidad_nombre_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorias_calidad
    ADD CONSTRAINT categorias_calidad_nombre_key UNIQUE (nombre);


--
-- Name: categorias_calidad categorias_calidad_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categorias_calidad
    ADD CONSTRAINT categorias_calidad_pkey PRIMARY KEY (id);


--
-- Name: correcciones correcciones_inspeccion_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.correcciones
    ADD CONSTRAINT correcciones_inspeccion_id_key UNIQUE (inspeccion_id);


--
-- Name: correcciones correcciones_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.correcciones
    ADD CONSTRAINT correcciones_pkey PRIMARY KEY (id);


--
-- Name: dataset_imagenes dataset_imagenes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.dataset_imagenes
    ADD CONSTRAINT dataset_imagenes_pkey PRIMARY KEY (dataset_id, imagen_id);


--
-- Name: datasets datasets_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.datasets
    ADD CONSTRAINT datasets_pkey PRIMARY KEY (id);


--
-- Name: entrenamientos entrenamientos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entrenamientos
    ADD CONSTRAINT entrenamientos_pkey PRIMARY KEY (id);


--
-- Name: imagenes_referencia imagenes_referencia_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.imagenes_referencia
    ADD CONSTRAINT imagenes_referencia_pkey PRIMARY KEY (id);


--
-- Name: inspeccion_defectos inspeccion_defectos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.inspeccion_defectos
    ADD CONSTRAINT inspeccion_defectos_pkey PRIMARY KEY (id);


--
-- Name: inspecciones inspecciones_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.inspecciones
    ADD CONSTRAINT inspecciones_pkey PRIMARY KEY (id);


--
-- Name: lineas_produccion lineas_produccion_nombre_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lineas_produccion
    ADD CONSTRAINT lineas_produccion_nombre_key UNIQUE (nombre);


--
-- Name: lineas_produccion lineas_produccion_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lineas_produccion
    ADD CONSTRAINT lineas_produccion_pkey PRIMARY KEY (id);


--
-- Name: modelos_ia modelos_ia_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.modelos_ia
    ADD CONSTRAINT modelos_ia_pkey PRIMARY KEY (id);


--
-- Name: modelos_ia modelos_ia_version_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.modelos_ia
    ADD CONSTRAINT modelos_ia_version_key UNIQUE (version);


--
-- Name: notificaciones notificaciones_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.notificaciones
    ADD CONSTRAINT notificaciones_pkey PRIMARY KEY (id);


--
-- Name: productos productos_codigo_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.productos
    ADD CONSTRAINT productos_codigo_key UNIQUE (codigo);


--
-- Name: productos productos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.productos
    ADD CONSTRAINT productos_pkey PRIMARY KEY (id);


--
-- Name: reportes reportes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reportes
    ADD CONSTRAINT reportes_pkey PRIMARY KEY (id);


--
-- Name: roles roles_nombre_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_nombre_key UNIQUE (nombre);


--
-- Name: roles roles_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_pkey PRIMARY KEY (id);


--
-- Name: tipos_defecto tipos_defecto_nombre_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.tipos_defecto
    ADD CONSTRAINT tipos_defecto_nombre_key UNIQUE (nombre);


--
-- Name: tipos_defecto tipos_defecto_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.tipos_defecto
    ADD CONSTRAINT tipos_defecto_pkey PRIMARY KEY (id);


--
-- Name: usuarios usuarios_correo_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_correo_key UNIQUE (correo);


--
-- Name: usuarios usuarios_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_pkey PRIMARY KEY (id);


--
-- Name: validaciones validaciones_inspeccion_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.validaciones
    ADD CONSTRAINT validaciones_inspeccion_id_key UNIQUE (inspeccion_id);


--
-- Name: validaciones validaciones_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.validaciones
    ADD CONSTRAINT validaciones_pkey PRIMARY KEY (id);


--
-- Name: idx_anot_imagen; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_anot_imagen ON public.anotaciones_referencia USING btree (imagen_id);


--
-- Name: idx_imgref_categoria; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_imgref_categoria ON public.imagenes_referencia USING btree (categoria_id);


--
-- Name: idx_imgref_estado; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_imgref_estado ON public.imagenes_referencia USING btree (estado_revision);


--
-- Name: idx_imgref_producto; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_imgref_producto ON public.imagenes_referencia USING btree (producto_id);


--
-- Name: idx_insp_categoria; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_insp_categoria ON public.inspecciones USING btree (categoria_ia_id);


--
-- Name: idx_insp_estado; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_insp_estado ON public.inspecciones USING btree (estado);


--
-- Name: idx_insp_fecha; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_insp_fecha ON public.inspecciones USING btree (fecha_escaneo DESC);


--
-- Name: idx_insp_operario; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_insp_operario ON public.inspecciones USING btree (operario_id, fecha_escaneo DESC);


--
-- Name: idx_inspdef_insp; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_inspdef_insp ON public.inspeccion_defectos USING btree (inspeccion_id);


--
-- Name: idx_notif_usuario; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_notif_usuario ON public.notificaciones USING btree (usuario_id, leida);


--
-- Name: idx_usuarios_rol; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_usuarios_rol ON public.usuarios USING btree (rol_id);


--
-- Name: uq_modelo_activo; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_modelo_activo ON public.modelos_ia USING btree (activo) WHERE activo;


--
-- Name: correcciones trg_correccion_pendiente; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_correccion_pendiente AFTER INSERT ON public.correcciones FOR EACH ROW EXECUTE FUNCTION public.fn_correccion_marca_pendiente();


--
-- Name: validaciones trg_validacion_estado; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_validacion_estado AFTER INSERT ON public.validaciones FOR EACH ROW EXECUTE FUNCTION public.fn_validacion_actualiza_estado();


--
-- Name: anotaciones_referencia anotaciones_referencia_anotado_por_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.anotaciones_referencia
    ADD CONSTRAINT anotaciones_referencia_anotado_por_fkey FOREIGN KEY (anotado_por) REFERENCES public.usuarios(id);


--
-- Name: anotaciones_referencia anotaciones_referencia_imagen_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.anotaciones_referencia
    ADD CONSTRAINT anotaciones_referencia_imagen_id_fkey FOREIGN KEY (imagen_id) REFERENCES public.imagenes_referencia(id) ON DELETE CASCADE;


--
-- Name: anotaciones_referencia anotaciones_referencia_tipo_defecto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.anotaciones_referencia
    ADD CONSTRAINT anotaciones_referencia_tipo_defecto_id_fkey FOREIGN KEY (tipo_defecto_id) REFERENCES public.tipos_defecto(id);


--
-- Name: correcciones correcciones_categoria_sugerida_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.correcciones
    ADD CONSTRAINT correcciones_categoria_sugerida_id_fkey FOREIGN KEY (categoria_sugerida_id) REFERENCES public.categorias_calidad(id);


--
-- Name: correcciones correcciones_inspeccion_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.correcciones
    ADD CONSTRAINT correcciones_inspeccion_id_fkey FOREIGN KEY (inspeccion_id) REFERENCES public.inspecciones(id) ON DELETE CASCADE;


--
-- Name: correcciones correcciones_operario_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.correcciones
    ADD CONSTRAINT correcciones_operario_id_fkey FOREIGN KEY (operario_id) REFERENCES public.usuarios(id);


--
-- Name: dataset_imagenes dataset_imagenes_dataset_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.dataset_imagenes
    ADD CONSTRAINT dataset_imagenes_dataset_id_fkey FOREIGN KEY (dataset_id) REFERENCES public.datasets(id) ON DELETE CASCADE;


--
-- Name: dataset_imagenes dataset_imagenes_imagen_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.dataset_imagenes
    ADD CONSTRAINT dataset_imagenes_imagen_id_fkey FOREIGN KEY (imagen_id) REFERENCES public.imagenes_referencia(id) ON DELETE CASCADE;


--
-- Name: datasets datasets_creado_por_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.datasets
    ADD CONSTRAINT datasets_creado_por_fkey FOREIGN KEY (creado_por) REFERENCES public.usuarios(id);


--
-- Name: datasets datasets_producto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.datasets
    ADD CONSTRAINT datasets_producto_id_fkey FOREIGN KEY (producto_id) REFERENCES public.productos(id);


--
-- Name: entrenamientos entrenamientos_dataset_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entrenamientos
    ADD CONSTRAINT entrenamientos_dataset_id_fkey FOREIGN KEY (dataset_id) REFERENCES public.datasets(id);


--
-- Name: entrenamientos entrenamientos_ejecutado_por_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entrenamientos
    ADD CONSTRAINT entrenamientos_ejecutado_por_fkey FOREIGN KEY (ejecutado_por) REFERENCES public.usuarios(id);


--
-- Name: entrenamientos entrenamientos_modelo_resultado_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entrenamientos
    ADD CONSTRAINT entrenamientos_modelo_resultado_id_fkey FOREIGN KEY (modelo_resultado_id) REFERENCES public.modelos_ia(id);


--
-- Name: imagenes_referencia fk_imgref_inspeccion; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.imagenes_referencia
    ADD CONSTRAINT fk_imgref_inspeccion FOREIGN KEY (inspeccion_id) REFERENCES public.inspecciones(id) ON DELETE SET NULL;


--
-- Name: imagenes_referencia imagenes_referencia_categoria_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.imagenes_referencia
    ADD CONSTRAINT imagenes_referencia_categoria_id_fkey FOREIGN KEY (categoria_id) REFERENCES public.categorias_calidad(id);


--
-- Name: imagenes_referencia imagenes_referencia_producto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.imagenes_referencia
    ADD CONSTRAINT imagenes_referencia_producto_id_fkey FOREIGN KEY (producto_id) REFERENCES public.productos(id);


--
-- Name: imagenes_referencia imagenes_referencia_subido_por_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.imagenes_referencia
    ADD CONSTRAINT imagenes_referencia_subido_por_fkey FOREIGN KEY (subido_por) REFERENCES public.usuarios(id);


--
-- Name: inspeccion_defectos inspeccion_defectos_inspeccion_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.inspeccion_defectos
    ADD CONSTRAINT inspeccion_defectos_inspeccion_id_fkey FOREIGN KEY (inspeccion_id) REFERENCES public.inspecciones(id) ON DELETE CASCADE;


--
-- Name: inspeccion_defectos inspeccion_defectos_tipo_defecto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.inspeccion_defectos
    ADD CONSTRAINT inspeccion_defectos_tipo_defecto_id_fkey FOREIGN KEY (tipo_defecto_id) REFERENCES public.tipos_defecto(id);


--
-- Name: inspecciones inspecciones_categoria_ia_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.inspecciones
    ADD CONSTRAINT inspecciones_categoria_ia_id_fkey FOREIGN KEY (categoria_ia_id) REFERENCES public.categorias_calidad(id);


--
-- Name: inspecciones inspecciones_linea_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.inspecciones
    ADD CONSTRAINT inspecciones_linea_id_fkey FOREIGN KEY (linea_id) REFERENCES public.lineas_produccion(id);


--
-- Name: inspecciones inspecciones_modelo_ia_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.inspecciones
    ADD CONSTRAINT inspecciones_modelo_ia_id_fkey FOREIGN KEY (modelo_ia_id) REFERENCES public.modelos_ia(id);


--
-- Name: inspecciones inspecciones_operario_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.inspecciones
    ADD CONSTRAINT inspecciones_operario_id_fkey FOREIGN KEY (operario_id) REFERENCES public.usuarios(id);


--
-- Name: inspecciones inspecciones_producto_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.inspecciones
    ADD CONSTRAINT inspecciones_producto_id_fkey FOREIGN KEY (producto_id) REFERENCES public.productos(id);


--
-- Name: notificaciones notificaciones_inspeccion_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.notificaciones
    ADD CONSTRAINT notificaciones_inspeccion_id_fkey FOREIGN KEY (inspeccion_id) REFERENCES public.inspecciones(id) ON DELETE CASCADE;


--
-- Name: notificaciones notificaciones_usuario_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.notificaciones
    ADD CONSTRAINT notificaciones_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES public.usuarios(id) ON DELETE CASCADE;


--
-- Name: reportes reportes_generado_por_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.reportes
    ADD CONSTRAINT reportes_generado_por_fkey FOREIGN KEY (generado_por) REFERENCES public.usuarios(id);


--
-- Name: usuarios usuarios_rol_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_rol_id_fkey FOREIGN KEY (rol_id) REFERENCES public.roles(id);


--
-- Name: validaciones validaciones_categoria_final_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.validaciones
    ADD CONSTRAINT validaciones_categoria_final_id_fkey FOREIGN KEY (categoria_final_id) REFERENCES public.categorias_calidad(id);


--
-- Name: validaciones validaciones_inspeccion_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.validaciones
    ADD CONSTRAINT validaciones_inspeccion_id_fkey FOREIGN KEY (inspeccion_id) REFERENCES public.inspecciones(id) ON DELETE CASCADE;


--
-- Name: validaciones validaciones_supervisor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.validaciones
    ADD CONSTRAINT validaciones_supervisor_id_fkey FOREIGN KEY (supervisor_id) REFERENCES public.usuarios(id);


--
-- PostgreSQL database dump complete
--

\unrestrict k6l1f5ZZbrR6nCRKbPfqnfPwmBYESfcWQfz9Rljg8eMjzoPfcmfoBvdB98xLvfp

