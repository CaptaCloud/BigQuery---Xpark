/* =====================================================================
   Base [BigQuery] en 10.112.42.4
   Tablas destino de los scripts del repo GitHub captasoluciones-eng/Ejecucion_completa
   Generado el 17-12-2026 a partir del esquema real de
   lookerstudio-consolidacion.DatosLooker_USC_V2 (BigQuery).

   - Idempotente: solo crea lo que no existe; no borra ni modifica datos.
   - Mismos nombres de tabla y columna que en BigQuery (mapeo 1 a 1).
   - Tipos: STRING -> NVARCHAR (largo maximo real x1.5, redondeado),
            INT64 -> INT (se verifico que ningun valor excede INT),
            FLOAT64 -> FLOAT, TIMESTAMP -> DATETIME2(3).
   - Todos los scripts reemplazan la tabla completa en cada corrida
     (WRITE_TRUNCATE): la API debe hacer TRUNCATE + INSERT.
   - FechaCarga se llena sola (DEFAULT); la API no necesita enviarla.

   Script Python                      -> Tabla                          Filas hoy   Frecuencia
   Analisis de quitas y convenios.py  -> ConsolidadoConvenios               673,203   Simulador_de_Quitas.yml - domingo 08:00 UTC
   CanjeMesActual.py                  -> CanjeMesActual                      23,683   CanjeMesActual.yml - cada hora
   CatalogoClientes.py                -> CatalogoCliente                    393,160   CanjeMesActual.yml - cada hora
   CobranzaEstimada.py                -> CobranzaEstimada                 4,154,246   NuevosKPIS.yml - cada hora
   CobranzaEstimadaSucursales.py      -> CobranzaEstimadaSucursalesKPI       10,219   NuevosKPIS.yml - cada hora
   CobranzaEstimadakpis.py            -> CobranzaEstimadakpis             3,343,966   EstimadayVigente.yml - cada hora
   CobranzaVigente.py                 -> CobranzaVigente                  2,504,868   NINGUNO (ultima carga 31-jul-2026)
   CobranzaVigenteKpis.py             -> CobranzaVigentekpis              1,539,808   EstimadayVigente.yml - cada hora
   Comportamiento_de_pago.py          -> Comportamiento_de_pago              32,567   Rechazos.yml - cada hora
   ComportamientodeLineadeCredito.py  -> ComportamientodeLineadeCredito       8,850   Rechazos.yml - cada hora
   CreditosActivos10.py               -> Full                             2,365,169   CreditosActivos10.yml - cada hora
   Detallado de Canje.py              -> DetalladoDeCanje                17,366,946   DetalladoDeCanje.yml - diario 11:00 UTC
   Enlace.py                          -> Enlace2                              8,867   Rechazos.yml - cada hora
   EvaluacionFinancieraGitHub.py      -> EvaluacionFinancieraBitacora         8,850   Rechazos.yml - cada hora
   Kpis's.py                          -> Kpis                               354,679   NuevosKPIS.yml + Rechazos.yml - cada hora (doble)
   PeticionesRechazadas.py            -> PeticionesRechazadas                 3,098   Rechazos.yml - cada hora
   Rentabilidad.py                    -> Rentabilidad                       682,069   Rechazos.yml - cada hora
   Reporte_Gastos.py                  -> Reporte_Gastos                      91,065   NuevosKPIS.yml + Rechazos.yml - cada hora (doble)
   simulador_quitas_final.py          -> Simulacion_de_quitas                15,078   Simulador_de_Quitas.yml - domingo 08:00 UTC

   Fuera de alcance: FIDEICOMISO.py y drive_io.py (conciliacion, generan Excel
   en Drive, no escriben tablas) y ejecucion_completa.py (solo orquesta).
   ===================================================================== */
IF DB_ID('BigQuery') IS NULL CREATE DATABASE [BigQuery];
GO
USE [BigQuery];
GO

/* ---------------------------------------------------------------------
   01) dbo.ConsolidadoConvenios
       Script: Analisis de quitas y convenios.py | Origen: abono/bloques/canje (Drive)
       Frecuencia: Simulador_de_Quitas.yml - domingo 08:00 UTC | Filas en BigQuery: 673,203
   --------------------------------------------------------------------- */
IF OBJECT_ID('dbo.ConsolidadoConvenios','U') IS NULL
CREATE TABLE dbo.[ConsolidadoConvenios] (
    [Codigo]                 NVARCHAR(20)    NULL,
    [NombreCompleto]         NVARCHAR(100)   NULL,
    [Sucursal]               NVARCHAR(50)    NULL,
    [PeriodoYM]              NVARCHAR(20)    NULL,
    [PeriodoYMD]             DATETIME2(3)    NULL,
    [Bloque]                 NVARCHAR(50)    NULL,
    [TipoDato]               NVARCHAR(20)    NULL,
    [Monto]                  FLOAT           NULL,
    [TotalCapitalTape]       FLOAT           NULL,
    [TotalCobranzaEstimada]  FLOAT           NULL,
    [TIR]                    FLOAT           NULL,
    [FechaCarga]             DATETIME2(0)    NOT NULL CONSTRAINT [DF_ConsolidadoConvenios_FechaCarga] DEFAULT SYSDATETIME()
);
GO

/* ---------------------------------------------------------------------
   02) dbo.CanjeMesActual
       Script: CanjeMesActual.py | Origen: CanjeMesActual.csv
       Frecuencia: CanjeMesActual.yml - cada hora | Filas en BigQuery: 23,683
   --------------------------------------------------------------------- */
IF OBJECT_ID('dbo.CanjeMesActual','U') IS NULL
CREATE TABLE dbo.[CanjeMesActual] (
    [Sucursal]                   NVARCHAR(50)    NULL,
    [Codigo]                     INT             NULL,
    [Nombrecompleto]             NVARCHAR(100)   NULL,
    [NumeroVale]                 NVARCHAR(20)    NULL,
    [MontoEntregado]             FLOAT           NULL,
    [PlazoPrestamo]              INT             NULL,
    [Periodo]                    INT             NULL,
    [FechaInicioPago]            NVARCHAR(20)    NULL,
    [Hora]                       NVARCHAR(20)    NULL,
    [TipoAbono]                  NVARCHAR(20)    NULL,
    [ApplicationName]            NVARCHAR(50)    NULL,
    [Estatus]                    NVARCHAR(20)    NULL,
    [PorcentajeDescuentoOrigen]  FLOAT           NULL,
    [PorcentajeDescuento]        FLOAT           NULL,
    [Plan]                       NVARCHAR(50)    NULL,
    [RowId]                      INT             NULL,
    [FechaCarga]                 DATETIME2(0)    NOT NULL CONSTRAINT [DF_CanjeMesActual_FechaCarga] DEFAULT SYSDATETIME()
);
GO

/* ---------------------------------------------------------------------
   03) dbo.CatalogoCliente
       Script: CatalogoClientes.py | Origen: CatalogoCliente.csv
       Frecuencia: CanjeMesActual.yml - cada hora | Filas en BigQuery: 393,160
   --------------------------------------------------------------------- */
IF OBJECT_ID('dbo.CatalogoCliente','U') IS NULL
CREATE TABLE dbo.[CatalogoCliente] (
    [Id]                          INT             NULL,
    [Nombre]                      NVARCHAR(100)   NULL,
    [ApellidoP]                   NVARCHAR(100)   NULL,
    [ApellidoM]                   NVARCHAR(100)   NULL,
    [Calle]                       NVARCHAR(150)   NULL,
    [CodigoPostal]                INT             NULL,
    [Estado]                      NVARCHAR(50)    NULL,
    [Municipio]                   NVARCHAR(100)   NULL,
    [Colonia]                     NVARCHAR(100)   NULL,
    [RFC]                         NVARCHAR(20)    NULL,
    [CURP]                        NVARCHAR(50)    NULL,
    [FechaNacimiento]             NVARCHAR(50)    NULL,
    [LugarNacimiento]             NVARCHAR(150)   NULL,
    [EstadoCivil]                 INT             NULL,
    [NombreCompletoConyugue]      NVARCHAR(150)   NULL,
    [FechaRegistro]               NVARCHAR(50)    NULL,
    [FechaBaja]                   NVARCHAR(50)    NULL,
    [UsuarioRegistro]             NVARCHAR(100)   NULL,
    [UsuarioBaja]                 NVARCHAR(100)   NULL,
    [Estatus]                     INT             NULL,
    [Tipo]                        INT             NULL,
    [EnlaceId]                    FLOAT           NULL,
    [Foto]                        NVARCHAR(MAX)   NULL,
    [Alias]                       NVARCHAR(100)   NULL,
    [NivelEstudios]               NVARCHAR(100)   NULL,
    [TipoPropiedad]               INT             NULL,
    [TelefonoCasa]                NVARCHAR(50)    NULL,
    [TelefonoOficina]             NVARCHAR(50)    NULL,
    [TelefonoCelular]             NVARCHAR(50)    NULL,
    [AntiguedadDomicilio]         INT             NULL,
    [CorreoElectronico]           NVARCHAR(150)   NULL,
    [OperadorTelefonia]           INT             NULL,
    [Codigo]                      INT             NULL,
    [ColoniaId]                   INT             NULL,
    [NumeroInt]                   NVARCHAR(20)    NULL,
    [NumeroExt]                   NVARCHAR(20)    NULL,
    [GrupoEnlaceId]               INT             NULL,
    [Sexo]                        INT             NULL,
    [Ocupacion]                   NVARCHAR(150)   NULL,
    [ComprobanteDomicilio]        INT             NULL,
    [EntreCalles]                 NVARCHAR(150)   NULL,
    [TipoIdentificacion]          INT             NULL,
    [NoDoctoIdentificacion]       NVARCHAR(50)    NULL,
    [EmitidaPor]                  NVARCHAR(50)    NULL,
    [OcupacionConyuge]            NVARCHAR(50)    NULL,
    [EmpresaDondeTrabajaConyuge]  NVARCHAR(150)   NULL,
    [AntiguedadTrabajoConyuge]    NVARCHAR(50)    NULL,
    [FechaEdito]                  NVARCHAR(50)    NULL,
    [UsuarioEdito]                NVARCHAR(100)   NULL,
    [ComentarioEstatus]           INT             NULL,
    [Enrolado]                    INT             NULL,
    [EstadoNacimiento]            FLOAT           NULL,
    [OcupacionId]                 INT             NULL,
    [OcupacionConyugueId]         INT             NULL,
    [RegimenConyugal]             INT             NULL,
    [IdentidadValidada]           INT             NULL,
    [UsuarioValidoPerfil]         NVARCHAR(50)    NULL,
    [FechaPerfilValidado]         NVARCHAR(50)    NULL,
    [EstatusFallecimiento]        INT             NULL,
    [FechaFallecimiento]          NVARCHAR(50)    NULL,
    [CausaFallecimiento]          INT             NULL,
    [FechaOnBoarding]             NVARCHAR(50)    NULL,
    [AspNetUserId]                NVARCHAR(100)   NULL,
    [FechaExpiracionIne]          NVARCHAR(50)    NULL,
    [FechaExpiracionComprobante]  NVARCHAR(50)    NULL,
    [FechaCarga]                  DATETIME2(0)    NOT NULL CONSTRAINT [DF_CatalogoCliente_FechaCarga] DEFAULT SYSDATETIME()
);
GO

/* ---------------------------------------------------------------------
   04) dbo.CobranzaEstimada
       Script: CobranzaEstimada.py | Origen: Estimada.csv
       Frecuencia: NuevosKPIS.yml - cada hora | Filas en BigQuery: 4,154,246
   --------------------------------------------------------------------- */
IF OBJECT_ID('dbo.CobranzaEstimada','U') IS NULL
CREATE TABLE dbo.[CobranzaEstimada] (
    [EnlaceId]             INT             NULL,
    [SucursalId]           INT             NULL,
    [FechaPagoProgramado]  NVARCHAR(20)    NULL,
    [TipoAbono]            NVARCHAR(20)    NULL,
    [PagoEstimado]         FLOAT           NULL,
    [Sucursal]             NVARCHAR(50)    NULL,
    [Codigo]               INT             NULL,
    [NombreCompleto]       NVARCHAR(100)   NULL,
    [Coordinador]          NVARCHAR(50)    NULL,
    [FechaCarga]           DATETIME2(0)    NOT NULL CONSTRAINT [DF_CobranzaEstimada_FechaCarga] DEFAULT SYSDATETIME()
);
GO

/* ---------------------------------------------------------------------
   05) dbo.CobranzaEstimadaSucursalesKPI
       Script: CobranzaEstimadaSucursales.py | Origen: CobranzaEstimadaSucursales.csv
       Frecuencia: NuevosKPIS.yml - cada hora | Filas en BigQuery: 10,219
   --------------------------------------------------------------------- */
IF OBJECT_ID('dbo.CobranzaEstimadaSucursalesKPI','U') IS NULL
CREATE TABLE dbo.[CobranzaEstimadaSucursalesKPI] (
    [SucursalId]           INT             NULL,
    [Sucursal]             NVARCHAR(50)    NULL,
    [FechaPagoProgramado]  NVARCHAR(50)    NULL,
    [CobranzaEstimada]     FLOAT           NULL,
    [Prepago]              FLOAT           NULL,
    [RecuperacionCartera]  FLOAT           NULL,
    [Vigente]              FLOAT           NULL,
    [CobranzaTotal]        FLOAT           NULL,
    [InicioCorte]          NVARCHAR(20)    NULL,
    [FinCorte]             NVARCHAR(20)    NULL,
    [FechaCarga]           DATETIME2(0)    NOT NULL CONSTRAINT [DF_CobranzaEstimadaSucursalesKPI_FechaCarga] DEFAULT SYSDATETIME()
);
GO

/* ---------------------------------------------------------------------
   06) dbo.CobranzaEstimadakpis
       Script: CobranzaEstimadakpis.py | Origen: Kpi_Estimada.csv
       Frecuencia: EstimadayVigente.yml - cada hora | Filas en BigQuery: 3,343,966
   --------------------------------------------------------------------- */
IF OBJECT_ID('dbo.CobranzaEstimadakpis','U') IS NULL
CREATE TABLE dbo.[CobranzaEstimadakpis] (
    [ProgramacionPagoId]   INT             NULL,
    [NumeroCredito]        NVARCHAR(20)    NULL,
    [PagareId]             INT             NULL,
    [FechaCorte]           NVARCHAR(20)    NULL,
    [FechaPago]            NVARCHAR(50)    NULL,
    [PagoProgramado]       FLOAT           NULL,
    [COBRANZA_ESTIMADA]    FLOAT           NULL,
    [Pago]                 FLOAT           NULL,
    [Capital]              FLOAT           NULL,
    [Intereses]            FLOAT           NULL,
    [Pena]                 FLOAT           NULL,
    [Mora]                 INT             NULL,
    [Seguro]               INT             NULL,
    [SeguroOpcional]       INT             NULL,
    [Estatus]              INT             NULL,
    [PorcentajeDescuento]  FLOAT           NULL,
    [SucursalId]           INT             NULL,
    [TipoAbono]            NVARCHAR(20)    NULL,
    [TipoAbonoId]          INT             NULL,
    [CondonacionValida]    FLOAT           NULL,
    [Sucursal]             NVARCHAR(50)    NULL,
    [Region]               NVARCHAR(20)    NULL,
    [Codigo]               INT             NULL,
    [NombreCompleto]       NVARCHAR(100)   NULL,
    [Condonado]            INT             NULL,
    [FechaCarga]           DATETIME2(0)    NOT NULL CONSTRAINT [DF_CobranzaEstimadakpis_FechaCarga] DEFAULT SYSDATETIME()
);
GO

/* ---------------------------------------------------------------------
   07) dbo.CobranzaVigente
       Script: CobranzaVigente.py | Origen: CobranzaEstimada.csv
       Frecuencia: NINGUNO (ultima carga 31-jul-2026) | Filas en BigQuery: 2,504,868
   --------------------------------------------------------------------- */
IF OBJECT_ID('dbo.CobranzaVigente','U') IS NULL
CREATE TABLE dbo.[CobranzaVigente] (
    [EnlaceId]             INT             NULL,
    [SucursalId]           INT             NULL,
    [ProgramacionPagoId]   INT             NULL,
    [FechaPagoProgramado]  NVARCHAR(20)    NULL,
    [FechaPago]            NVARCHAR(20)    NULL,
    [TipoAbono]            NVARCHAR(20)    NULL,
    [ImportePago]          FLOAT           NULL,
    [Moratorio]            FLOAT           NULL,
    [ImportePena]          FLOAT           NULL,
    [Sucursal]             NVARCHAR(50)    NULL,
    [Codigo]               INT             NULL,
    [NombreCompleto]       NVARCHAR(100)   NULL,
    [Coordinador]          NVARCHAR(50)    NULL,
    [FechaCarga]           DATETIME2(0)    NOT NULL CONSTRAINT [DF_CobranzaVigente_FechaCarga] DEFAULT SYSDATETIME()
);
GO

/* ---------------------------------------------------------------------
   08) dbo.CobranzaVigentekpis
       Script: CobranzaVigenteKpis.py | Origen: Kpi_Vigente.csv
       Frecuencia: EstimadayVigente.yml - cada hora | Filas en BigQuery: 1,539,808
   --------------------------------------------------------------------- */
IF OBJECT_ID('dbo.CobranzaVigentekpis','U') IS NULL
CREATE TABLE dbo.[CobranzaVigentekpis] (
    [Id]                        INT             NULL,
    [ProgramacionPagoId]        INT             NULL,
    [FechaPagoAbono]            NVARCHAR(50)    NULL,
    [FechaCorte]                NVARCHAR(20)    NULL,
    [ImportePago]               FLOAT           NULL,
    [PagoCapital]               FLOAT           NULL,
    [CapitalCapta]              FLOAT           NULL,
    [InteresesCapta]            FLOAT           NULL,
    [Moratorio]                 FLOAT           NULL,
    [ImportePena]               FLOAT           NULL,
    [Factor]                    FLOAT           NULL,
    [PagoEstimadoAbono]         FLOAT           NULL,
    [PagoMinimo]                FLOAT           NULL,
    [SeguroAbono]               FLOAT           NULL,
    [SeguroOpcionalAbono]       FLOAT           NULL,
    [PorcentajeDescuentoAbono]  FLOAT           NULL,
    [MedioPagoId]               INT             NULL,
    [FechaRegistro]             NVARCHAR(50)    NULL,
    [SucursalId]                INT             NULL,
    [TipoAbono]                 NVARCHAR(20)    NULL,
    [FiltroSP]                  INT             NULL,
    [PagoSinMora]               FLOAT           NULL,
    [DiasAtraso]                INT             NULL,
    [EstatusPago]               NVARCHAR(20)    NULL,
    [CobranzaVigente]           FLOAT           NULL,
    [Recuperacion]              FLOAT           NULL,
    [FechaCarga]                DATETIME2(0)    NOT NULL CONSTRAINT [DF_CobranzaVigentekpis_FechaCarga] DEFAULT SYSDATETIME()
);
GO

/* ---------------------------------------------------------------------
   09) dbo.Comportamiento_de_pago
       Script: Comportamiento_de_pago.py | Origen: Comportamiento de Pago.csv
       Frecuencia: Rechazos.yml - cada hora | Filas en BigQuery: 32,567
   --------------------------------------------------------------------- */
IF OBJECT_ID('dbo.Comportamiento_de_pago','U') IS NULL
CREATE TABLE dbo.[Comportamiento_de_pago] (
    [Sucursal]                      NVARCHAR(50)    NULL,
    [Coordinador]                   NVARCHAR(50)    NULL,
    [Codigo]                        INT             NULL,
    [Nombre]                        NVARCHAR(100)   NULL,
    [Estatus]                       NVARCHAR(20)    NULL,
    [FechaCorte]                    NVARCHAR(20)    NULL,
    [FechaPagoProgramado]           NVARCHAR(20)    NULL,
    [FechaPago]                     NVARCHAR(20)    NULL,
    [FechaPagoEstimado]             NVARCHAR(20)    NULL,
    [FechaPagoRealizado]            NVARCHAR(20)    NULL,
    [Dias]                          INT             NULL,
    [LimiteCredito]                 FLOAT           NULL,
    [Color]                         NVARCHAR(20)    NULL,
    [NumeroClientes]                INT             NULL,
    [PagoProgramado]                FLOAT           NULL,
    [Seguro]                        FLOAT           NULL,
    [PagoBase]                      FLOAT           NULL,
    [MontoPagado]                   INT             NULL,
    [ValorCalificacion]             INT             NULL,
    [Calificacion]                  NVARCHAR(50)    NULL,
    [Porcentaje_Descuento]          FLOAT           NULL,
    [Comision]                      INT             NULL,
    [Saldo_al_Corte]                INT             NULL,
    [Disponible]                    INT             NULL,
    [Capital_a_Liberar]             FLOAT           NULL,
    [Inters]                        FLOAT           NULL,
    [NivelHistorico]                FLOAT           NULL,
    [LimiteCreditoHistorico]        INT             NULL,
    [PorcentajeDescuentoHistorico]  INT             NULL,
    [EstrenaTuAuto]                 NVARCHAR(20)    NULL,
    [PagoSinComision]               FLOAT           NULL,
    [Nivel]                         NVARCHAR(20)    NULL,
    [FechaCarga]                    DATETIME2(0)    NOT NULL CONSTRAINT [DF_Comportamiento_de_pago_FechaCarga] DEFAULT SYSDATETIME()
);
GO

/* ---------------------------------------------------------------------
   10) dbo.ComportamientodeLineadeCredito
       Script: ComportamientodeLineadeCredito.py | Origen: Drive (tabla externa)
       Frecuencia: Rechazos.yml - cada hora | Filas en BigQuery: 8,850
   --------------------------------------------------------------------- */
IF OBJECT_ID('dbo.ComportamientodeLineadeCredito','U') IS NULL
CREATE TABLE dbo.[ComportamientodeLineadeCredito] (
    [Codigo]                      INT             NULL,
    [NombreCompleto]              NVARCHAR(100)   NULL,
    [Limite]                      FLOAT           NULL,
    [LineaCredito]                FLOAT           NULL,
    [CapacidadPago]               FLOAT           NULL,
    [LimiteCreditoPersonal]       FLOAT           NULL,
    [FactorLiberacionDisponible]  FLOAT           NULL,
    [MontoLimiteExtendido]        FLOAT           NULL,
    [Proyectado]                  FLOAT           NULL,
    [Comentario]                  NVARCHAR(500)   NULL,
    [EstatusEnlace]               NVARCHAR(20)    NULL,
    [TipoBaja]                    NVARCHAR(100)   NULL,
    [UsuarioModifico]             NVARCHAR(50)    NULL,
    [FechaModificacion]           NVARCHAR(20)    NULL,
    [FechaExpiracion]             NVARCHAR(20)    NULL,
    [FechaEvaluacion]             NVARCHAR(20)    NULL,
    [FechaAlta]                   NVARCHAR(20)    NULL,
    [ExtenderLimite]              INT             NULL,
    [Sucursal]                    NVARCHAR(50)    NULL,
    [SinAval]                     INT             NULL,
    [Nivel]                       NVARCHAR(20)    NULL,
    [Coordinador]                 NVARCHAR(50)    NULL,
    [SaldoCapitalActual]          FLOAT           NULL,
    [SaldoCapital]                FLOAT           NULL,
    [SaldoaLiberar]               FLOAT           NULL,
    [SaldoProximomesLiberar]      FLOAT           NULL,
    [DiasVencimiento]             INT             NULL,
    [TempDisponible]              FLOAT           NULL,
    [CanjeActual1]                INT             NULL,
    [MontoEnTransito]             INT             NULL,
    [CanjeEnTransito]             INT             NULL,
    [TipodeLiberacion1]           NVARCHAR(50)    NULL,
    [CapitalAnticipado1]          FLOAT           NULL,
    [CapitalAnticipado]           FLOAT           NULL,
    [TipodeLiberacion]            NVARCHAR(50)    NULL,
    [CanjeActual]                 INT             NULL,
    [DisponibleTotal]             FLOAT           NULL,
    [Disponible]                  FLOAT           NULL,
    [EstatusLinea]                NVARCHAR(50)    NULL,
    [Sugerencia]                  FLOAT           NULL,
    [FechaCarga]                  DATETIME2(0)    NOT NULL CONSTRAINT [DF_ComportamientodeLineadeCredito_FechaCarga] DEFAULT SYSDATETIME()
);
GO

/* ---------------------------------------------------------------------
   11) dbo.Full
       Script: CreditosActivos10.py | Origen: CreditosActivos10.csv
       Frecuencia: CreditosActivos10.yml - cada hora | Filas en BigQuery: 2,365,169
   --------------------------------------------------------------------- */
IF OBJECT_ID('dbo.Full','U') IS NULL
CREATE TABLE dbo.[Full] (
    [Codigo]                    INT             NULL,
    [FechaPagoProgramado]       NVARCHAR(20)    NULL,
    [FechaRegistro]             NVARCHAR(20)    NULL,
    [Empresa]                   NVARCHAR(100)   NULL,
    [Sucursal]                  NVARCHAR(50)    NULL,
    [Region]                    NVARCHAR(20)    NULL,
    [NombreCompleto]            NVARCHAR(100)   NULL,
    [Nivel]                     NVARCHAR(20)    NULL,
    [LimiteCredito]             NVARCHAR(20)    NULL,
    [Proyeccion]                NVARCHAR(20)    NULL,
    [Coordinador]               NVARCHAR(50)    NULL,
    [ClienteId]                 INT             NULL,
    [NombreCliente]             NVARCHAR(100)   NULL,
    [NumeroPago]                INT             NULL,
    [NumeroVale]                NVARCHAR(20)    NULL,
    [PagareId]                  INT             NULL,
    [PorcentajeDescuento]       NVARCHAR(20)    NULL,
    [Capital]                   NVARCHAR(20)    NULL,
    [Intereses]                 NVARCHAR(20)    NULL,
    [PlazoPrestamo]             INT             NULL,
    [PagoProgramado]            FLOAT           NULL,
    [Seguro]                    NVARCHAR(20)    NULL,
    [CapitalInsoluto]           NVARCHAR(20)    NULL,
    [InteresesInsoluto]         NVARCHAR(20)    NULL,
    [PagoEstimadoBase]          NVARCHAR(20)    NULL,
    [Saldo]                     FLOAT           NULL,
    [Estatus]                   INT             NULL,
    [EstatusPagare]             INT             NULL,
    [TipoAbono]                 NVARCHAR(20)    NULL,
    [Diferencia]                NVARCHAR(20)    NULL,
    [EnlaceId]                  INT             NULL,
    [Tasa]                      NVARCHAR(20)    NULL,
    [Id]                        INT             NULL,
    [Vencido]                   INT             NULL,
    [Vigente]                   INT             NULL,
    [EstatusCorte]              NVARCHAR(20)    NULL,
    [EstatusTape]               NVARCHAR(50)    NULL,
    [FechadeVencimiento]        NVARCHAR(20)    NULL,
    [DiasalDiaprimero]          INT             NULL,
    [DiasalUltimoDia]           FLOAT           NULL,
    [Morosidad]                 NVARCHAR(20)    NULL,
    [Morosidad2]                NVARCHAR(20)    NULL,
    [EstatusPago]               NVARCHAR(20)    NULL,
    [CambioMorosidad]           NVARCHAR(50)    NULL,
    [Factor]                    FLOAT           NULL,
    [CapitalTape]               FLOAT           NULL,
    [CobranzaEstimada]          FLOAT           NULL,
    [CobranzaEstimadaSinPena]   FLOAT           NULL,
    [CobranzaEstimadaDinamica]  FLOAT           NULL,
    [AggregateMax]              INT             NULL,
    [MaxDiasVencidosHoy]        INT             NULL,
    [BloqueVivo]                INT             NULL,
    [MinFechaPagoProgramado]    NVARCHAR(20)    NULL,
    [Bloque]                    NVARCHAR(50)    NULL,
    [Bloque2]                   NVARCHAR(50)    NULL,
    [BloqueFinal]               NVARCHAR(50)    NULL,
    [BloqueTotal]               NVARCHAR(50)    NULL,
    [BloqueActual]              NVARCHAR(20)    NULL,
    [EmpresaCorrecta]           NVARCHAR(100)   NULL,
    [SaltoBloque]               NVARCHAR(50)    NULL,
    [BloqueDirectivos]          NVARCHAR(50)    NULL,
    [NumeroDeFila]              INT             NULL,
    [InteresPorCobrar]          FLOAT           NULL,
    [SeguroPorCobrar]           FLOAT           NULL,
    [Estado]                    NVARCHAR(50)    NULL,
    [Ciudad]                    NVARCHAR(100)   NULL,
    [Colonia]                   NVARCHAR(100)   NULL,
    [CodigoPostal]              INT             NULL,
    [EstatusEnlace]             INT             NULL,
    [FechaRegistroEnlace]       NVARCHAR(20)    NULL,
    [Antiguedad_Anios]          INT             NULL,
    [Antiguedad_Meses]          INT             NULL,
    [FechaCarga]                DATETIME2(0)    NOT NULL CONSTRAINT [DF_Full_FechaCarga] DEFAULT SYSDATETIME()
);
GO

/* ---------------------------------------------------------------------
   12) dbo.DetalladoDeCanje
       Script: Detallado de Canje.py | Origen: DetalladoCanje.csv
       Frecuencia: DetalladoDeCanje.yml - diario 11:00 UTC | Filas en BigQuery: 17,366,946
   --------------------------------------------------------------------- */
IF OBJECT_ID('dbo.DetalladoDeCanje','U') IS NULL
CREATE TABLE dbo.[DetalladoDeCanje] (
    [Empresa]                            NVARCHAR(100)   NULL,
    [Sucursal]                           NVARCHAR(50)    NULL,
    [Codigo]                             INT             NULL,
    [NombreCompleto]                     NVARCHAR(100)   NULL,
    [ClienteId]                          INT             NULL,
    [NombreCliente]                      NVARCHAR(255)   NULL,
    [MontoEntregado]                     FLOAT           NULL,
    [NumeroPago]                         INT             NULL,
    [Capital]                            FLOAT           NULL,
    [PlazoPrestamo]                      INT             NULL,
    [NumeroVale]                         NVARCHAR(20)    NULL,
    [Intereses]                          FLOAT           NULL,
    [PagoEstimadoBase]                   FLOAT           NULL,
    [PagoProgramado]                     FLOAT           NULL,
    [Seguro]                             INT             NULL,
    [SeguroOpcional]                     INT             NULL,
    [PorcentajeDescuento]                FLOAT           NULL,
    [FechaInicioPago]                    NVARCHAR(20)    NULL,
    [FechaPagoProgramado]                NVARCHAR(20)    NULL,
    [FechaVencimiento]                   NVARCHAR(20)    NULL,
    [TipoAbono]                          NVARCHAR(20)    NULL,
    [Estatus]                            NVARCHAR(20)    NULL,
    [vw_DetalladoCanjeSucursal_GeoInfo]  NVARCHAR(100)   NULL,
    [FechaCarga]                         DATETIME2(0)    NOT NULL CONSTRAINT [DF_DetalladoDeCanje_FechaCarga] DEFAULT SYSDATETIME()
);
GO

/* ---------------------------------------------------------------------
   13) dbo.Enlace2
       Script: Enlace.py | Origen: SoloEnlace.csv
       Frecuencia: Rechazos.yml - cada hora | Filas en BigQuery: 8,867
   --------------------------------------------------------------------- */
IF OBJECT_ID('dbo.Enlace2','U') IS NULL
CREATE TABLE dbo.[Enlace2] (
    [Id]                     INT             NULL,
    [SucursalId]             INT             NULL,
    [Codigo]                 INT             NULL,
    [NombreCompleto]         NVARCHAR(100)   NULL,
    [Nivel]                  NVARCHAR(20)    NULL,
    [PrimerNombre]           NVARCHAR(50)    NULL,
    [SegundoNombre]          NVARCHAR(50)    NULL,
    [ApellidoPaterno]        NVARCHAR(50)    NULL,
    [ApellidoMaterno]        NVARCHAR(50)    NULL,
    [Contacto]               NVARCHAR(100)   NULL,
    [Telefono]               NVARCHAR(50)    NULL,
    [Email]                  NVARCHAR(100)   NULL,
    [Direccion]              NVARCHAR(20)    NULL,
    [RazonSocial]            NVARCHAR(150)   NULL,
    [RFC]                    NVARCHAR(20)    NULL,
    [FechaRegistro]          NVARCHAR(50)    NULL,
    [FechaBaja]              NVARCHAR(50)    NULL,
    [UsuarioRegistro]        NVARCHAR(50)    NULL,
    [UsuarioBaja]            NVARCHAR(50)    NULL,
    [Calle]                  NVARCHAR(100)   NULL,
    [NumeroExt]              NVARCHAR(50)    NULL,
    [NumeroInt]              NVARCHAR(20)    NULL,
    [Colonia]                NVARCHAR(100)   NULL,
    [Ciudad]                 NVARCHAR(100)   NULL,
    [Estado]                 NVARCHAR(50)    NULL,
    [Pais]                   NVARCHAR(20)    NULL,
    [CodigoPostal]           INT             NULL,
    [Celular]                NVARCHAR(20)    NULL,
    [Tipo]                   INT             NULL,
    [CURP]                   NVARCHAR(50)    NULL,
    [EstadoCivil]            INT             NULL,
    [Sexo]                   INT             NULL,
    [FechaNacimiento]        NVARCHAR(50)    NULL,
    [LugarNacimiento]        NVARCHAR(50)    NULL,
    [CiudadId]               INT             NULL,
    [Cofinanciar]            INT             NULL,
    [NombreAlterno]          NVARCHAR(100)   NULL,
    [ComprobanteDomicilio]   INT             NULL,
    [TipoIdentificacion]     INT             NULL,
    [NoDoctoIdentificacion]  NVARCHAR(50)    NULL,
    [EmitidaPor]             NVARCHAR(50)    NULL,
    [Ocupacion]              NVARCHAR(150)   NULL,
    [EntreCalles]            NVARCHAR(255)   NULL,
    [ReferenciaId]           INT             NULL,
    [Coordinador]            NVARCHAR(50)    NULL,
    [IncluirCartera]         INT             NULL,
    [Promotor]               NVARCHAR(50)    NULL,
    [Gestor]                 NVARCHAR(50)    NULL,
    [EstatusCobranza]        INT             NULL,
    [EmpresaId]              INT             NULL,
    [EmpresaCobranzaId]      INT             NULL,
    [SinAval]                INT             NULL,
    [ColoniaId]              INT             NULL,
    [EstadoNacimiento]       FLOAT           NULL,
    [OcupacionId]            INT             NULL,
    [UsuarioBloqueo]         NVARCHAR(50)    NULL,
    [FechaBloqueo]           NVARCHAR(50)    NULL,
    [Estatus]                NVARCHAR(20)    NULL,
    [ProspectoId]            INT             NULL,
    [FechaActivacion]        NVARCHAR(50)    NULL,
    [AspNetUserId]           NVARCHAR(100)   NULL,
    [NewUser]                INT             NULL,
    [NivelAliadoId]          INT             NULL,
    [TipoAfiliacion]         INT             NULL,
    [Calificacion]           FLOAT           NULL,
    [AnalistaAfiliacion]     NVARCHAR(50)    NULL,
    [FechaCarga]             DATETIME2(0)    NOT NULL CONSTRAINT [DF_Enlace2_FechaCarga] DEFAULT SYSDATETIME()
);
GO

/* ---------------------------------------------------------------------
   14) dbo.EvaluacionFinancieraBitacora
       Script: EvaluacionFinancieraGitHub.py | Origen: EvaluacionFinancieraBitacora.csv
       Frecuencia: Rechazos.yml - cada hora | Filas en BigQuery: 8,850
   --------------------------------------------------------------------- */
IF OBJECT_ID('dbo.EvaluacionFinancieraBitacora','U') IS NULL
CREATE TABLE dbo.[EvaluacionFinancieraBitacora] (
    [Id]                          INT             NULL,
    [Codigo]                      INT             NULL,
    [NombreCompleto]              NVARCHAR(100)   NULL,
    [LimiteCredito]               NVARCHAR(20)    NULL,
    [CapacidadPago]               NVARCHAR(20)    NULL,
    [UsuarioRegistro]             NVARCHAR(50)    NULL,
    [Estatus]                     NVARCHAR(20)    NULL,
    [TipoBaja]                    NVARCHAR(100)   NULL,
    [UsuarioModifico]             NVARCHAR(50)    NULL,
    [FechaModificacion]           NVARCHAR(50)    NULL,
    [FechaExpiracion]             NVARCHAR(50)    NULL,
    [FechaEvaluacion]             NVARCHAR(50)    NULL,
    [FechaAlta]                   NVARCHAR(50)    NULL,
    [TasaInteres]                 NVARCHAR(20)    NULL,
    [LimiteCreditoPersonal]       NVARCHAR(20)    NULL,
    [FactorLiberacionDisponible]  NVARCHAR(20)    NULL,
    [Nivel]                       NVARCHAR(20)    NULL,
    [SegundoPagare]               INT             NULL,
    [MontoPagareId]               INT             NULL,
    [AltoRiesgoMotivo]            INT             NULL,
    [ExtenderLimite]              INT             NULL,
    [MontoLimiteExtendido]        NVARCHAR(20)    NULL,
    [Sucursal]                    NVARCHAR(50)    NULL,
    [SinAval]                     INT             NULL,
    [Proyeccion]                  NVARCHAR(20)    NULL,
    [FechaCarga]                  DATETIME2(0)    NOT NULL CONSTRAINT [DF_EvaluacionFinancieraBitacora_FechaCarga] DEFAULT SYSDATETIME()
);
GO

/* ---------------------------------------------------------------------
   15) dbo.Kpis
       Script: Kpis's.py | Origen: TodosLosDatosKpiConsolidados.csv
       Frecuencia: NuevosKPIS.yml + Rechazos.yml - cada hora (doble) | Filas en BigQuery: 354,679
   --------------------------------------------------------------------- */
IF OBJECT_ID('dbo.Kpis','U') IS NULL
CREATE TABLE dbo.[Kpis] (
    [Codigo]             INT             NULL,
    [IdCorte]            NVARCHAR(100)   NULL,
    [SucursalId]         INT             NULL,
    [FechaCorte]         NVARCHAR(20)    NULL,
    [Sucursal]           NVARCHAR(50)    NULL,
    [RegionId]           INT             NULL,
    [Region]             NVARCHAR(20)    NULL,
    [FechaEstimada]      NVARCHAR(20)    NULL,
    [COBRANZA_ESTIMADA]  FLOAT           NULL,
    [TotalPagoSinMora]   FLOAT           NULL,
    [CobranzaVigente]    FLOAT           NULL,
    [Recuperacion]       FLOAT           NULL,
    [NombreCompleto]     NVARCHAR(100)   NULL,
    [LimiteCredito]      NVARCHAR(20)    NULL,
    [CapacidadPago]      NVARCHAR(20)    NULL,
    [Estatus]            NVARCHAR(20)    NULL,
    [TasaInteres]        NVARCHAR(20)    NULL,
    [Nivel]              NVARCHAR(20)    NULL,
    [Coordinador]        NVARCHAR(50)    NULL,
    [FechaCarga]         DATETIME2(0)    NOT NULL CONSTRAINT [DF_Kpis_FechaCarga] DEFAULT SYSDATETIME()
);
GO

/* ---------------------------------------------------------------------
   16) dbo.PeticionesRechazadas
       Script: PeticionesRechazadas.py | Origen: PeticionesRechazadas.csv
       Frecuencia: Rechazos.yml - cada hora | Filas en BigQuery: 3,098
   --------------------------------------------------------------------- */
IF OBJECT_ID('dbo.PeticionesRechazadas','U') IS NULL
CREATE TABLE dbo.[PeticionesRechazadas] (
    [PreRegistroId]    INT             NULL,
    [NombreCompleto]   NVARCHAR(100)   NULL,
    [Telefono]         FLOAT           NULL,
    [Sucursal]         NVARCHAR(50)    NULL,
    [Ciclo]            INT             NULL,
    [EnviadoPor]       NVARCHAR(50)    NULL,
    [FechaEnvio]       NVARCHAR(50)    NULL,
    [RechazadoPor]     NVARCHAR(50)    NULL,
    [FechaRechazo]     NVARCHAR(50)    NULL,
    [PasoRechazado]    NVARCHAR(50)    NULL,
    [Motivo]           NVARCHAR(1000)  NULL,
    [SituacionActual]  NVARCHAR(50)    NULL,
    [FechaCarga]       DATETIME2(0)    NOT NULL CONSTRAINT [DF_PeticionesRechazadas_FechaCarga] DEFAULT SYSDATETIME()
);
GO

/* ---------------------------------------------------------------------
   17) dbo.Rentabilidad
       Script: Rentabilidad.py | Origen: Rentabilidad_Agrupada.csv
       Frecuencia: Rechazos.yml - cada hora | Filas en BigQuery: 682,069
   --------------------------------------------------------------------- */
IF OBJECT_ID('dbo.Rentabilidad','U') IS NULL
CREATE TABLE dbo.[Rentabilidad] (
    [Sucursal]                NVARCHAR(50)    NULL,
    [Id_Distribuidor]         FLOAT           NULL,
    [NombreCompleto]          NVARCHAR(100)   NULL,
    [Concepto]                NVARCHAR(50)    NULL,
    [FechaMensual]            NVARCHAR(20)    NULL,
    [Mes]                     INT             NULL,
    [Ao]                      INT             NULL,
    [TotalImporte]            FLOAT           NULL,
    [Clasificacion_del_pago]  NVARCHAR(100)   NULL,
    [FechaCarga]              DATETIME2(0)    NOT NULL CONSTRAINT [DF_Rentabilidad_FechaCarga] DEFAULT SYSDATETIME()
);
GO

/* ---------------------------------------------------------------------
   18) dbo.Reporte_Gastos
       Script: Reporte_Gastos.py | Origen: ReportedeGastos.csv
       Frecuencia: NuevosKPIS.yml + Rechazos.yml - cada hora (doble) | Filas en BigQuery: 91,065
   --------------------------------------------------------------------- */
IF OBJECT_ID('dbo.Reporte_Gastos','U') IS NULL
CREATE TABLE dbo.[Reporte_Gastos] (
    [PaymentDate]                 NVARCHAR(50)    NULL,
    [PaymentRequestDate]          NVARCHAR(50)    NULL,
    [ExpirationDate]              NVARCHAR(50)    NULL,
    [AutorizedDate]               NVARCHAR(50)    NULL,
    [BillNumber]                  NVARCHAR(50)    NULL,
    [Concept]                     NVARCHAR(500)   NULL,
    [Provider]                    NVARCHAR(150)   NULL,
    [Bank]                        NVARCHAR(100)   NULL,
    [Gasto]                       FLOAT           NULL,
    [Egreso]                      FLOAT           NULL,
    [Refund]                      FLOAT           NULL,
    [EstatusRefund]               NVARCHAR(20)    NULL,
    [AffectedAccount]             NVARCHAR(100)   NULL,
    [AffectedSubAccount]          NVARCHAR(100)   NULL,
    [BranchOffice]                NVARCHAR(100)   NULL,
    [Company]                     NVARCHAR(100)   NULL,
    [Estatus]                     INT             NULL,
    [MedioDePago]                 NVARCHAR(20)    NULL,
    [DepartmentDescription]       NVARCHAR(50)    NULL,
    [CategoryDescription]         NVARCHAR(50)    NULL,
    [Applicant]                   NVARCHAR(50)    NULL,
    [Folio]                       INT             NULL,
    [BranchOfficeId]              INT             NULL,
    [PayMentClassificationId]     INT             NULL,
    [PaymentType]                 INT             NULL,
    [CategoryId]                  INT             NULL,
    [DepartmentId]                INT             NULL,
    [PayMentSubClassificationId]  FLOAT           NULL,
    [Id]                          INT             NULL,
    [TotalAmount]                 FLOAT           NULL,
    [CompanyId]                   INT             NULL,
    [RegionId]                    FLOAT           NULL,
    [RegionDescription]           NVARCHAR(20)    NULL,
    [ConIva]                      NVARCHAR(50)    NULL,
    [TypeExpense]                 NVARCHAR(100)   NULL,
    [CreatedDate]                 NVARCHAR(50)    NULL,
    [FechaCarga]                  DATETIME2(0)    NOT NULL CONSTRAINT [DF_Reporte_Gastos_FechaCarga] DEFAULT SYSDATETIME()
);
GO

/* ---------------------------------------------------------------------
   19) dbo.Simulacion_de_quitas
       Script: simulador_quitas_final.py | Origen: Resumen_Simulado.csv
       Frecuencia: Simulador_de_Quitas.yml - domingo 08:00 UTC | Filas en BigQuery: 15,078
   --------------------------------------------------------------------- */
IF OBJECT_ID('dbo.Simulacion_de_quitas','U') IS NULL
CREATE TABLE dbo.[Simulacion_de_quitas] (
    [Codigo]                 NVARCHAR(50)   NOT NULL,
    [NombreCompleto]         NVARCHAR(200)  NULL,
    [Sucursal]               NVARCHAR(100)  NULL,
    [Bloque]                 NVARCHAR(50)   NULL,
    [TotalCapitalTape]       DECIMAL(18,2)  NULL,
    [TotalCobranzaEstimada]  DECIMAL(18,2)  NULL,
    [TIR]                    FLOAT          NULL,
    [DebajoDel100]           INT            NULL,
    [TIR_Simulada]           FLOAT          NULL,
    [QuitaSimulada]          DECIMAL(18,2)  NULL,
    [QuitaAjustada]          DECIMAL(18,2)  NULL,
    [TIR_Ajustada]           FLOAT          NULL,
    [FechaCarga]             DATETIME2(0)   NOT NULL CONSTRAINT [DF_Simulacion_de_quitas_FechaCarga] DEFAULT SYSDATETIME()
);
GO

/* Verificacion: deben salir 19 tablas */
SELECT t.name AS Tabla, COUNT(c.column_id) AS Columnas
FROM sys.tables t JOIN sys.columns c ON c.object_id = t.object_id
WHERE t.name IN ('ConsolidadoConvenios', 'CanjeMesActual', 'CatalogoCliente', 'CobranzaEstimada', 'CobranzaEstimadaSucursalesKPI', 'CobranzaEstimadakpis', 'CobranzaVigente', 'CobranzaVigentekpis', 'Comportamiento_de_pago', 'ComportamientodeLineadeCredito', 'Full', 'DetalladoDeCanje', 'Enlace2', 'EvaluacionFinancieraBitacora', 'Kpis', 'PeticionesRechazadas', 'Rentabilidad', 'Reporte_Gastos', 'Simulacion_de_quitas')
GROUP BY t.name ORDER BY t.name;
GO
