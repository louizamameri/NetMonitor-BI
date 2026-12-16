import csv
from datetime import datetime
from pathlib import Path
import pyodbc

SERVER = "localhost"
DATABASE = "NetMonitor_OLTP"

CSV_PATH = (
    Path(__file__).resolve().parents[2]
    / "NetMonitor_Sources"
    / "registre_interventions_externe.csv"
)

connexion = pyodbc.connect(
    "DRIVER={ODBC Driver 18 for SQL Server};"
    f"SERVER={SERVER};"
    f"DATABASE={DATABASE};"
    "Trusted_Connection=yes;"
    "TrustServerCertificate=yes;"
)

def convertir_date(valeur):
    for fmt in (
        "%Y-%m-%d",
        "%d/%m/%Y",
        "%d-%m-%Y",
        "%Y/%m/%d"
    ):
        try:
            return datetime.strptime(valeur.strip(), fmt)
        except ValueError:
            continue
    return None


try:
    curseur = connexion.cursor()

    curseur.execute("""
        SELECT code_equipement
        FROM dbo.EQUIPEMENT
    """)

    equipements = {ligne[0] for ligne in curseur.fetchall()}

    curseur.execute("""
        SELECT i.code_incident,
               e.code_equipement,
               i.date_detection,
               i.date_cloture
        FROM dbo.INCIDENT i
        INNER JOIN dbo.EQUIPEMENT e
            ON i.id_equipement = e.id_equipement
    """)

    incidents = {
        ligne[0]: (ligne[1], ligne[2], ligne[3])
        for ligne in curseur.fetchall()
    }

    total = 0
    conformes = 0
    non_conformes = 0

    print("=== RAPPROCHEMENT CSV / OLTP ===\n")

    with CSV_PATH.open(
        encoding="utf-8-sig", newline=""
    ) as fichier:

        lecteur = csv.DictReader(fichier, delimiter=";")

        for numero, ligne in enumerate(lecteur, start=2):

            total += 1
            ref = ligne["Ref_Incident"].strip()
            eq = ligne["Code_Equipement"].strip()
            date = convertir_date(
                ligne["Date_Intervention"]
            )

            anomalies = []

            if eq not in equipements:
                anomalies.append("Equipement inconnu")

            if ref not in incidents:
                anomalies.append("Incident inconnu")

            if date is None:
                anomalies.append("Date absente ou invalide")

            if ref in incidents:
                eq_attendu, detection, cloture = incidents[ref]

                if eq != eq_attendu:
                    anomalies.append(
                        "Incident et equipement incoherents"
                    )

                if date is not None:

                    if date.date() < detection.date():
                        anomalies.append(
                            "Intervention avant detection"
                        )

                    if cloture and date.date() > cloture.date():
                        anomalies.append(
                            "Intervention apres cloture"
                        )

            if anomalies:
                non_conformes += 1
                print(
                    f"Ligne {numero} | {ref} | {eq} : "
                    + " ; ".join(anomalies)
                )
            else:
                conformes += 1

    print("\n=== BILAN DU RAPPROCHEMENT ===")
    print(f"Lignes analysees     : {total}")
    print(f"Lignes conformes     : {conformes}")
    print(f"Lignes non conformes : {non_conformes}")
    print("\n[SUCCES] Rapprochement termine.")

finally:
    connexion.close()