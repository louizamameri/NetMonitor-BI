import csv
import random
from datetime import datetime, timedelta
from pathlib import Path
import pyodbc

SERVER = r'localhost'
DATABASE = 'NetMonitor_OLTP'
CSV_PATH = Path(__file__).resolve().parents[2] / 'NetMonitor_Sources' / 'registre_interventions_externe.csv'
DEBUT = datetime(2026, 1, 1)
FIN = datetime(2026, 7, 1)
random.seed(42)


def lire_dates():
    dates = {i: [] for i in range(1, 66)}
    with CSV_PATH.open(encoding='utf-8-sig', newline='') as fichier:
        for ligne in csv.DictReader(fichier, delimiter=';'):
            ref = ligne['Ref_Incident'].strip()
            if ref not in {f'INC-{i:03d}' for i in dates}:
                continue
            i = int(ref[4:])
            # Convention observee dans le CSV : cycle de 30 equipements.
            if ligne['Code_Equipement'].strip() != f'EQ-{(i-1)%30+1:03d}':
                continue
            for fmt in ('%Y-%m-%d', '%d/%m/%Y', '%d-%m-%Y', '%Y/%m/%d'):
                try:
                    d = datetime.strptime(ligne['Date_Intervention'].strip(), fmt)
                except ValueError:
                    continue
                if DEBUT <= d < FIN:
                    dates[i].append(d)
                break
    return dates


def alimenter():
    dates = lire_dates()
    cn = pyodbc.connect('DRIVER={ODBC Driver 18 for SQL Server};'
                        f'SERVER={SERVER};DATABASE={DATABASE};'
                        'Trusted_Connection=yes;TrustServerCertificate=yes;', autocommit=False)
    try:
        cur = cn.cursor()
        # Ne pas effacer ni dupliquer des donnees existantes.
        for table in ('SITE', 'EQUIPEMENT', 'RELEVE_PERFORMANCE', 'INCIDENT'):
            if cur.execute(f'SELECT COUNT(*) FROM dbo.{table}').fetchone()[0]:
                raise RuntimeError(f'Table {table} non vide : alimentation annulee.')
        sites = [('Site Alger', 'Alger', 'Centre'), ('Site Tizi Ouzou', 'Tizi Ouzou', 'Centre'),
                 ('Site Oran', 'Oran', 'Ouest'), ('Site Constantine', 'Constantine', 'Est'),
                 ('Site Ouargla', 'Ouargla', 'Sud')]
        ids_sites = []
        for site in sites:
            ids_sites.append(cur.execute('INSERT INTO dbo.SITE (nom_site,ville,region) OUTPUT INSERTED.id_site VALUES (?,?,?)', *site).fetchone()[0])
        print('SITE : 5 lignes preparees')
        ids_eq = {}
        types = ['Routeur', 'Commutateur', 'Serveur', "Point d'accès"]
        for i in range(1, 31):
            s = (i-1)//6
            t = types[(i-1)%4]
            ids_eq[i] = cur.execute('INSERT INTO dbo.EQUIPEMENT (code_equipement,nom,type,adresse_ip,etat,id_site) OUTPUT INSERTED.id_equipement VALUES (?,?,?,?,?,?)',
                f'EQ-{i:03d}', f'{t} {i:02d}', t, f'192.168.{s+1}.{(i-1)%6+10}', 'Actif', ids_sites[s]).fetchone()[0]
        print('EQUIPEMENT : 30 lignes preparees')
        incidents = []
        for i in range(1, 66):
            eq = (i-1)%30+1
            if dates[i]:
                detection = max(DEBUT, min(dates[i])-timedelta(days=random.randint(1, 3)))
                cloture = min(FIN-timedelta(seconds=1), max(dates[i])+timedelta(days=1))
                etat = 'Résolu'
            else:
                detection = DEBUT + timedelta(days=random.randrange(175), hours=8)
                etat = random.choice(['Ouvert', 'En cours', 'Résolu'])
                cloture = detection+timedelta(hours=24) if etat == 'Résolu' else None
            incidents.append((f'INC-{i:03d}', detection, cloture, random.choice(['Panne réseau','Saturation','Perte de connectivité','Latence élevée']), random.choice(['Faible','Moyenne','Élevée','Critique']), etat, ids_eq[eq]))
        releves = []
        for jour in range((FIN-DEBUT).days):
            for heure in (0, 6, 12, 18):
                instant = DEBUT + timedelta(days=jour, hours=heure)
                for i, identifiant in ids_eq.items():
                    # Certains equipements sont simules avec une charge plus forte.
                    charge = 20 if i in (1, 2, 3, 4, 5) else 0
                    releves.append((instant, round(random.uniform(10, 78)+charge,2), round(random.uniform(15,75)+charge,2), round(random.uniform(5,500),2), round(random.uniform(2,65)+charge,2), identifiant))
        cur.fast_executemany = True
        cur.executemany('INSERT INTO dbo.RELEVE_PERFORMANCE (date_heure,cpu,memoire,trafic,latence,id_equipement) VALUES (?,?,?,?,?,?)', releves)
        print(f'RELEVE_PERFORMANCE : {len(releves)} lignes preparees')
        cur.executemany('INSERT INTO dbo.INCIDENT (code_incident,date_detection,date_cloture,type,gravite,etat,id_equipement) VALUES (?,?,?,?,?,?,?)', incidents)
        print(f'INCIDENT : {len(incidents)} lignes preparees')
        cn.commit()
        print('[SUCCES] Alimentation terminee.')
    except Exception:
        cn.rollback()
        raise
    finally:
        cn.close()


if __name__ == '__main__':
    alimenter()