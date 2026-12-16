USE NetMonitor_OLTP;
GO

SELECT 'SITE' AS Table_Name, COUNT(*) AS Nombre_Lignes
FROM SITE

UNION ALL

SELECT 'EQUIPEMENT', COUNT(*)
FROM EQUIPEMENT

UNION ALL

SELECT 'RELEVE_PERFORMANCE', COUNT(*)
FROM RELEVE_PERFORMANCE

UNION ALL

SELECT 'INCIDENT', COUNT(*)
FROM INCIDENT;
-- Verification des codes equipements et incidents

SELECT
    COUNT(*) AS Nombre_Equipements,
    COUNT(DISTINCT code_equipement) AS Codes_Uniques,
    MIN(code_equipement) AS Premier_Code,
    MAX(code_equipement) AS Dernier_Code
FROM dbo.EQUIPEMENT;

SELECT
    COUNT(*) AS Nombre_Incidents,
    COUNT(DISTINCT code_incident) AS Codes_Uniques,
    MIN(code_incident) AS Premier_Code,
    MAX(code_incident) AS Dernier_Code
FROM dbo.INCIDENT;
-- Verification de la periode de simulation

SELECT
    MIN(date_heure) AS Premier_Releve,
    MAX(date_heure) AS Dernier_Releve
FROM dbo.RELEVE_PERFORMANCE;

SELECT
    MIN(date_detection) AS Premier_Incident,
    MAX(date_detection) AS Dernier_Incident,
    MAX(date_cloture) AS Derniere_Cloture
FROM dbo.INCIDENT;

-- Verification de l'integrite referentielle

SELECT COUNT(*) AS Equipements_Sans_Site
FROM dbo.EQUIPEMENT e
LEFT JOIN dbo.SITE s
    ON e.id_site = s.id_site
WHERE s.id_site IS NULL;

SELECT COUNT(*) AS Releves_Sans_Equipement
FROM dbo.RELEVE_PERFORMANCE r
LEFT JOIN dbo.EQUIPEMENT e
    ON r.id_equipement = e.id_equipement
WHERE e.id_equipement IS NULL;

SELECT COUNT(*) AS Incidents_Sans_Equipement
FROM dbo.INCIDENT i
LEFT JOIN dbo.EQUIPEMENT e
    ON i.id_equipement = e.id_equipement
WHERE e.id_equipement IS NULL;

-- Verification des valeurs de performance

SELECT COUNT(*) AS CPU_Invalides
FROM dbo.RELEVE_PERFORMANCE
WHERE cpu < 0 OR cpu > 100;

SELECT COUNT(*) AS Memoire_Invalide
FROM dbo.RELEVE_PERFORMANCE
WHERE memoire < 0 OR memoire > 100;

SELECT COUNT(*) AS Trafic_Invalide
FROM dbo.RELEVE_PERFORMANCE
WHERE trafic < 0;

SELECT COUNT(*) AS Latence_Invalide
FROM dbo.RELEVE_PERFORMANCE
WHERE latence < 0;

-- Verification des dates et des etats des incidents

SELECT COUNT(*) AS Dates_Incoherentes
FROM dbo.INCIDENT
WHERE date_cloture < date_detection;

SELECT COUNT(*) AS Incidents_Resolus_Sans_Cloture
FROM dbo.INCIDENT
WHERE etat = N'Résolu'
AND date_cloture IS NULL;

SELECT COUNT(*) AS Incidents_Non_Resolus_Avec_Cloture
FROM dbo.INCIDENT
WHERE etat IN (N'Ouvert', N'En cours')
AND date_cloture IS NOT NULL;

-- Verification des references attendues

WITH Numeros AS (
    SELECT 1 AS n
    UNION ALL
    SELECT n + 1
    FROM Numeros
    WHERE n < 65
)
SELECT COUNT(*) AS Equipements_Manquants
FROM Numeros n
WHERE n.n <= 30
AND NOT EXISTS (
    SELECT 1
    FROM dbo.EQUIPEMENT e
    WHERE e.code_equipement =
        'EQ-' + RIGHT('000' + CAST(n.n AS VARCHAR(3)), 3)
);

WITH Numeros AS (
    SELECT 1 AS n
    UNION ALL
    SELECT n + 1
    FROM Numeros
    WHERE n < 65
)
SELECT COUNT(*) AS Incidents_Manquants
FROM Numeros n
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.INCIDENT i
    WHERE i.code_incident =
        'INC-' + RIGHT('000' + CAST(n.n AS VARCHAR(3)), 3)
);