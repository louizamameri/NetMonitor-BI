
USE master;
GO
IF DB_ID('NetMonitor_ODS') IS NOT NULL
BEGIN
    ALTER DATABASE NetMonitor_ODS SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE NetMonitor_ODS;
END
GO
CREATE DATABASE NetMonitor_ODS COLLATE French_CI_AI;
GO
USE NetMonitor_ODS;
GO

CREATE TABLE ods_Site (
    id_site   INT           NOT NULL PRIMARY KEY,
    nom_site  NVARCHAR(100) NOT NULL,
    ville     NVARCHAR(100) NOT NULL,
    region    NVARCHAR(100) NOT NULL
);
GO
CREATE TABLE ods_Equipement (
    id_equipement   INT           NOT NULL PRIMARY KEY,
    code_equipement VARCHAR(6)    NOT NULL UNIQUE,
    nom             NVARCHAR(100) NOT NULL,
    [type]          NVARCHAR(30)  NOT NULL,
    adresse_ip      VARCHAR(45)   NOT NULL,
    etat            NVARCHAR(30)  NOT NULL,
    id_site         INT           NOT NULL,
    CONSTRAINT FK_odsEquip_Site FOREIGN KEY (id_site) REFERENCES ods_Site(id_site)
);
GO
CREATE TABLE ods_Incident (
    id_incident    INT          NOT NULL PRIMARY KEY,
    code_incident  VARCHAR(7)   NOT NULL UNIQUE,
    date_detection DATETIME2    NOT NULL,
    date_cloture   DATETIME2    NULL,
    [type]         NVARCHAR(50) NOT NULL,
    gravite        NVARCHAR(20) NOT NULL,
    etat           NVARCHAR(20) NOT NULL,
    id_equipement  INT          NOT NULL,
    CONSTRAINT FK_odsInc_Equip FOREIGN KEY (id_equipement) REFERENCES ods_Equipement(id_equipement)
);
GO
CREATE TABLE ods_Releve (
    id_releve     INT           NOT NULL PRIMARY KEY,
    date_heure    DATETIME2     NOT NULL,
    cpu           DECIMAL(5,2)  NOT NULL,
    memoire       DECIMAL(5,2)  NOT NULL,
    trafic        DECIMAL(12,2) NOT NULL,
    latence       DECIMAL(10,2) NOT NULL,
    id_equipement INT           NOT NULL,
    CONSTRAINT FK_odsRel_Equip FOREIGN KEY (id_equipement) REFERENCES ods_Equipement(id_equipement)
);
GO

/* Staging du CSV : tout en texte pour ne perdre aucune ligne*/
CREATE TABLE stg_Registre_Interventions (
    Ref_Intervention  NVARCHAR(100) NULL,
    Code_Equipement   NVARCHAR(100) NULL,
    Ref_Incident      NVARCHAR(100) NULL,
    Date_Intervention NVARCHAR(100) NULL,
    Technicien        NVARCHAR(100) NULL,
    Type_Intervention NVARCHAR(100) NULL,
    Description       NVARCHAR(200) NULL,
    Duree_Minutes     NVARCHAR(100) NULL,
    Cout_DA           NVARCHAR(100) NULL,
    Statut            NVARCHAR(100) NULL,
    NomFichier        NVARCHAR(100) NULL
);
GO


CREATE TABLE ods_Intervention (
    Ref_Intervention VARCHAR(20)   NOT NULL PRIMARY KEY,
    Code_Equipement  VARCHAR(6)    NOT NULL,
    Ref_Incident     VARCHAR(7)    NOT NULL,
    DateIntervention DATE          NOT NULL,
    Technicien       NVARCHAR(100) NOT NULL,
    TypeIntervention NVARCHAR(50)  NOT NULL,
    DureeMinutes     DECIMAL(10,2) NOT NULL,
    CoutDA           DECIMAL(12,2) NOT NULL,
    Statut           NVARCHAR(50)  NOT NULL,
    NomFichier       NVARCHAR(100) NULL,
    DateChargement   DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT FK_odsInt_Equip    FOREIGN KEY (Code_Equipement) REFERENCES ods_Equipement(code_equipement),
    CONSTRAINT FK_odsInt_Incident FOREIGN KEY (Ref_Incident)    REFERENCES ods_Incident(code_incident),
    CONSTRAINT CK_odsInt_Duree CHECK (DureeMinutes >= 0),
    CONSTRAINT CK_odsInt_Cout  CHECK (CoutDA >= 0)
);
GO

CREATE TABLE ods_Rejet (
    id_rejet         INT IDENTITY(1,1) PRIMARY KEY,
    NomFichier       NVARCHAR(100)  NULL,
    Ref_Intervention NVARCHAR(50)   NULL,
    LigneBrute       NVARCHAR(1000) NULL,
    MotifRejet       NVARCHAR(200)  NOT NULL,
    DateRejet        DATETIME2      NOT NULL DEFAULT SYSDATETIME()
);
GO

SELECT name FROM sys.tables ORDER BY name;
GO
USE NetMonitor_ODS;
SELECT name FROM sys.tables ORDER BY name;