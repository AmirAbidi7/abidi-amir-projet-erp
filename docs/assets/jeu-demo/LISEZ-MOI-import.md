# Import du jeu de démonstration par CSV

Ces fichiers chargent les **lignes** du jeu de données de démonstration
([`09-guide-de-construction.md`](../../09-guide-de-construction.md) §A.5) dans
des tables **déjà créées**. Un CSV ne crée ni table, ni colonne, ni choix :
il remplit des tables existantes.

## Ordre d'import

| # | Fichier | Table cible | Lignes |
|---|---|---|---|
| 1 | `employes.csv` | `Employe` | 9 |
| 2 | `utilisateurs.csv` | `Utilisateur` | 6 |
| 3 | `soldes.csv` | `SoldeConge` | 9 |
| 4 | `parametres.csv` | `Parametre` | 5 |
| 5 | `jours-feries.csv` | `JourFerie` | 3 |
| 6 | `demande-marc.csv` | `DemandeConge` | 1 |

## Procédure (par fichier)

1. Power Apps Studio → **Données** → ouvrir la table → **...** → **Importer
   des données** (ou, côté portail Dataverse : **Importer** depuis la vue de
   la table).
2. Choisir le fichier CSV, puis l'action **Insérer** les nouvelles lignes.
3. Mapper les en-têtes aux colonnes de la table (sélection automatique
   proposée ; vérifier surtout `Email`, `Cle`, `Libelle`, qui sont les
   colonnes principales).
4. Terminer, puis ouvrir le journal d'import : **aucune ligne en échec**
   avant de passer au fichier suivant.

## La colonne GUID (`crdd2_*id`)

Chaque CSV commence par une colonne `crdd2_<table>id` contenant un GUID
généré pour chaque ligne. C'est la clé primaire auto-générée de la table :
certains assistants d'import la signalent comme « champ requis » et refusent
de continuer sans mappage. Mapper alors cette colonne sur elle-même
(`crdd2_employeid` → `crdd2_employeid`) : l'import insère les lignes avec
ces GUID, ce qui est exactement le comportement voulu. Ne jamais laisser
cette colonne sur « Do not import » si l'assistant l'exige.

## Points d'attention

- **`Actif`** (`employes.csv`) : valeurs `true`/`false` pour l'assistant
  d'import. Si le mappage refuse, utiliser `1`/`0`.
- **`Role`** (`utilisateurs.csv`) et **`TypeConge`/`Statut`**
  (`demande-marc.csv`) : les fichiers contiennent les **libellés** des choix
  tels que définis dans le guide (`Employe`, `Manager`, `RH` ; `Annuel` ;
  `ValideeRH`). Si un libellé a été créé différemment dans ton environnement
  (accents, casse), corriger le CSV **ou** le libellé — les deux doivent
  coïncider.
- **Dates** au format `AAAA-MM-JJ`, tel quel.
- **`demande-marc.csv`** : une seule ligne, tapable à la main en 30 secondes
  si l'import rechigne sur les choix. La saisir donne le même résultat.
- Après import, vérifier les compteurs de la porte A.6 du guide :
  9 employés, 9 soldes, 5 paramètres, 3 fériés, 1 demande.
