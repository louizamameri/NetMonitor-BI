USE NetMonitor_OLTP;
GO

SELECT
    i.code_incident,
    e.code_equipement,
    i.date_detection,
    i.date_cloture,
    i.etat
FROM INCIDENT i
INNER JOIN EQUIPEMENT e
    ON i.id_equipement = e.id_equipement
ORDER BY i.code_incident;