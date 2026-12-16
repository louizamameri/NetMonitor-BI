USE master;
GO

IF DB_ID('NetMonitor_DW') IS NULL
    CREATE DATABASE NetMonitor_DW;
GO

USE NetMonitor_DW;
GO
-- =============================================
-- B.5.3 : Creation des tables de dimensions
-- =============================================

CREATE TABLE DIM_DATE (
    id_date INT IDENTITY(1,1) PRIMARY KEY,
    date_complete DATE NOT NULL UNIQUE,
    jour TINYINT NOT NULL,
    mois TINYINT NOT NULL,
    trimestre TINYINT NOT NULL,
    annee SMALLINT NOT NULL
);
GO

CREATE TABLE DIM_HEURE (
    id_heure INT IDENTITY(1,1) PRIMARY KEY,
    heure TIME(0) NOT NULL UNIQUE
);
GO

CREATE TABLE DIM_EQUIPEMENT (
    id_equipement_dw INT IDENTITY(1,1) PRIMARY KEY,
    code_equipement VARCHAR(6) NOT NULL UNIQUE,
    nom NVARCHAR(100) NOT NULL,
    type NVARCHAR(30) NOT NULL,
    adresse_ip VARCHAR(45) NOT NULL,
    etat NVARCHAR(30) NOT NULL,
    site NVARCHAR(100) NOT NULL,
    ville NVARCHAR(100) NOT NULL,
    region NVARCHAR(100) NOT NULL
);
GO

CREATE TABLE DIM_INCIDENT (
    id_incident_dw INT IDENTITY(1,1) PRIMARY KEY,
    code_incident VARCHAR(7) NOT NULL UNIQUE,
    type NVARCHAR(50) NOT NULL,
    gravite NVARCHAR(20) NOT NULL,
    etat NVARCHAR(20) NOT NULL
);
GO

CREATE TABLE DIM_INTERVENTION (
    id_intervention_dw INT IDENTITY(1,1) PRIMARY KEY,
    type_intervention NVARCHAR(100) NOT NULL,
    technicien NVARCHAR(100) NOT NULL,
    statut NVARCHAR(50) NOT NULL,

    CONSTRAINT UQ_DIM_INTERVENTION
        UNIQUE (type_intervention, technicien, statut)
);
GO
-- =============================================
-- B.5.4 : Creation des tables de faits
-- =============================================

CREATE TABLE FAIT_PERFORMANCE (
    id_releve INT PRIMARY KEY,
    id_date INT NOT NULL,
    id_heure INT NOT NULL,
    id_equipement_dw INT NOT NULL,

    cpu DECIMAL(5,2) NOT NULL,
    memoire DECIMAL(5,2) NOT NULL,
    trafic DECIMAL(12,2) NOT NULL,
    latence DECIMAL(10,2) NOT NULL,

    CONSTRAINT FK_Performance_Date
        FOREIGN KEY (id_date)
        REFERENCES DIM_DATE(id_date),

    CONSTRAINT FK_Performance_Heure
        FOREIGN KEY (id_heure)
        REFERENCES DIM_HEURE(id_heure),

    CONSTRAINT FK_Performance_Equipement
        FOREIGN KEY (id_equipement_dw)
        REFERENCES DIM_EQUIPEMENT(id_equipement_dw),

    CONSTRAINT UQ_Performance
        UNIQUE (id_equipement_dw, id_date, id_heure),

    CONSTRAINT CK_Performance_CPU
        CHECK (cpu BETWEEN 0 AND 100),

    CONSTRAINT CK_Performance_Memoire
        CHECK (memoire BETWEEN 0 AND 100),

    CONSTRAINT CK_Performance_Trafic
        CHECK (trafic >= 0),

    CONSTRAINT CK_Performance_Latence
        CHECK (latence >= 0)
);
GO


CREATE TABLE FAIT_INCIDENT_MAINTENANCE (
    id_evenement INT IDENTITY(1,1) PRIMARY KEY,
    type_evenement NVARCHAR(20) NOT NULL,
    code_intervention VARCHAR(20) NULL,

    id_date_evenement INT NOT NULL,
    id_date_cloture INT NULL,
    id_equipement_dw INT NOT NULL,
    id_incident_dw INT NOT NULL,
    id_intervention_dw INT NULL,

    nb_incidents INT NOT NULL,
    duree_resolution DECIMAL(12,4) NULL,
    nb_interventions INT NOT NULL,
    duree_intervention DECIMAL(10,2) NULL,
    cout_intervention DECIMAL(12,2) NULL,

    CONSTRAINT FK_Evenement_Date
        FOREIGN KEY (id_date_evenement)
        REFERENCES DIM_DATE(id_date),

    CONSTRAINT FK_Evenement_DateCloture
        FOREIGN KEY (id_date_cloture)
        REFERENCES DIM_DATE(id_date),

    CONSTRAINT FK_Evenement_Equipement
        FOREIGN KEY (id_equipement_dw)
        REFERENCES DIM_EQUIPEMENT(id_equipement_dw),

    CONSTRAINT FK_Evenement_Incident
        FOREIGN KEY (id_incident_dw)
        REFERENCES DIM_INCIDENT(id_incident_dw),

    CONSTRAINT FK_Evenement_Intervention
        FOREIGN KEY (id_intervention_dw)
        REFERENCES DIM_INTERVENTION(id_intervention_dw),

    CONSTRAINT CK_Evenement_Type
        CHECK (type_evenement IN
              (N'Incident', N'Intervention')),

    CONSTRAINT CK_Evenement_Compteurs
        CHECK (
            (type_evenement = N'Incident'
             AND nb_incidents = 1
             AND nb_interventions = 0)
            OR
            (type_evenement = N'Intervention'
             AND nb_incidents = 0
             AND nb_interventions = 1)
        ),

    CONSTRAINT CK_Evenement_Mesures
        CHECK (
            (type_evenement = N'Incident'
             AND code_intervention IS NULL
             AND id_intervention_dw IS NULL
             AND duree_intervention IS NULL
             AND cout_intervention IS NULL
             AND (
                 (id_date_cloture IS NULL
                  AND duree_resolution IS NULL)
                 OR
                 (id_date_cloture IS NOT NULL
                  AND duree_resolution IS NOT NULL)
             ))
            OR
            (type_evenement = N'Intervention'
             AND code_intervention IS NOT NULL
             AND id_intervention_dw IS NOT NULL
             AND id_date_cloture IS NULL
             AND duree_resolution IS NULL
             AND duree_intervention IS NOT NULL
             AND cout_intervention IS NOT NULL)
        ),

    CONSTRAINT CK_Duree_Resolution
        CHECK (duree_resolution >= 0),

    CONSTRAINT CK_Duree_Intervention
        CHECK (duree_intervention >= 0),

    CONSTRAINT CK_Cout_Intervention
        CHECK (cout_intervention >= 0)
);
GO

-- Un seul evenement de type Incident par incident

CREATE UNIQUE INDEX UQ_Fait_Incident
ON FAIT_INCIDENT_MAINTENANCE(id_incident_dw)
WHERE type_evenement = N'Incident';
GO

-- Une seule ligne par intervention

CREATE UNIQUE INDEX UQ_Fait_Intervention
ON FAIT_INCIDENT_MAINTENANCE(code_intervention)
WHERE type_evenement = N'Intervention';
GO