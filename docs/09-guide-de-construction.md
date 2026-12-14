# 09 — Guide de construction et de démonstration

Ce document est le **seul** à garder ouvert pendant la construction. Il donne
l'ordre exact des opérations, les propriétés à copier et les valeurs de test.
Les spécifications détaillées restent la référence : en cas d'écart, ce sont
[`powerapps/screens/`](../powerapps/screens) et
[`powerautomate/specs/`](../powerautomate/specs) qui font foi.

## 0. Mode d'emploi

Le travail est découpé en **portes**. Une porte franchie est un état stable :
on peut s'arrêter là, montrer ce qui marche, et reprendre plus tard.

| Porte | Contenu | Durée | À la fin, on peut… |
|---|---|---|---|
| **A** | Dataverse : 4 tables, 5 colonnes, jeu de données | 45 min | voir les données dans le portail |
| **B** | Application : socle + 3 écrans | 75 min | naviguer, saisir une demande, changer de rôle |
| **C** | `FLX-01 Soumission` | 40 min | soumettre, voir les refus des règles |
| **D** | `FLX-02 Circuit` | 30 min | valider N1 puis RH, voir le solde bouger |
| **E** | Recette express | 20 min | démontrer le processus complet |
| **F** | Reste du périmètre | 2 h+ | historique, soldes, relances, cloisonnement |

**Règle d'or :** ne jamais s'arrêter au milieu d'une porte. Une porte finie vaut
mieux que deux portes à moitié. Si le temps manque, on s'arrête à la fin de D :
c'est déjà le processus complet, trois rôles et cinq règles sur sept.

---

## Porte A — Dataverse

### A.1 Vérifier l'environnement et le préfixe

1. Ouvrir <https://make.powerapps.com>, sélectionner l'environnement qui
   contient déjà `DemandeConge`.
2. **Tables** → ouvrir `DemandeConge` → **Paramètres** : relever le **nom**
   logique (par exemple `new_demandeconge`). Le préfixe (`new_`) est utilisé
   dans les filtres OData des flux. S'il diffère, remplacer partout.

### A.2 Les quatre tables à créer

Procédure détaillée : [`07-creation-des-tables.md`](07-creation-des-tables.md).
Noms exacts — le **pluriel** est le nom utilisé dans Power Fx :

| Table (affichage) | Nom | Pluriel | Colonne principale |
|---|---|---|---|
| Employé | `Employe` | `Employes` | `Email` (texte) |
| Jour férié | `JourFerie` | `JoursFeries` | `Libelle` (texte) |
| Utilisateur | `Utilisateur` | `Utilisateurs` | `Email` (texte) |
| Historique validation | `HistoriqueValidation` | `HistoriquesValidation` | `Nom` (laisser) |

Colonnes, dans l'ordre :

- `Employe` : `Matricule`, `Nom`, `Prenom`, `Service`, `ManagerEmail`,
  `SuppleantEmail` (facultatif), `DateEntree` (date), `Actif` (oui/non, défaut oui).
- `JourFerie` : `Date` (date).
- `Utilisateur` : `Role` (choix : `Employe`=1, `Manager`=2, `RH`=3).
- `HistoriqueValidation` : `DemandeCongeId` (recherche → `DemandeConge`,
  **renommer** le champ ainsi), `Etape` (entier), `Decideur` (texte),
  `Decision` (choix : `Validee`=1, `Refusee`=2, `Annulee`=3, `Relance`=4,
  `Erreur`=5, `Soumise`=6), `DateDecision` (date/heure, défaut = maintenant),
  `Commentaire` (texte multiligne).

### A.3 Les cinq colonnes à ajouter

| Table | Colonne | Type | Défaut |
|---|---|---|---|
| `DemandeConge` | `DemiDebut` | Oui/Non | Non |
| `DemandeConge` | `DemiFin` | Oui/Non | Non |
| `DemandeConge` | `NbRelances` | Nombre entier | 0 |
| `DemandeConge` | `DerniereRelance` | Date et heure | — |
| `SoldeConge` | `MotifAjustement` | Texte multiligne | — |

Les deux premières ne sont pas décoratives : `FLX-01` recalcule `NbJours` et
doit connaître les demi-journées, sinon l'aperçu de l'écran et la valeur écrite
en base divergent. Leur nom logique est `new_demidebut` et `new_demifin` — c'est
celui qu'utilisent les expressions du flux.

### A.4 Vérifier les valeurs des choix

`DemandeConge` → `Statut` doit valoir, dans cet ordre :
`Brouillon`=1, `Soumise`=2, `ValideeN1`=3, `ValideeRH`=4, `Refusee`=5,
`Annulee`=6. Idem `TypeConge` : `Annuel`=1, `Maladie`=2, `Sans solde`=3,
`Récupération`=4.

Les flux filtrent sur ces entiers. Un ordre différent ne provoque **aucune
erreur** : la file est simplement vide.

### A.5 Jeu de données de démonstration

Neuf employés — les effectifs comptent pour RG-05, donc les neuf lignes sont
nécessaires, pas seulement les comptes utilisés à l'écran.

| Email | Matricule | Nom | Prenom | Service | ManagerEmail | SuppleantEmail | DateEntree | Actif |
|---|---|---|---|---|---|---|---|---|
| jean.dupont@demo.local | M001 | Dupont | Jean | Informatique | sophie.martin@demo.local | | 2021-09-01 | Oui |
| leila.haddad@demo.local | M002 | Haddad | Leila | Informatique | sophie.martin@demo.local | | 2022-03-14 | Oui |
| karim.benali@demo.local | M003 | Benali | Karim | Informatique | sophie.martin@demo.local | | 2020-01-06 | Oui |
| sophie.martin@demo.local | M004 | Martin | Sophie | Informatique | amine.ziani@demo.local | karim.benali@demo.local | 2019-05-02 | Oui |
| marc.leroy@demo.local | M005 | Leroy | Marc | Comptabilité | amine.ziani@demo.local | | 2023-02-01 | Oui |
| fatima.belkacem@demo.local | M006 | Belkacem | Fatima | Comptabilité | amine.ziani@demo.local | | 2021-11-15 | Oui |
| youcef.amrani@demo.local | M007 | Amrani | Youcef | Comptabilité | amine.ziani@demo.local | | 2024-01-08 | Oui |
| amine.ziani@demo.local | M008 | Ziani | Amine | Direction | *(vide)* | | 2018-04-02 | Oui |
| nadia.cherif@demo.local | M009 | Cherif | Nadia | RH | amine.ziani@demo.local | | 2019-09-30 | Oui |

Rôles applicatifs :

| Email | Role |
|---|---|
| jean.dupont@demo.local | Employe |
| leila.haddad@demo.local | Employe |
| karim.benali@demo.local | Employe |
| sophie.martin@demo.local | Manager |
| amine.ziani@demo.local | Manager |
| nadia.cherif@demo.local | RH |

Soldes, exercice **2026**. Les valeurs diffèrent de
[`06-plan-de-recette.md`](06-plan-de-recette.md) sur un point : Karim a
`JoursEnAttente = 0`, car sa demande pré-chargée n'existe pas dans ce jeu
minimal — un solde en attente sans demande derrière est une incohérence que le
jury peut voir.

| Employe | Annee | JoursAcquis | JoursPris | JoursEnAttente | Lecture |
|---|---|---|---|---|---|
| jean.dupont@demo.local | 2026 | 30 | 10 | 0 | 20 disponibles |
| leila.haddad@demo.local | 2026 | 30 | 28 | 0 | **2 disponibles** → RG-02 |
| karim.benali@demo.local | 2026 | 30 | 20 | 0 | 10 disponibles |
| sophie.martin@demo.local | 2026 | 30 | 15 | 0 | 15 disponibles |
| marc.leroy@demo.local | 2026 | 30 | 5 | 0 | 25 disponibles |
| fatima.belkacem@demo.local | 2026 | 30 | 0 | 0 | 30 disponibles |
| youcef.amrani@demo.local | 2026 | 25 | 0 | 0 | 25 disponibles |
| amine.ziani@demo.local | 2026 | 30 | 12 | 0 | 18 disponibles |
| nadia.cherif@demo.local | 2026 | 30 | 8 | 0 | 22 disponibles |

Paramètres :

| Cle | Valeur | Description |
|---|---|---|
| CouvertureMinPourcent | 50 | Seuil RG-05 |
| DelaiRelanceHeures | 48 | FLX-03 |
| NbRelancesMax | 2 | FLX-03 |
| JoursAcquisAnnuelsDefaut | 30 | Initialisation |
| JoursParSemaine | 5 | RG-01 |

Jours fériés (l'exercice en cours est 2026) :

| Libelle | Date |
|---|---|
| Jour de l'an | 2026-01-01 |
| Fête du travail | 2026-05-01 |
| Noël | 2026-12-25 |

**Une seule demande pré-chargée.** Marc, en congé validé du lundi 21 au
mercredi 23, sert de base à RG-05 : c'est lui qui rend la deuxième absence de
Comptabilité refusée.

| Demandeur | Type | Debut | Fin | NbJours | Statut | ValideurN1 | Motif |
|---|---|---|---|---|---|---|---|
| marc.leroy@demo.local | Annuel | 2026-12-21 | 2026-12-23 | 3 | ValideeRH | amine.ziani@demo.local | Jeu de données |

> **Dates.** Le jeu ci-dessus suppose une démonstration le **mardi 15 décembre
> 2026**. Si la date change, décaler toutes les demandes sur « le lundi de la
> semaine suivante » : c'est la seule contrainte, et elle vient de RG-07
> (pas de demande dans le passé).

### A.6 Contrôle de sortie de porte

- [ ] 7 tables visibles dans **Données** de Power Apps Studio.
- [ ] `Statut` et `TypeConge` aux bonnes valeurs numériques.
- [ ] 9 employés, 9 soldes, 5 paramètres, 3 jours fériés, 1 demande.
- [ ] La demande de Marc est bien **Validée RH** — pas « Validée N1 ».

---

## Porte B — Application canvas

### B.1 Création

1. <https://make.powerapps.com> → **Créer** → **Application vide** →
   **Tablette** (format paysage, plus lisible en démonstration).
2. Nom : `CongesAbidi`. Format : paysage, taille 1366 × 768.
3. **Données** → **Ajouter des données** → chercher et cocher les 7 tables.
4. Renommer les trois écrans : `scrAccueil`, `scrNouvelleDemande`,
   `scrValidation` (clic droit → Renommer).

### B.2 `App.OnStart`

```powerapps
ClearCollect(colFeries, JoursFeries);

ClearCollect(
    colComptesDemo,
    { Libelle: "Compte réel — " & User().Email,             Email: "" },
    { Libelle: "Jean Dupont — Employé (Informatique)",      Email: "jean.dupont@demo.local" },
    { Libelle: "Leila Haddad — Employée (Informatique)",    Email: "leila.haddad@demo.local" },
    { Libelle: "Sophie Martin — Manager (Informatique)",    Email: "sophie.martin@demo.local" },
    { Libelle: "Karim Benali — Suppléant (Informatique)",   Email: "karim.benali@demo.local" },
    { Libelle: "Fatima Belkacem — Employée (Comptabilité)", Email: "fatima.belkacem@demo.local" },
    { Libelle: "Amine Ziani — Direction (sans manager)",    Email: "amine.ziani@demo.local" },
    { Libelle: "Nadia Cherif — RH",                         Email: "nadia.cherif@demo.local" }
);

Set(varEmailSimule, Blank());
Set(varAnneeCourante, Year(Today()))
```

### B.3 Le bouton d'identité

Sur `scrAccueil`, insérer un **Bouton**, le renommer `btnInit`, le placer en
haut à gauche, largeur et hauteur **1**, `Visible` = true, `Fill` transparent.

```powerapps
// btnInit.OnSelect
Set(varEmailActif, If(IsBlank(varEmailSimule), User().Email, varEmailSimule));

Set(varUsrCourant, LookUp(Utilisateurs, Email = varEmailActif));
Set(varEmpCourant, LookUp(Employes, Email = varEmailActif));
Set(varSoldeCourant,
    LookUp(SoldesConges, Employe = varEmailActif && Annee = varAnneeCourante));
Set(varSoldeDisponible,
    If(IsBlank(varSoldeCourant), 0,
       varSoldeCourant.JoursAcquis
       - varSoldeCourant.JoursPris
       - varSoldeCourant.JoursEnAttente));

Set(varRole, If(IsBlank(varUsrCourant), "Inconnu", varUsrCourant.Role.Value));
Set(varEstRH, varRole = "RH");
Set(varEstManager, varRole = "Manager" || varEstRH)
```

```powerapps
// scrAccueil.OnVisible
Select(btnInit)
```

### B.4 `scrAccueil` — contrôles et propriétés

| Contrôle | Type | Propriété | Valeur |
|---|---|---|---|
| `lblTitre` | Étiquette | Text | `"Mes congés"` · Size 28 · Bold |
| `lblUtilisateur` | Étiquette | Text | `If(IsBlank(varEmpCourant), varEmailActif, varEmpCourant.Prenom & " " & varEmpCourant.Nom)` |
| `lblRole` | Étiquette | Text | `varRole` |
| `lblSoldeLibelle` | Étiquette | Text | `"Solde disponible"` |
| `lblSoldeValeur` | Étiquette | Text | `If(IsBlank(varSoldeCourant), "—", Text(varSoldeDisponible, "0.0") & " j")` |
| | | Color | `If(IsBlank(varSoldeCourant), ColorValue("#8A8A8A"), varSoldeDisponible <= 0, ColorValue("#C0392B"), ColorValue("#1B7A3E"))` |
| `lblSoldeDetail` | Étiquette | Text | `If(IsBlank(varSoldeCourant), "Aucun droit initialisé pour " & varAnneeCourante & " — contactez les RH", "Acquis " & Text(varSoldeCourant.JoursAcquis, "0.0") & " · Pris " & Text(varSoldeCourant.JoursPris, "0.0") & " · En attente " & Text(varSoldeCourant.JoursEnAttente, "0.0"))` |
| `btnNouvelleDemande` | Bouton | Text | `"Nouvelle demande"` |
| | | Visible | `!IsBlank(varEmpCourant)` |
| | | OnSelect | `Navigate(scrNouvelleDemande, ScreenTransition.Fade)` |
| `btnValidation` | Bouton | Text | `"À valider"` |
| | | Visible | `varEstManager` |
| | | OnSelect | `Navigate(scrValidation, ScreenTransition.Fade)` |
| `galDemandesEnCours` | Galerie verticale | Items | voir ci-dessous |
| | | Height | 300 |
| `lblDemandeType` (dans la galerie) | Étiquette | Text | `ThisItem.TypeConge.Value` |
| `lblDemandeDates` | Étiquette | Text | `Text(ThisItem.DateDebut, "dd/mm/yyyy") & " → " & Text(ThisItem.DateFin, "dd/mm/yyyy") & " · " & Text(ThisItem.NbJours, "0.0") & " j"` |
| `lblDemandeStatut` | Étiquette | Text | `Switch(ThisItem.Statut.Value, "Brouillon", "Brouillon", "Soumise", "En attente du manager", "ValideeN1", "En attente des RH", ThisItem.Statut.Value)` |

```powerapps
// galDemandesEnCours.Items
SortByColumns(
    Filter(
        DemandesConges,
        Demandeur = varEmailActif
        && Statut.Value in ["Brouillon", "Soumise", "ValideeN1"]
    ),
    "DateDebut",
    SortOrder.Ascending
)
```

**Le mode démonstration** — un bandeau et un sélecteur, en haut de l'écran :

| Contrôle | Type | Propriété | Valeur |
|---|---|---|---|
| `conModeDemo` | Conteneur horizontal | Visible | `!IsBlank(varEmailSimule)` |
| | | Fill | `ColorValue("#FFF4CE")` |
| `lblModeDemo` | Étiquette | Text | `"MODE DÉMONSTRATION — vous agissez en tant que " & varEmpCourant.Prenom & " " & varEmpCourant.Nom & " · " & varRole` |
| `drpModeDemo` | Liste déroulante | Items | `colComptesDemo` |
| | | Default | `LookUp(colComptesDemo, Email = If(IsBlank(varEmailSimule), "", varEmailSimule))` |
| | | OnChange | `Set(varEmailSimule, drpModeDemo.Selected.Email); Select(btnInit)` |
| `btnQuitterDemo` | Bouton | Text | `"Revenir à mon compte"` |
| | | OnSelect | `Set(varEmailSimule, Blank()); Select(btnInit)` |

> Le bandeau reste affiché en permanence quand le mode est actif : c'est ce qui
> rend la concession honnête. Un jury accepte un mode démonstration étiqueté ;
> il n'accepte pas une identité falsifiée en silence.

### B.5 `scrNouvelleDemande`

| Contrôle | Type | Propriété | Valeur |
|---|---|---|---|
| `btnRetour` | Icône/Bouton | OnSelect | `Back()` |
| `drpTypeConge` | Liste déroulante | Items | `["Annuel", "Maladie", "Sans solde", "Récupération"]` |
| `dpDateDebut` | Sélecteur de date | | |
| `dpDateFin` | Sélecteur de date | | |
| `chkDemiDebut` | Case à cocher | Text | `"Demi-journée au début"` |
| `chkDemiFin` | Case à cocher | Text | `"Demi-journée à la fin"` |
| `txtMotif` | Zone de texte | Mode | Multiligne |
| `attJustificatif` | **Attachments** (moderne) | Items | `Blank()` |
| | | MaxAttachments | `1` |
| | | Visible | `drpTypeConge.Selected.Value = "Maladie"` |
| `lblNbJours` | Étiquette | Text | formule RG-01 ci-dessous |
| `lblSoldeProjete` | Étiquette | Text | `With({projete: varSoldeDisponible - Value(lblNbJours.Text)}, If(IsBlank(varSoldeCourant), "Aucun droit pour " & varAnneeCourante, "Reste après validation : " & Text(projete, "0.0") & " j"))` |
| | | Color | `If(Value(lblNbJours.Text) > varSoldeDisponible, ColorValue("#C0392B"), ColorValue("#1B7A3E"))` |
| `lblErreur` | Étiquette | Visible | `false` (valeur initiale) |
| | | Color | `ColorValue("#C0392B")` |
| `btnSoumettre` | Bouton | Text | `"Soumettre"` |
| | | DisplayMode | voir ci-dessous |

```powerapps
// lblNbJours.Text — RG-01
With(
    { deb: dpDateDebut.SelectedDate, fin: dpDateFin.SelectedDate },
    If(
        IsBlank(deb) || IsBlank(fin) || fin < deb,
        0,
        Max(
            0.5,
            CountRows(
                Filter(
                    ForAll(
                        Sequence(DateDiff(deb, fin, Days) + 1),
                        DateAdd(deb, Value - 1, Days)
                    ),
                    Weekday(Value, Monday) <= 5
                    && IsBlank(LookUp(colFeries, Date = Value))
                )
            )
            - If(chkDemiDebut.Value, 0.5, 0)
            - If(chkDemiFin.Value, 0.5, 0)
        )
    )
)
```

```powerapps
// btnSoumettre.DisplayMode
If(
    IsBlank(drpTypeConge.Selected.Value)
    || IsBlank(dpDateDebut.SelectedDate)
    || IsBlank(dpDateFin.SelectedDate)
    || dpDateFin.SelectedDate < dpDateDebut.SelectedDate
    || IsBlank(txtMotif.Text)
    || Value(lblNbJours.Text) <= 0
    || Value(lblNbJours.Text) > varSoldeDisponible
    || (drpTypeConge.Selected.Value = "Maladie" && IsEmpty(attJustificatif.Attachments))
    || locEnvoiEnCours,
    DisplayMode.Disabled,
    DisplayMode.Edit
)
```

`btnSoumettre.OnSelect` : copier depuis
[`screens/02-nouvelle-demande.md`](../powerapps/screens/02-nouvelle-demande.md)
§5. Deux points à ne pas rater :

- `Demandeur: varEmailActif` — jamais `User().Email`.
- Le justificatif s'écrit `{ FileName: …, Value: … }`, pas la pièce jointe brute.

### B.6 `scrValidation`

| Contrôle | Type | Propriété | Valeur |
|---|---|---|---|
| `btnRetour` | Bouton | OnSelect | `Back()` |
| `lblTitre` | Étiquette | Text | `"À valider"` |
| `galFile` | Galerie verticale | Items | voir ci-dessous |
| `lblDemandeur` | Étiquette | Text | `ThisItem.Demandeur` |
| `lblPeriode` | Étiquette | Text | `Text(ThisItem.DateDebut, "dd/mm/yyyy") & " → " & Text(ThisItem.DateFin, "dd/mm/yyyy") & " · " & Text(ThisItem.NbJours, "0.0") & " j"` |
| `lblNiveau` | Étiquette | Text | `If(ThisItem.Statut.Value = "Soumise", "Niveau 1 · Manager", "Niveau 2 · RH")` |
| `lblContexteSolde` | Étiquette | Text | spécification §3 |
| `txtCommentaire` | Zone de texte | Mode | Multiligne |
| `btnValider` | Bouton | DisplayMode | `If(IsBlank(galFile.Selected.DemandeCongeId) || locEnCours, DisplayMode.Disabled, DisplayMode.Edit)` |
| `btnRefuser` | Bouton | DisplayMode | idem |

```powerapps
// galFile.Items
SortByColumns(
    Switch(
        true,
        varEstRH,
            Filter(
                DemandesConges,
                Statut.Value = "ValideeN1"
                || (Statut.Value = "Soumise" && ValideurN1 = "RH")
            ),
        varEstManager,
            Filter(
                DemandesConges,
                Statut.Value = "Soumise" && ValideurN1 = varEmailActif
            ),
        Filter(DemandesConges, false)
    ),
    "DateDebut",
    SortOrder.Ascending
)
```

```powerapps
// scrValidation.OnVisible
Set(locEnCours, false);
Reset(txtCommentaire)
```

Les deux `OnSelect` appellent `'FLX-02 Circuit'.Run(id, action, varEmailActif, commentaire)`
— la signature complète est dans
[`screens/04-validation.md`](../powerapps/screens/04-validation.md) §4.

### B.7 Quatre noms à vérifier dans les suggestions

Les formules de ce dépôt écrivent `locDemande.DemandeCongeId`, `ValideurN1`,
`HistoriquesValidation`. Ces noms viennent du modèle ; le portail peut les
présenter autrement. Une fois, au début :

| À vérifier | Où | Si différent |
|---|---|---|
| Champ d'identifiant de la demande | taper `locDemande.` et lire la liste | prendre celui proposé, l'identifiant est souvent le nom de la table |
| Recherche de l'historique | table `HistoriqueValidation`, colonne `DemandeCongeId` | la renommer (voir doc 07) |
| Noms de tables | volet **Données** | corriger le pluriel de la table, pas les cinq écrans |
| `ValideurN1` | colonne de `DemandeConge` | renommer la colonne |

Ne jamais taper un nom de colonne à l'aveugle : Power Apps accepte un nom
inexistant jusqu'à l'exécution, et l'erreur apparaît alors au pire moment.

### B.8 Contrôle de sortie de porte

- [ ] L'application démarre sur `scrAccueil` sans erreur rouge.
- [ ] Le nom de l'utilisateur simulé s'affiche, le solde aussi.
- [ ] Choisir « Sophie Martin » fait apparaître le bouton **À valider** ;
      choisir « Jean Dupont » le fait disparaître.
- [ ] `lblNbJours` affiche 4 pour 21 → 25 décembre 2026 (Noël exclu).

---

## Porte C — `FLX-01 Soumission`

Créer le flux : <https://make.powerautomate.com> → **Créer** → **Flux
instantané** → déclencheur **Power Apps (V2)** → une entrée **Texte**.
Nommer le flux `FLX-01 Soumission`.

Les noms logiques ci-dessous supposent le préfixe `new_`. Vérifier une fois,
puis remplacer si nécessaire. **Insérer les jetons du déclencheur avec le
sélecteur de contenu dynamique** : les clés internes (`text`, `text_1`) ne sont
pas stables.

| # | Action | Réglage |
|---|---|---|
| 1 | Initialiser une variable `varMessage` | Chaîne, `""` |
| 2 | Initialiser une variable `varRegle` | Chaîne, `""` |
| 3 | Initialiser une variable `varSucces` | Booléen, `false` |
| 4 | **Obtenir une ligne par ID** `DemandeConge` | ID = jeton `demandeId` → renommer `Demande` |
| 5 | **Lister des lignes** `Employe` | filtre ci-dessous, nombre max 1 → `Employe` |
| 6 | Composer `EmployeCourant` | `first(outputs('Employe')?['body/value'])` |
| 7 | Composer `Debut` / `Fin` | `outputs('Demande')?['body']?['new_datedebut']` (idem `new_datefin`) |
| 8 | Composer `DateMin` | `if(equals(outputs('Demande')?['body']?['new_typeconge'], 2), formatDateTime(addDays(utcNow(), -5), 'yyyy-MM-dd'), formatDateTime(utcNow(), 'yyyy-MM-dd'))` |
| 9 | **Condition** `RG-07 date` | `less(formatDateTime(outputs('Debut'), 'yyyy-MM-dd'), outputs('DateMin'))` → oui : `varMessage` = message, `varRegle` = `RG-07` |
| 10 | **Condition** `RG-07 justificatif` | `and(equals(outputs('Demande')?['body']?['new_typeconge'], 2), empty(outputs('Demande')?['body']?['new_justificatif']))` → oui : idem |
| 11 | **Lister des lignes** `JourFerie` | sans filtre → `Feries` |
| 12 | **Sélectionner** `FeriesTexte` | de `Feries` → `formatDateTime(item()?['new_date'], 'yyyy-MM-dd')` |
| 13 | Composer `Jours` | `range(0, add(div(sub(ticks(outputs('Fin')), ticks(outputs('Debut'))), 864000000000), 1))` |
| 14 | **Sélectionner** `JoursOuvres` | de `Jours` → `if(and(greaterOrEquals(dayOfWeek(addDays(outputs('Debut'), item())), 1), lessOrEquals(dayOfWeek(addDays(outputs('Debut'), item())), 5)), formatDateTime(addDays(outputs('Debut'), item()), 'yyyy-MM-dd'), null)` |
| 15 | **Filtrer un tableau** `JoursRetenus` | de `JoursOuvres` → `and(not(equals(item(), null)), not(contains(body('FeriesTexte'), item())))` |
| 16 | Composer `NbJours` | `max(0.5, sub(length(body('JoursRetenus')), add(if(equals(outputs('Demande')?['body']?['new_demidebut'], true), 0.5, 0), if(equals(outputs('Demande')?['body']?['new_demifin'], true), 0.5, 0))))` |
| 17 | **Condition** `RG-01 positif` | `lessOrEquals(outputs('NbJours'), 0)` → oui : `varMessage` = « La période ne contient aucun jour ouvré. », `varRegle` = `RG-01` |
| 18 | **Lister des lignes** `Actives` | filtre RG-03 ci-dessous, 100 lignes |
| 19 | **Condition** `RG-03 chevauchement` | `greater(length(outputs('Actives')?['body/value']), 0)` → oui : message citant `new_datedebut` / `new_datefin` du premier élément, `varRegle` = `RG-03` |
| 20 | **Lister des lignes** `Soldes` | `new_employe eq '<demandeur>' and new_annee eq <année>` → `Soldes` |
| 21 | Composer `Disponible` | `if(empty(outputs('Soldes')?['body/value']), 0, sub(sub(first(outputs('Soldes')?['body/value'])?['new_joursacquis'], first(outputs('Soldes')?['body/value'])?['new_jourpris']), first(outputs('Soldes')?['body/value'])?['new_joursenattente']))` |
| 22 | **Condition** `RG-02` | `or(empty(outputs('Soldes')?['body/value']), greater(outputs('NbJours'), outputs('Disponible')))` → oui : message (deux variantes : aucun droit / insuffisant, avec `formatNumber(...)`), `varRegle` = `RG-02` |
| 23 | **Lister des lignes** `Parametres` | `new_cle eq 'CouvertureMinPourcent'` |
| 24 | Composer `Seuil` | `first(outputs('Parametres')?['body/value'])?['new_valeur']` |
| 25 | **Lister des lignes** `Effectif` | `new_service eq '<service>' and new_actif eq true` → `Effectif` |
| 26 | Composer `EffectifNb` | `length(outputs('Effectif')?['body/value'])` |
| 27 | **Sélectionner** `EmailsService` | de `Effectif` → `concat('new_demandeur eq ''', item()?['new_email'], '''')` |
| 28 | Composer `ClauseEmails` | `concat('(', join(body('EmailsService'), ' or '), ')')` |
| 29 | **Appliquer à chacun** `Jours` | → conditions, lecture et test ci-dessous |

Dans la boucle, trois conditions imbriquées, puis la lecture et le test :

```text
Condition « message vide »      : empty(variables('varMessage'))
  Condition « jour ouvré »      : and(greaterOrEquals(dayOfWeek(addDays(outputs('Debut'), item())),1),
                                       lessOrEquals(dayOfWeek(addDays(outputs('Debut'), item())),5))
    Condition « pas férié »     : not(contains(body('FeriesTexte'),
                                       formatDateTime(addDays(outputs('Debut'), item()), 'yyyy-MM-dd')))
      Lister des lignes `Absents` : new_statut eq 4
                                    and new_datedebut le '<jour>'
                                    and new_datefin ge '<jour>'
                                    and <ClauseEmails>
      Condition « couverture »  : less(
                                     div(mul(sub(outputs('EffectifNb'), add(length(outputs('Absents')?['body/value']), 1)), 100),
                                         outputs('EffectifNb')),
                                     outputs('Seuil'))
```

Le `<jour>` injecté dans le filtre est
`formatDateTime(addDays(outputs('Debut'), item()), 'yyyy-MM-dd')`.
En cas de couverture insuffisante, renseigner `varMessage` avec le jour, le
nombre d'absents, l'effectif et le taux, et `varRegle` = `RG-05`. La condition
« message vide » en tête de boucle garantit que seule la **première** règle
enfreinte est rapportée.

Suite, hors boucle :

| # | Action | Réglage |
|---|---|---|
| 30 | **Lister des lignes** `AbsenceManager` | `new_demandeur eq '<manager>' and new_statut eq 4 and new_datedebut le '<fin>' and new_datefin ge '<debut>'` |
| 31 | Composer `Valideur` | `if(empty(outputs('EmployeCourant')?['new_manageremail']), 'RH', if(greater(length(outputs('AbsenceManager')?['body/value']), 0), if(empty(outputs('EmployeCourant')?['new_suppleantemail']), 'RH', outputs('EmployeCourant')?['new_suppleantemail']), outputs('EmployeCourant')?['new_manageremail']))` |
| 32 | Composer `ValideurFinal` | `if(equals(outputs('Valideur'), outputs('Demande')?['body']?['new_demandeur']), 'RH', outputs('Valideur'))` |
| 33 | **Condition** `Aucune erreur` | `empty(variables('varMessage'))` |

Branche **oui** (l'ordre des écritures compte) :

> Sur une colonne de choix, le connecteur Dataverse attend la **valeur
> entière**. Le plus sûr : choisir l'option dans la liste déroulante de
> l'action (elle écrit l'entier), et non taper le libellé. Pour une valeur
> calculée, basculer la case en mode expression.

1. **Mettre à jour une ligne** `DemandeConge` : `Statut` = Soumise,
   `ValideurN1` = `outputs('ValideurFinal')`, `NbJours` = `outputs('NbJours')`.
2. **Mettre à jour une ligne** `SoldeConge` : `JoursEnAttente` =
   `add(first(outputs('Soldes')?['body/value'])?['new_joursenattente'], outputs('NbJours'))`.
3. **Ajouter une ligne** `HistoriqueValidation` : demande liée via le
   sélecteur, `Etape` = 0, `Decideur` = demandeur, `Decision` = Soumise,
   `DateDecision` = `utcNow()`, `Commentaire` = `"Soumission"`.
4. **Définir une variable** `varSucces` = `true`, `varMessage` =
   `concat('Demande soumise. Valideur : ', outputs('ValideurFinal'))`.

Branche **non** : rien à faire, `varMessage` est déjà renseigné.

Enfin :

| # | Action | Réglage |
|---|---|---|
| 34 | **Répondre à Power Apps ou au flux** | Corps : `succes` = `variables('varSucces')`, `message` = `variables('varMessage')`, `regle` = `variables('varRegle')` |

Filtres OData à copier :

```text
// Employe du demandeur
new_email eq '<demandeur>'

// RG-03 — demandes actives qui chevauchent
new_demandeur eq '<demandeur>'
and new_demandecongeid ne <identifiant de la demande>
and (new_statut eq 2 or new_statut eq 3 or new_statut eq 4)
and new_datedebut le '<fin>'
and new_datefin ge '<debut>'
```

Le nom de la clé primaire (`new_demandecongeid`) se lit dans `DemandeConge` →
**Colonnes** → colonne `DemandeConge`. Si le filtre est refusé, retirer la
clause `ne` : le test de chevauchement porte alors aussi sur la demande
elle-même, qui est encore en `Brouillon` et donc exclue par le filtre de statut.

### C.1 Contrôle de sortie de porte

Bouton `btnSoumettre` → `'FLX-01 Soumission'.Run(locDemande.DemandeCongeId)`.
Tester quatre cas, dans cet ordre :

| Cas | Attendu |
|---|---|
| Jean, 21 → 25 décembre | succès, `NbJours` = 4, `ValideurN1` = sophie, `JoursEnAttente` = 4 |
| Jean, date de début hier | refus RG-07 (même si la demande chevauche) |
| Leila, 21 → 25 décembre | refus RG-02, « 2 disponible(s) » |
| Fatima, 21 → 23 décembre | refus RG-05, « 2 absents sur 3 (33 %) » |

---

## Porte D — `FLX-02 Circuit`

Même déclencheur, **quatre** entrées texte : `demandeId`, `action`, `appelant`,
`commentaire`. Nommer le flux `FLX-02 Circuit`.

| # | Action | Réglage |
|---|---|---|
| 1 | Initialiser `varSucces` / `varMessage` | `false` / `""` |
| 2 | Composer `P_action` | jeton `action` (sélecteur de contenu dynamique) |
| 3 | Composer `P_appelant` | jeton `appelant` |
| 4 | Composer `P_commentaire` | jeton `commentaire` |
| 5 | **Obtenir une ligne par ID** `DemandeConge` | jeton `demandeId` → `Demande` |
| 6 | Composer `Statut` | `outputs('Demande')?['body']?['new_statut']` |
| 7 | Composer `TransitionOk` | voir ci-dessous |
| 8 | **Lister des lignes** `Utilisateur` | `new_email eq '@{outputs('P_appelant')}'` → `Utilisateur` |
| 9 | Composer `RoleAppelant` | `if(empty(outputs('Utilisateur')?['body/value']), 0, first(outputs('Utilisateur')?['body/value'])?['new_role'])` |
| 10 | Composer `Autorise` | voir ci-dessous |
| 11 | Composer `RefusSansMotif` | `and(startsWith(outputs('P_action'), 'Refus'), empty(trim(outputs('P_commentaire'))))` |
| 12 | **Condition** `Décision valide` | `and(outputs('TransitionOk'), outputs('Autorise'), not(outputs('RefusSansMotif')))` |

```text
TransitionOk =
or(
  and(equals(outputs('Statut'), 2),
      or(equals(outputs('P_action'), 'ValidationN1'),
         equals(outputs('P_action'), 'RefusN1'),
         equals(outputs('P_action'), 'Annulation'))),
  and(equals(outputs('Statut'), 1), equals(outputs('P_action'), 'Annulation')),
  and(equals(outputs('Statut'), 3),
      or(equals(outputs('P_action'), 'ValidationRH'),
         equals(outputs('P_action'), 'RefusRH'),
         equals(outputs('P_action'), 'Annulation')))
)

Autorise =
or(
  and(or(equals(outputs('P_action'), 'ValidationN1'), equals(outputs('P_action'), 'RefusN1')),
      or(equals(outputs('P_appelant'), outputs('Demande')?['body']?['new_valideurn1']),
         and(equals(outputs('Demande')?['body']?['new_valideurn1'], 'RH'),
             equals(outputs('RoleAppelant'), 3)))),
  and(or(equals(outputs('P_action'), 'ValidationRH'), equals(outputs('P_action'), 'RefusRH')),
      equals(outputs('RoleAppelant'), 3)),
  and(equals(outputs('P_action'), 'Annulation'),
      or(and(lessOrEquals(outputs('Statut'), 2),
             equals(outputs('P_appelant'), outputs('Demande')?['body']?['new_demandeur'])),
         and(equals(outputs('Statut'), 3), equals(outputs('RoleAppelant'), 3))))
)
```

Branche **non** — un seul message, choisi dans cet ordre :

```text
if(not(outputs('TransitionOk')),
   concat('Action ', outputs('P_action'), ' impossible : la demande est à l''état ',
          outputs('Demande')?['body']?['new_statut@OData.Community.Display.V1.FormattedValue'], '.'),
   if(not(outputs('Autorise')),
      'Vous n''êtes pas le valideur désigné de cette demande.',
      'Un motif est obligatoire pour refuser.'))
```

Branche **oui**. Même règle que dans `FLX-01` : les colonnes de choix
(`Statut`, `Decision`) attendent la valeur entière ; on la choisit dans la liste
déroulante de l'action ou on bascule la case en expression.

| # | Action | Réglage |
|---|---|---|
| 13 | Composer `NouveauStatut` | `if(equals(outputs('P_action'), 'ValidationN1'), 3, if(equals(outputs('P_action'), 'ValidationRH'), 4, if(startsWith(outputs('P_action'), 'Refus'), 5, 6)))` |
| 14 | **Mettre à jour une ligne** `DemandeConge` | `Statut` = `outputs('NouveauStatut')`, `Commentaire` = `outputs('P_commentaire')` |
| 15 | **Lister des lignes** `Soldes` | `new_employe eq '<demandeur>' and new_annee eq <année de DateDebut>` |
| 16 | Composer `DeltaAttente` | `if(or(equals(outputs('P_action'), 'ValidationRH'), startsWith(outputs('P_action'), 'Refus')), neg(outputs('Demande')?['body']?['new_nbjours']), if(and(equals(outputs('P_action'), 'Annulation'), equals(outputs('Statut'), 2)), neg(outputs('Demande')?['body']?['new_nbjours']), 0))` |
| 17 | Composer `DeltaPris` | `if(equals(outputs('P_action'), 'ValidationRH'), outputs('Demande')?['body']?['new_nbjours'], 0)` |
| 18 | **Mettre à jour une ligne** `SoldeConge` | `JoursEnAttente` = `add(first(outputs('Soldes')?['body/value'])?['new_joursenattente'], outputs('DeltaAttente'))`, `JoursPris` = `add(first(outputs('Soldes')?['body/value'])?['new_jourpris'], outputs('DeltaPris'))` |
| 19 | **Ajouter une ligne** `HistoriqueValidation` | `Etape` = `if(equals(outputs('P_action'), 'ValidationN1'), 1, if(equals(outputs('P_action'), 'ValidationRH'), 2, if(equals(outputs('P_action'), 'Annulation'), 0, 1)))`, `Decision` = `if(startsWith(outputs('P_action'), 'Refus'), Refusee, if(equals(outputs('P_action'), 'Annulation'), Annulee, Validee))`, `Decideur` = `outputs('P_appelant')` |
| 20 | **Répondre à Power Apps ou au flux** | `succes` = true, `message` = `concat('Décision enregistrée : ', outputs('P_action'))`, `demande` = sortie de l'étape 14 |

> **Garde-fou.** Avant l'étape 18, ajouter une condition
> `greaterOrEquals(first(outputs('Soldes')?['body/value'])?['new_joursenattente'], neg(outputs('DeltaAttente')))`.
> Si elle est fausse, la demande et le solde ont divergé : ne pas écrire, et
> renvoyer « Solde incohérent, prévenez les RH. » Mieux vaut un refus qu'un
> solde négatif.

### D.1 Contrôle de sortie de porte

| Cas | Attendu |
|---|---|
| Sophie valide la demande de Jean | `ValideeN1`, historique étape 1 |
| Nadia (RH) valide | `ValideeRH`, `JoursPris` 10 → 14, `JoursEnAttente` 4 → 0 |
| Nadia tente de valider une demande encore `Soumise` | refus « Action impossible… » |
| Jean annule une demande `Brouillon` | `Annulee`, solde inchangé |
| Sophie refuse sans commentaire | refus, commentaire obligatoire |

---

## Porte E — Recette express et répétition

Sept vérifications, dans cet ordre, chronomètre en main. Si l'une casse, on
répare **avant** de répéter la suivante.

1. Accueil en tant que Jean : solde 20, aucune demande.
2. Jean dépose 21 → 25 décembre : « Demande soumise », solde 16.
3. Sophie : la demande apparaît au niveau 1 ; valider.
4. Nadia : la demande apparaît au niveau 2 ; valider.
5. Jean : la demande est « Validée RH », l'historique montre les deux étapes.
6. Leila dépose 21 → 25 : refus RG-02 avec les deux nombres.
7. Fatima dépose 21 → 23 : refus RG-05 avec le jour et le taux.

## Porte F — Après la démonstration

Dans cet ordre, chacun indépendant :

1. **`scrMesDemandes`** — historique, détail, annulation (spec 03).
2. **`scrSoldes`** — vue RH, ajustement avec motif (spec 05).
3. **`FLX-03 Relance`** — récurrence quotidienne, `NbRelances`, escalade.
4. **`FLX-04 Synchronisation`** — réconciliation des `JoursEnAttente`.
5. **Cloisonnement** — rôles Dataverse, équipes, scénarios T-28 à T-31.
6. **AL** — compilation si un environnement Business Central devient disponible.
7. **Rapport, support, vidéo**.

---

## Script de démonstration (8 minutes)

| Temps | Action | Ce qu'on dit |
|---|---|---|
| 0:00 | Ouvrir l'app sur l'accueil de Jean | « Une seule application, trois rôles, un seul modèle de données. » |
| 0:40 | Montrer le sélecteur **MODE DÉMONSTRATION** | « Les comptes du jeu de données sont fictifs : ce sélecteur change l'identité présentée, jamais les droits. La vérification reste côté serveur. » |
| 1:00 | Jean dépose 21 → 25 décembre | « Quatre jours, pas cinq : Noël est férié. L'aperçu et le flux font le même calcul. » |
| 2:00 | Passer à Leila, déposer les mêmes dates | « Refus : deux jours de solde seulement. Le message donne les deux nombres. » |
| 2:40 | Passer à Fatima, déposer 21 → 23 | « Refus : deux absents sur trois en Comptabilité, 33 % pour un minimum de 50 %. » |
| 3:20 | Passer à Sophie | « Le niveau 1 ne voit que les demandes qui lui sont adressées nominativement — c'est ce qui fait fonctionner la suppléance. » |
| 4:00 | Valider | « Le statut passe à Validée N1, l'historique est écrit. » |
| 4:30 | Passer à Nadia | « Le niveau 2 ne voit rien avant le niveau 1 : le circuit ne peut pas être court-circuité. » |
| 5:00 | Valider | « Les jours quittent l'attente et passent en pris : 14 pris, solde 16. » |
| 5:40 | Revenir à Jean | « L'employé voit sa demande validée et l'historique complet. » |
| 6:20 | Ouvrir le run history de `FLX-01` | « Chaque refus est motivé par une règle nommée, pas par un message générique. » |
| 7:00 | Ouvrir le modèle Dataverse | « Sept tables, des choix contraints, un journal en ajout seul. » |
| 7:40 | Conclure | « Le processus est complet ; restent le cloisonnement fin, les relances planifiées et le mode Business Central. » |

## Ce qui n'est pas démontré, et pourquoi

À dire soi-même avant qu'on ne le demande :

- **Cloisonnement par rôle Dataverse (T-28 à T-31).** Il exige plusieurs
  comptes réels et des équipes configurées. Le modèle et les scénarios sont
  écrits ; la démonstration utilise un mode explicite à la place.
- **Relances et synchronisation planifiées (FLX-03, FLX-04).** Spécifiées et
  testables, construites après le chemin critique.
- **Extension AL.** Écrite, jamais compilée : aucun environnement Business
  Central n'est accessible depuis ce tenant (voir ADR-001). Elle est présentée
  comme le mode cible, pas comme du code exécuté.
- **Notifications par courriel.** Les comptes fictifs n'ont pas de boîte ; les
  notifications sont écrites dans le journal d'exécution, et une seule action
  est à réactiver le jour où une boîte existe.

Ces quatre points sont des **choix**, pas des oublis. La différence se voit
dans la façon de les annoncer.
