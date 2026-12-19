/* NetMonitor_Journal.sql  -  Journalisation des traitements ETL 
   1) Creer la table ods_Journal_ETL
   2) Placer chaque INSERT dans une "Tache d'execution de requetes SQL" placee en DERNIERE position du package concerne.
   Chaque execution ajoute des lignes datees : c'est l'historique des traitements.  */
USE NetMonitor_ODS;
GO

IF OBJECT_ID('ods_Journal_ETL') IS NULL
CREATE TABLE ods_Journal_ETL (
    id_journal     INT IDENTITY(1,1) PRIMARY KEY,
    date_execution DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    package        NVARCHAR(50)  NOT NULL,
    etape          NVARCHAR(100) NOT NULL,
    nb_lignes      INT           NOT NULL,
    commentaire    NVARCHAR(300) NULL
);
GO

/* ---------- A inserer en fin de 01_Extraction_OLTP ---------- */
/*
INSERT INTO ods_Journal_ETL (package, etape, nb_lignes, commentaire)
SELECT N'01_Extraction_OLTP', N'ods_Site',       (SELECT COUNT(*) FROM ods_Site),       N'Copie OLTP.SITE'
UNION ALL SELECT N'01_Extraction_OLTP', N'ods_Equipement', (SELECT COUNT(*) FROM ods_Equipement), N'Copie OLTP.EQUIPEMENT'
UNION ALL SELECT N'01_Extraction_OLTP', N'ods_Incident',   (SELECT COUNT(*) FROM ods_Incident),   N'Copie OLTP.INCIDENT'
UNION ALL SELECT N'01_Extraction_OLTP', N'ods_Releve',     (SELECT COUNT(*) FROM ods_Releve),     N'Copie OLTP.RELEVE_PERFORMANCE';
*/

/* ---------- A inserer en fin de 02_Registre_CSV ---------- */
/*
INSERT INTO ods_Journal_ETL (package, etape, nb_lignes, commentaire)
SELECT N'02_Registre_CSV', N'Lignes lues dans le CSV',        (SELECT COUNT(*) FROM stg_Registre_Interventions), N'Staging brut'
UNION ALL SELECT N'02_Registre_CSV', N'Doublons supprimes',
        (SELECT COUNT(*) FROM stg_Registre_Interventions) - (SELECT COUNT(DISTINCT Ref_Intervention) FROM stg_Registre_Interventions),
        N'Composant Tri'
UNION ALL SELECT N'02_Registre_CSV', N'Interventions chargees (ods_Intervention)', (SELECT COUNT(*) FROM ods_Intervention), N'Lignes validees'
UNION ALL SELECT N'02_Registre_CSV', N'Lignes rejetees (ods_Rejet)',              (SELECT COUNT(*) FROM ods_Rejet),         N'Voir MotifRejet';
*/

/* ---------- A inserer en fin de 03_Chargement_DW ---------- */
/*
INSERT INTO ods_Journal_ETL (package, etape, nb_lignes, commentaire)
SELECT N'03_Chargement_DW', N'DIM_DATE',        (SELECT COUNT(*) FROM NetMonitor_DW.dbo.DIM_DATE),        N'Calendrier 2026-01-01 a 2026-06-30'
UNION ALL SELECT N'03_Chargement_DW', N'DIM_HEURE',        (SELECT COUNT(*) FROM NetMonitor_DW.dbo.DIM_HEURE),        N'24 heures'
UNION ALL SELECT N'03_Chargement_DW', N'DIM_EQUIPEMENT',   (SELECT COUNT(*) FROM NetMonitor_DW.dbo.DIM_EQUIPEMENT),   N'Equipement + site'
UNION ALL SELECT N'03_Chargement_DW', N'DIM_INCIDENT',     (SELECT COUNT(*) FROM NetMonitor_DW.dbo.DIM_INCIDENT),     N'Incidents'
UNION ALL SELECT N'03_Chargement_DW', N'DIM_INTERVENTION', (SELECT COUNT(*) FROM NetMonitor_DW.dbo.DIM_INTERVENTION), N'Profils type/technicien/statut'
UNION ALL SELECT N'03_Chargement_DW', N'FAIT_PERFORMANCE', (SELECT COUNT(*) FROM NetMonitor_DW.dbo.FAIT_PERFORMANCE), N'Un releve par ligne'
UNION ALL SELECT N'03_Chargement_DW', N'FAIT_INCIDENT_MAINTENANCE - incidents',
        (SELECT COUNT(*) FROM NetMonitor_DW.dbo.FAIT_INCIDENT_MAINTENANCE WHERE type_evenement = N'Incident'), N'nb_incidents = 1'
UNION ALL SELECT N'03_Chargement_DW', N'FAIT_INCIDENT_MAINTENANCE - interventions',
        (SELECT COUNT(*) FROM NetMonitor_DW.dbo.FAIT_INCIDENT_MAINTENANCE WHERE type_evenement = N'Intervention'), N'nb_interventions = 1';
*/

GO
