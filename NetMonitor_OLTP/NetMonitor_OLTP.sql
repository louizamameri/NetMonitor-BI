USE master;
GO

IF DB_ID('NetMonitor_OLTP') IS NULL
    CREATE DATABASE NetMonitor_OLTP;
GO

USE NetMonitor_OLTP;
GO

-- Création de la table SITE
CREATE TABLE SITE (
    id_site INT IDENTITY(1,1) PRIMARY KEY,
    nom_site NVARCHAR(100) NOT NULL,
    ville NVARCHAR(100) NOT NULL,
    region NVARCHAR(100) NOT NULL
);
GO

-- Création de la table EQUIPEMENT
CREATE TABLE EQUIPEMENT (
    id_equipement INT IDENTITY(1,1) PRIMARY KEY,
    code_equipement VARCHAR(6) NOT NULL UNIQUE,
    nom NVARCHAR(100) NOT NULL,
    type NVARCHAR(30) NOT NULL,
    adresse_ip VARCHAR(45) NOT NULL,
    etat NVARCHAR(30) NOT NULL,
    id_site INT NOT NULL,

    CONSTRAINT FK_Equipement_Site
        FOREIGN KEY (id_site) REFERENCES SITE(id_site),

    CONSTRAINT CK_Equipement_Type
        CHECK (type IN (N'Routeur', N'Commutateur',
                        N'Serveur', N'Point d''accès')),

    CONSTRAINT CK_Equipement_Etat
        CHECK (etat IN (N'Actif', N'Hors service',
                        N'En maintenance'))
);
GO

-- Création de la table RELEVE_PERFORMANCE
CREATE TABLE RELEVE_PERFORMANCE (
    id_releve INT IDENTITY(1,1) PRIMARY KEY,
    date_heure DATETIME2 NOT NULL,
    cpu DECIMAL(5,2) NOT NULL,
    memoire DECIMAL(5,2) NOT NULL,
    trafic DECIMAL(12,2) NOT NULL,
    latence DECIMAL(10,2) NOT NULL,
    id_equipement INT NOT NULL,

    CONSTRAINT FK_Releve_Equipement
        FOREIGN KEY (id_equipement)
        REFERENCES EQUIPEMENT(id_equipement),

    CONSTRAINT UQ_Releve_Equipement_Date
        UNIQUE (id_equipement, date_heure),

    CONSTRAINT CK_Releve_CPU
        CHECK (cpu BETWEEN 0 AND 100),

    CONSTRAINT CK_Releve_Memoire
        CHECK (memoire BETWEEN 0 AND 100),

    CONSTRAINT CK_Releve_Trafic
        CHECK (trafic >= 0),

    CONSTRAINT CK_Releve_Latence
        CHECK (latence >= 0)
);
GO

-- Création de la table INCIDENT
CREATE TABLE INCIDENT (
    id_incident INT IDENTITY(1,1) PRIMARY KEY,
    code_incident VARCHAR(7) NOT NULL UNIQUE,
    date_detection DATETIME2 NOT NULL,
    date_cloture DATETIME2 NULL,
    type NVARCHAR(50) NOT NULL,
    gravite NVARCHAR(20) NOT NULL,
    etat NVARCHAR(20) NOT NULL,
    id_equipement INT NOT NULL,

    CONSTRAINT FK_Incident_Equipement
        FOREIGN KEY (id_equipement)
        REFERENCES EQUIPEMENT(id_equipement),

    CONSTRAINT CK_Incident_Gravite
        CHECK (gravite IN (N'Faible', N'Moyenne',
                           N'Élevée', N'Critique')),

    CONSTRAINT CK_Incident_Etat
        CHECK (etat IN (N'Ouvert', N'En cours', N'Résolu')),

    CONSTRAINT CK_Incident_Dates
        CHECK (date_cloture IS NULL
               OR date_cloture >= date_detection),

    CONSTRAINT CK_Incident_Cloture
        CHECK (
            (etat = N'Résolu' AND date_cloture IS NOT NULL)
            OR
            (etat IN (N'Ouvert', N'En cours')
             AND date_cloture IS NULL)
        )
);
GO