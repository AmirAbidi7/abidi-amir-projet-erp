# 09 — Guide de construction et de démonstration

> English version: [`09-guide-de-construction.en.md`](09-guide-de-construction.en.md) (identical formulas, translated prose).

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
| **B** | Application : socle + 4 écrans (mes demandes inclus) | 100 min | naviguer, saisir, suivre, changer de rôle |
| **C** | `FLX-01 Soumission` | 40 min | soumettre, voir les refus des règles |
| **D** | `FLX-02 Circuit` | 30 min | valider N1 puis RH, voir le solde bouger |
| **E** | Recette express | 20 min | démontrer le processus complet |
| **F** | Reste du périmètre (F.1 à F.5) | ~3 h | historique, soldes, relances, synchronisation, cloisonnement |

**Règle d'or :** ne jamais s'arrêter au milieu d'une porte. Une porte finie vaut
mieux que deux portes à moitié. Si le temps manque, on s'arrête à la fin de D :
c'est déjà le processus complet, trois rôles et cinq règles sur sept.

---

## Porte A — Dataverse

### A.1 Vérifier l'environnement et le préfixe

1. Ouvrir <https://make.powerapps.com>, sélectionner l'environnement qui
   contient déjà `DemandeConge`.
2. **Tables** → ouvrir `DemandeConge` → **Paramètres** : relever le **nom**
   logique (par exemple `crdd2_demandeconge`). Le préfixe (`crdd2_`) est utilisé
   dans les filtres OData des flux. S'il diffère, remplacer partout.

### A.2 Les quatre tables à créer

Procédure détaillée : [`07-creation-des-tables.md`](07-creation-des-tables.md).
Noms exacts — le **pluriel** est le nom utilisé dans Power Fx :

| Table (affichage) | Nom | Pluriel | Colonne principale |
|---|---|---|---|
| Employé | `Employe` | `Employes` | `Email` (texte) |
| Jour férié | `JourFerie` | `JourFeries` | `Libelle` (texte) |
| Utilisateur | `Utilisateur` | `Utilisateurs` | `Email` (texte) |
| Historique validation | `HistoriqueValidation` | `HistoriqueValidations` | `Nom` (laisser) |

Colonnes, dans l'ordre :

- `Employe` : `Matricule`, `Nom`, `Prenom`, `Service`, `ManagerEmail`,
  `SuppleantEmail` (facultatif), `DateEntree` (date), `Actif` (oui/non, défaut oui ; dans ce tenant : choix `TRUE`=1/`FALSE`=2 — les filtres OData utilisent `crdd2_actif eq 1`).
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
en base divergent. Leur nom logique est `crdd2_demidebut` et `crdd2_demifin` — c'est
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
4. Renommer les quatre écrans : `scrAccueil`, `scrNouvelleDemande`,
   `scrValidation`, `scrMesDemandes` (clic droit → Renommer). Les renommer
   avant d'écrire les `Navigate(...)` évite les erreurs de nom en cascade.

### B.2 `App.OnStart`

```powerapps
ClearCollect(colFeries, JourFeries);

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

Set(varEmailSimule, "");
Set(varAnneeCourante, Year(Today()))
```

### B.3 Le bouton d'identité

Sur `scrAccueil`, insérer un **Bouton**, le renommer `btnInit`, le placer en
haut à gauche, largeur et hauteur **1**, `Visible` = true, `Fill` transparent.

```powerapps
// btnInit.OnSelect — the single initialization block.
// Called by: scrAccueil.OnVisible (Select(btnInit)), drpModeDemo.OnChange,
// btnQuitterDemo.OnSelect — inline init block (no Select chain)
ClearCollect(colFeries, JourFeries);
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
Set(varEmailSimule, If(IsBlank(varEmailSimule), "", varEmailSimule));
Set(varAnneeCourante, Year(Today()));

Set(varEmailActif, If(varEmailSimule = "", User().Email, varEmailSimule));

Set(varUsrCourant, LookUp(Utilisateurs, Email = varEmailActif));
Set(varEmpCourant, LookUp(Employes, Email = varEmailActif));
Set(varSoldeCourant,
    LookUp(SoldeConges, Employe = varEmailActif && Annee = varAnneeCourante));
Set(varSoldeDisponible,
    If(IsBlank(varSoldeCourant), 0,
       varSoldeCourant.JoursAcquis
       - varSoldeCourant.JoursPris
       - varSoldeCourant.JoursEnAttente));

Set(varRole, If(IsBlank(varUsrCourant), "Inconnu", varUsrCourant.Role));
Set(varEstRH, varRole = "RH");
Set(varEstManager, varRole = "Manager" || varEstRH);

// Defaults also used by scrValidation / scrMesDemandes (their OnVisible
// is not reliable in this Studio either — initialize here, once)
Set(locEnCours, false);
Set(locFiltreStatut, "Toutes");
Set(varDetailVisible, false)
```

**Init trigger: `OnVisible`.** Set `scrAccueil.OnVisible` to `Select(btnInit)`.

> **Why nothing ran in Studio preview (documented behavior, not your app):**
> - `App.OnStart` does **not** auto-run in Studio Preview — it runs at real
>   launch (published app / web player), or manually via **App … → Run
>   OnStart** in the Tree view.
> - The **first screen's `OnVisible` does not fire on Play in Studio** (the
>   screen is already visible in the designer). Navigate to another screen
>   and back to trigger it. In the published app it fires at load.
> - The **non-blocking OnStart** rule (on by default) lets the first screen
>   render before `OnStart` finishes: turn it **off** in Settings so the
>   app waits for initialization.
>
> Practical test loop in Studio: **App … → Run OnStart**, then navigate
> away and back. Final validation always in the published app.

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
| `lblDemandeType` (dans la galerie) | Étiquette | Text | `ThisItem.TypeConge` |
| `lblDemandeDates` | Étiquette | Text | `Text(ThisItem.DateDebut, "dd/mm/yyyy") & " → " & Text(ThisItem.DateFin, "dd/mm/yyyy") & " · " & Text(ThisItem.NbJours, "0.0") & " j"` |
| `lblDemandeStatut` | Étiquette | Text | `Switch(ThisItem.Statut, "Brouillon", "Brouillon", "Soumise", "En attente du manager", "ValideeN1", "En attente des RH", ThisItem.Statut)` |

```powerapps
// galDemandesEnCours.Items
Sort(
    Filter(
        DemandeConges,
        Demandeur = varEmailActif
        && Statut in ["Brouillon", "Soumise", "ValideeN1"]
    ),
    DateDebut,
    SortOrder.Ascending
)
```

**Le mode démonstration** — un bandeau et un sélecteur, en haut de l'écran :

| Contrôle | Type | Propriété | Valeur |
|---|---|---|---|
| `conModeDemo` | Conteneur horizontal | Visible | `varEmailSimule <> ""` |
| | | Fill | `ColorValue("#FFF4CE")` |
| `lblModeDemo` | Étiquette | Text | `"MODE DÉMONSTRATION — vous agissez en tant que " & varEmpCourant.Prenom & " " & varEmpCourant.Nom & " · " & varRole` |
| `drpModeDemo` | Liste déroulante | Items | `colComptesDemo` |
| | | Default | `LookUp(colComptesDemo, Email = varEmailSimule)` |
| | | ItemDisplayText (modern dropdowns) | `ThisItem.Libelle` — required: the modern control defaults to `ThisItem.Value1`, which named collection columns don't have, rendering blank entries |
| | | OnChange | `Set(varEmailSimule, Self.Selected.Email)` + full init block (§B.3) inlined — do NOT use Select(btnInit) here (verified unreliable in this tenant) |
| `btnQuitterDemo` | Bouton | Text | `"Revenir à mon compte"` |
| | | OnSelect | `Set(varEmailSimule, "")` + full init block (§B.3) inlined |

> Le bandeau reste affiché en permanence quand le mode est actif : c'est ce qui
> rend la concession honnête. Un jury accepte un mode démonstration étiqueté ;
> il n'accepte pas une identité falsifiée en silence.

### B.5 `scrNouvelleDemande`

| Contrôle | Type | Propriété | Valeur |
|---|---|---|---|
| `btnRetourDemande` | Icône/Bouton | OnSelect | `Back()` |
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
                        Sequence(DateDiff(deb, fin) + 1),
                        DateAdd(deb, Value - 1)
                    ),
                    Weekday(Value) >= 2 && Weekday(Value) <= 6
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
| `btnRetourValidation` | Bouton | OnSelect | `Back()` |
| `lblTitreValidation` | Étiquette | Text | `"À valider"` |
| `galFile` | Galerie verticale | Items | voir ci-dessous |
| `lblDemandeur` | Étiquette | Text | `ThisItem.Demandeur` |
| `lblPeriode` | Étiquette | Text | `Text(ThisItem.DateDebut, "dd/mm/yyyy") & " → " & Text(ThisItem.DateFin, "dd/mm/yyyy") & " · " & Text(ThisItem.NbJours, "0.0") & " j"` |
| `lblNiveau` | Étiquette | Text | `If(ThisItem.Statut = "Soumise", "Niveau 1 · Manager", "Niveau 2 · RH")` |
| `lblContexteSolde` | Étiquette | Text | spécification §3 |
| `txtCommentaire` | Zone de texte | Mode | Multiligne |
| `btnValider` | Bouton | DisplayMode | `If(IsBlank(galFile.Selected.DemandeCongeId) || locEnCours, DisplayMode.Disabled, DisplayMode.Edit)` |
| `btnRefuser` | Bouton | DisplayMode | idem |

```powerapps
// galFile.Items
Sort(
    Switch(
        true,
        varEstRH,
            Filter(
                DemandeConges,
                Statut = "ValideeN1"
                || (Statut = "Soumise" && ValideurN1 = "RH")
            ),
        varEstManager,
            Filter(
                DemandeConges,
                Statut = "Soumise" && ValideurN1 = varEmailActif
            ),
        Filter(DemandeConges, false)
    ),
    DateDebut,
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

### B.6bis Mise en page — où placer les contrôles

Positions indicatives (canvas tablette 1366 × 768) : l'exactitude visuelle
n'est pas notée, mais suivre ces coordonnées évite les écrans illisibles en
démonstration. Propriétés : `X`, `Y`, `Width`, `Height` dans le volet
Propriétés.

**`scrAccueil`**

| Contrôle | X | Y | L | H |
|---|---|---|---|---|
| `btnInit` | 0 | 0 | 1 | 1 |
| `lblTitre` | 40 | 16 | 600 | 48 |
| `lblUtilisateur` | 860 | 12 | 460 | 32 (aligné à droite) |
| `lblRole` | 1180 | 50 | 140 | 28 (aligné à droite) |
| `conModeDemo` (conteneur horizontal, fond `#FFF4CE`) | 40 | 88 | 1286 | 60 |
| └ `lblModeDemo` (dans le conteneur) | | | |
| rectangle fond solde (`Fill #F3F2F1`) | 40 | 168 | 620 | 180 |
| `lblSoldeLibelle` | 64 | 184 | 400 | 28 |
| `lblSoldeValeur` | 64 | 214 | 400 | 64 (Size 40, Bold) |
| `lblSoldeDetail` | 64 | 290 | 560 | 40 |
| `btnNouvelleDemande` | 700 | 168 | 300 | 56 |
| `btnMesDemandes` | 1026 | 168 | 300 | 56 |
| `btnValidation` | 700 | 240 | 300 | 56 |
| `btnSoldes` | 1026 | 240 | 300 | 56 |
| `drpModeDemo` (toujours visible, sous la bannière) | 640 | 160 | 420 | 48 |
| `btnQuitterDemo` (visible si simulation) | 1080 | 160 | 240 | 48 |
| `drpModeDemo` (always visible, below the banner) | 640 | 160 | 420 | 48 |
| `btnQuitterDemo` (visible when simulating) | 1080 | 160 | 240 | 48 |
| `galDemandesEnCours` | 40 | 376 | 1286 | 360 |
| └ `lblDemandeType` (modèle) | 24 | 12 | 260 | 32 |
| └ `lblDemandeDates` (modèle) | 300 | 12 | 560 | 32 |
| └ `lblDemandeStatut` (modèle) | 880 | 12 | 380 | 32 |

**`scrNouvelleDemande`** — colonne gauche (saisie) `X=80, L=640` :
`btnRetourDemande` (40, 20, 140, 44) ; `lblTitreDemande` (200, 20, 600, 48) ;
libellé type (80, 108, 640, 28) ; `drpTypeConge` (80, 140, 640, 48) ;
libellé début (80, 206, 640, 28) ; `dpDateDebut` (80, 238, 640, 48) ;
`chkDemiDebut` (80, 292, 640, 36) ; libellé fin (80, 342, 640, 28) ;
`dpDateFin` (80, 374, 640, 48) ; `chkDemiFin` (80, 428, 640, 36) ;
libellé motif (80, 478, 640, 28) ; `txtMotif` (80, 510, 640, 110).
Colonne droite `X=780, L=500` : libellé « Jours ouvrés » (780, 140, 500, 28) ;
`lblNbJours` (780, 172, 500, 56, Size 36 Bold) ; `lblSoldeProjete` (780, 238, 500, 40) ;
`attJustificatif` (780, 300, 500, 120) ; `lblErreur` (780, 440, 500, 90) ;
`btnSoumettre` (780, 620, 500, 64).

**`scrValidation`** — `btnRetourValidation` (40, 20, 140, 44) ; `lblTitreValidation` (200, 20, 600, 48) ;
`galFile` (40, 100, 700, 640), modèle de 112 de haut : `lblDemandeur` (24, 8, 652, 28, Bold),
`lblPeriode` (24, 40, 652, 28), `lblNiveau` (24, 72, 652, 28).
Panneau droit : rectangle fond (780, 100, 546, 420, `Fill #F3F2F1`) ;
`lblContexteSolde` (804, 124, 498, 96) ; libellé commentaire (804, 236, 498, 28) ;
`txtCommentaire` (804, 268, 498, 140) ; `btnValider` (780, 544, 266, 60) ;
`btnRefuser` (1060, 544, 266, 60) ; `lblCompteur` (804, 624, 498, 32).

**`scrMesDemandes`** — `btnRetourMesDemandes` (40, 20, 140, 44) ; `lblTitreMesDemandes` (200, 20, 600, 48) ;
`segStatut` radio vertical (40, 92, 240, 148) ; `galDemandes` (310, 92, 1016, 330),
modèle de 72 de haut : `lblType` (24, 8, 300, 28), `lblDates` (340, 8, 420, 28),
`lblNbJours` (780, 8, 120, 28), `lblStatut` (820, 40, 420, 28).
`conDetail` (310, 442, 1016, 290) : `lblDetailPeriode` (24, 12, 968, 28) ;
`lblDetailMotif` (24, 46, 968, 28) ; `lblDetailCommentaire` (24, 80, 968, 44) ;
`galHistorique` (24, 132, 680, 140) ; `btnAnnuler` (728, 132, 264, 56).

### B.6ter `scrMesDemandes` — 4e écran (requis, porte B)

Cet écran était rangé en porte F ; la répétition (porte E, vérification 5)
exige que Jean voie sa demande validée et son historique — il passe donc
dans la porte B. Construire après `scrValidation`, formules complètes dans
[`screens/03-mes-demandes.md`](../powerapps/screens/03-mes-demandes.md) ;
ici, l'essentiel à copier :

```powerapps
// scrMesDemandes.OnVisible
Set(locFiltreStatut, "Toutes");
Set(varDetailVisible, false)
// NE PAS vider locDemandeCourante ici : galDemandesEnCours.OnSelect la
// renseigne avant Navigate — elle serait effacée à l'arrivée.

// segStatut — Radio, Items : ["Toutes", "En cours", "Validées", "Refusées"]
// OnChange
Set(locFiltreStatut, segStatut.Selected.Value)

// galDemandes.OnSelect
Set(locDemandeCourante, ThisItem);
Set(varDetailVisible, true)
```

- `galDemandes.Items`, `galHistorique.Items`, `lblDetailCommentaire`,
  `btnAnnuler.Visible`/`OnSelect` : copier depuis la spécification 03
  (§2–§4), déjà corrigée (`varEmailActif`, appel `FLX-02` à 4 arguments).
- `conDetail.Visible = varDetailVisible`.
- Sur `scrAccueil`, câbler maintenant `btnMesDemandes.OnSelect` =
  `Navigate(scrMesDemandes, ScreenTransition.Fade)` et
  `galDemandesEnCours.OnSelect` = `Set(locDemandeCourante, ThisItem);
  Navigate(scrMesDemandes, ScreenTransition.Fade)` (l'écran existe enfin).

### B.7 Quatre noms à vérifier dans les suggestions

Les formules de ce dépôt écrivent `locDemande.DemandeCongeId`, `ValideurN1`,
`HistoriqueValidations`. Ces noms viennent du modèle ; le portail peut les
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
- [ ] Sur `scrMesDemandes`, la demande pré-chargée de Marc n'apparaît pas
      (autre demandeur) ; en identité Marc, elle s'affiche sous « Validées »
      avec son historique.

---

## Porte C — `FLX-01 Soumission`

Créer le flux : <https://make.powerautomate.com> → **Créer** → **Flux
instantané** → déclencheur **Power Apps (V2)** → une entrée **Texte**.
Nommer le flux `FLX-01 Soumission`.

Les noms logiques ci-dessous supposent le préfixe `crdd2_`. Vérifier une fois,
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
| 7 | Composer `Debut` / `Fin` | `outputs('Demande')?['body']?['crdd2_datedebut']` (idem `crdd2_datefin`) |
| 8 | Composer `DateMin` | `if(equals(outputs('Demande')?['body']?['crdd2_typeconge'], 2), formatDateTime(addDays(utcNow(), -5), 'yyyy-MM-dd'), formatDateTime(utcNow(), 'yyyy-MM-dd'))` |
| 9 | **Condition** `RG-07 date` | `less(formatDateTime(outputs('Debut'), 'yyyy-MM-dd'), outputs('DateMin'))` → oui : `varMessage` = message, `varRegle` = `RG-07` |
| 10 | **Condition** `RG-07 justificatif` | `and(equals(outputs('Demande')?['body']?['crdd2_typeconge'], 2), empty(outputs('Demande')?['body']?['crdd2_justificatif']))` → oui : idem |
| 11 | **Lister des lignes** `JourFerie` | sans filtre → `Feries` |
| 12 | **Sélectionner** `FeriesTexte` | de `Feries` → `formatDateTime(item()?['crdd2_date'], 'yyyy-MM-dd')` |
| 13 | Composer `Jours` | `range(0, add(div(sub(ticks(outputs('Fin')), ticks(outputs('Debut'))), 864000000000), 1))` |
| 14 | **Sélectionner** `JoursOuvres` | de `Jours` → `if(and(greaterOrEquals(dayOfWeek(addDays(outputs('Debut'), item())), 1), lessOrEquals(dayOfWeek(addDays(outputs('Debut'), item())), 5)), formatDateTime(addDays(outputs('Debut'), item()), 'yyyy-MM-dd'), null)` |
| 15 | **Filtrer un tableau** `JoursRetenus` | de `JoursOuvres` → `and(not(equals(item(), null)), not(contains(body('FeriesTexte'), item())))` |
| 16 | Composer `NbJours` | `max(0.5, sub(length(body('JoursRetenus')), add(if(equals(outputs('Demande')?['body']?['crdd2_demidebut'], true), 0.5, 0), if(equals(outputs('Demande')?['body']?['crdd2_demifin'], true), 0.5, 0))))` |
| 17 | **Condition** `RG-01 positif` | `lessOrEquals(outputs('NbJours'), 0)` → oui : `varMessage` = « La période ne contient aucun jour ouvré. », `varRegle` = `RG-01` |
| 18 | **Lister des lignes** `Actives` | filtre RG-03 ci-dessous, 100 lignes |
| 19 | **Condition** `RG-03 chevauchement` | `greater(length(outputs('Actives')?['body/value']), 0)` → oui : message citant `crdd2_datedebut` / `crdd2_datefin` du premier élément, `varRegle` = `RG-03` |
| 20 | **Lister des lignes** `Soldes` | `crdd2_employe eq '<demandeur>' and crdd2_annee eq <année>` → `Soldes` |
| 21 | Composer `Disponible` | `if(empty(outputs('Soldes')?['body/value']), 0, sub(sub(first(outputs('Soldes')?['body/value'])?['crdd2_joursacquis'], first(outputs('Soldes')?['body/value'])?['crdd2_jourpris']), first(outputs('Soldes')?['body/value'])?['crdd2_joursenattente']))` |
| 22 | **Condition** `RG-02` | `or(empty(outputs('Soldes')?['body/value']), greater(outputs('NbJours'), outputs('Disponible')))` → oui : message (deux variantes : aucun droit / insuffisant, avec `formatNumber(...)`), `varRegle` = `RG-02` |
| 23 | **Lister des lignes** `Parametres` | `crdd2_cle eq 'CouvertureMinPourcent'` |
| 24 | Composer `Seuil` | `first(outputs('Parametres')?['body/value'])?['crdd2_valeur']` |
| 25 | **Lister des lignes** `Effectif` | `crdd2_service eq '<service>' and crdd2_actif eq 1` → `Effectif` |
| 26 | Composer `EffectifNb` | `length(outputs('Effectif')?['body/value'])` |
| 27 | **Sélectionner** `EmailsService` | de `Effectif` → `concat('crdd2_demandeur eq ''', item()?['crdd2_email'], '''')` |
| 28 | Composer `ClauseEmails` | `concat('(', join(body('EmailsService'), ' or '), ')')` |
| 29 | **Appliquer à chacun** `Jours` | → conditions, lecture et test ci-dessous |

Dans la boucle, trois conditions imbriquées, puis la lecture et le test :

```text
Condition « message vide »      : empty(variables('varMessage'))
  Condition « jour ouvré »      : and(greaterOrEquals(dayOfWeek(addDays(outputs('Debut'), item())),1),
                                       lessOrEquals(dayOfWeek(addDays(outputs('Debut'), item())),5))
    Condition « pas férié »     : not(contains(body('FeriesTexte'),
                                       formatDateTime(addDays(outputs('Debut'), item()), 'yyyy-MM-dd')))
      Lister des lignes `Absents` : crdd2_statut eq 4
                                    and crdd2_datedebut le '<jour>'
                                    and crdd2_datefin ge '<jour>'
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
| 30 | **Lister des lignes** `AbsenceManager` | `crdd2_demandeur eq '<manager>' and crdd2_statut eq 4 and crdd2_datedebut le '<fin>' and crdd2_datefin ge '<debut>'` |
| 31 | Composer `Valideur` | `if(empty(outputs('EmployeCourant')?['crdd2_manageremail']), 'RH', if(greater(length(outputs('AbsenceManager')?['body/value']), 0), if(empty(outputs('EmployeCourant')?['crdd2_suppleantemail']), 'RH', outputs('EmployeCourant')?['crdd2_suppleantemail']), outputs('EmployeCourant')?['crdd2_manageremail']))` |
| 32 | Composer `ValideurFinal` | `if(equals(outputs('Valideur'), outputs('Demande')?['body']?['crdd2_demandeur']), 'RH', outputs('Valideur'))` |
| 33 | **Condition** `Aucune erreur` | `empty(variables('varMessage'))` |

Branche **oui** (l'ordre des écritures compte) :

> Sur une colonne de choix, le connecteur Dataverse attend la **valeur
> entière**. Le plus sûr : choisir l'option dans la liste déroulante de
> l'action (elle écrit l'entier), et non taper le libellé. Pour une valeur
> calculée, basculer la case en mode expression.

1. **Mettre à jour une ligne** `DemandeConge` : `Statut` = Soumise,
   `ValideurN1` = `outputs('ValideurFinal')`, `NbJours` = `outputs('NbJours')`.
2. **Mettre à jour une ligne** `SoldeConge` : `JoursEnAttente` =
   `add(first(outputs('Soldes')?['body/value'])?['crdd2_joursenattente'], outputs('NbJours'))`.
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
crdd2_email eq '<demandeur>'

// RG-03 — demandes actives qui chevauchent
crdd2_demandeur eq '<demandeur>'
and crdd2_demandecongeid ne <identifiant de la demande>
and (crdd2_statut eq 2 or crdd2_statut eq 3 or crdd2_statut eq 4)
and crdd2_datedebut le '<fin>'
and crdd2_datefin ge '<debut>'
```

Le nom de la clé primaire (`crdd2_demandecongeid`) se lit dans `DemandeConge` →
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
| 6 | Composer `Statut` | `outputs('Demande')?['body']?['crdd2_statut']` |
| 7 | Composer `TransitionOk` | voir ci-dessous |
| 8 | **Lister des lignes** `Utilisateur` | `crdd2_email eq '@{outputs('P_appelant')}'` → `Utilisateur` |
| 9 | Composer `RoleAppelant` | `if(empty(outputs('Utilisateur')?['body/value']), 0, first(outputs('Utilisateur')?['body/value'])?['crdd2_role'])` |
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
      or(equals(outputs('P_appelant'), outputs('Demande')?['body']?['crdd2_valideurn1']),
         and(equals(outputs('Demande')?['body']?['crdd2_valideurn1'], 'RH'),
             equals(outputs('RoleAppelant'), 3)))),
  and(or(equals(outputs('P_action'), 'ValidationRH'), equals(outputs('P_action'), 'RefusRH')),
      equals(outputs('RoleAppelant'), 3)),
  and(equals(outputs('P_action'), 'Annulation'),
      or(and(lessOrEquals(outputs('Statut'), 2),
             equals(outputs('P_appelant'), outputs('Demande')?['body']?['crdd2_demandeur'])),
         and(equals(outputs('Statut'), 3), equals(outputs('RoleAppelant'), 3))))
)
```

Branche **non** — un seul message, choisi dans cet ordre :

```text
if(not(outputs('TransitionOk')),
   concat('Action ', outputs('P_action'), ' impossible : la demande est à l''état ',
          outputs('Demande')?['body']?['crdd2_statut@OData.Community.Display.V1.FormattedValue'], '.'),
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
| 14 | **Mettre à jour une ligne** `DemandeConge` | `Statut` = `outputs('NouveauStatut')`, `Commentaire` = `outputs('P_commentaire')`. Si `FLX-03` est installé (porte F.3) : sur `ValidationN1`/`ValidationRH`, ajouter `NbRelances` = 0 et `DerniereRelance` = `utcNow()` — le délai de relance du nouveau niveau démarre à la décision |
| 15 | **Lister des lignes** `Soldes` | `crdd2_employe eq '<demandeur>' and crdd2_annee eq <année de DateDebut>` |
| 16 | Composer `DeltaAttente` | `if(or(equals(outputs('P_action'), 'ValidationRH'), startsWith(outputs('P_action'), 'Refus')), neg(outputs('Demande')?['body']?['crdd2_nbjours']), if(and(equals(outputs('P_action'), 'Annulation'), equals(outputs('Statut'), 2)), neg(outputs('Demande')?['body']?['crdd2_nbjours']), 0))` |
| 17 | Composer `DeltaPris` | `if(equals(outputs('P_action'), 'ValidationRH'), outputs('Demande')?['body']?['crdd2_nbjours'], 0)` |
| 18 | **Mettre à jour une ligne** `SoldeConge` | `JoursEnAttente` = `add(first(outputs('Soldes')?['body/value'])?['crdd2_joursenattente'], outputs('DeltaAttente'))`, `JoursPris` = `add(first(outputs('Soldes')?['body/value'])?['crdd2_jourpris'], outputs('DeltaPris'))` |
| 19 | **Ajouter une ligne** `HistoriqueValidation` | `Etape` = `if(equals(outputs('P_action'), 'ValidationN1'), 1, if(equals(outputs('P_action'), 'ValidationRH'), 2, if(equals(outputs('P_action'), 'Annulation'), 0, 1)))`, `Decision` = `if(startsWith(outputs('P_action'), 'Refus'), Refusee, if(equals(outputs('P_action'), 'Annulation'), Annulee, Validee))`, `Decideur` = `outputs('P_appelant')` |
| 20 | **Répondre à Power Apps ou au flux** | `succes` = true, `message` = `concat('Décision enregistrée : ', outputs('P_action'))`, `demande` = sortie de l'étape 14 |

> **Garde-fou.** Avant l'étape 18, ajouter une condition
> `greaterOrEquals(first(outputs('Soldes')?['body/value'])?['crdd2_joursenattente'], neg(outputs('DeltaAttente')))`.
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

Cinq chantiers indépendants, dans cet ordre. Chacun se construit et se teste
sans toucher aux précédents.

### F.1 `scrMesDemandes` — historique et annulation (~35 min)

> Construit dès la porte B (§B.6ter) pour la répétition ; cette section
> reste la référence détaillée si un point doit être revu après coup.

Insérer un écran vierge, le renommer `scrMesDemandes`. Sur `scrAccueil`,
vérifier le bouton `btnMesDemandes` (`Text` = « Mes demandes »,
`OnSelect` = `Navigate(scrMesDemandes, ScreenTransition.Fade)`) et seulement
maintenant — l'écran existe — câbler `galDemandesEnCours.OnSelect`
(`Set(locDemandeCourante, ThisItem); Navigate(scrMesDemandes, ScreenTransition.Fade)`) :
avant création de l'écran, cette formule serait une erreur rouge permanente.

| Contrôle | Type | Propriété | Valeur |
|---|---|---|---|
| `btnRetourMesDemandes` | Bouton | OnSelect | `Back()` |
| `segStatut` | **Radio** | Items | `["Toutes", "En cours", "Validées", "Refusées"]` |
| | | Default | `"Toutes"` |
| | | OnChange | `Set(locFiltreStatut, segStatut.Selected.Value)` |
| `galDemandes` | Galerie verticale | Items | formule ci-dessous |
| `lblType` (galerie) | Étiquette | Text | `ThisItem.TypeConge` |
| `lblDates` | Étiquette | Text | `Text(ThisItem.DateDebut, "dd/mm/yyyy") & " → " & Text(ThisItem.DateFin, "dd/mm/yyyy")` |
| `lblNbJours` | Étiquette | Text | `Text(ThisItem.NbJours, "0.0") & " j"` |
| `lblStatut` | Étiquette | Text | `ThisItem.Statut` |
| `conDetail` | Conteneur vertical | Visible | `varDetailVisible` |
| `lblDetailMotif` | Étiquette | Text | `locDemandeCourante.Motif` |
| `lblDetailPeriode` | Étiquette | Text | mêmes dates que `lblDates`, sur `locDemandeCourante` |
| `lblDetailCommentaire` | Étiquette | Text | spécification §3 |
| `galHistorique` | Galerie verticale | Items | spécification §3 |
| `lblHistDecision` (galerie) | Étiquette | Text | `ThisItem.Decision & " · " & Text(ThisItem.DateDecision, "dd/mm/yyyy hh:mm")` |
| `btnAnnuler` | Bouton | Visible | `!IsBlank(locDemandeCourante) && locDemandeCourante.Statut in ["Brouillon", "Soumise"]` |
| | | OnSelect | spécification §4 |

```powerapps
// galDemandes.Items
Sort(
    Filter(
        DemandeConges,
        Demandeur = varEmailActif
        && (
            locFiltreStatut = "Toutes"
            || (locFiltreStatut = "En cours"
                && Statut in ["Brouillon", "Soumise", "ValideeN1"])
            || (locFiltreStatut = "Validées" && Statut = "ValideeRH")
            || (locFiltreStatut = "Refusées"
                && Statut in ["Refusee", "Annulee"])
        )
    ),
    DateDebut,
    SortOrder.Descending
)

// galDemandes.OnSelect
Set(locDemandeCourante, ThisItem);
Set(varDetailVisible, true)

// scrMesDemandes.OnVisible
Set(locFiltreStatut, "Toutes");
Set(varDetailVisible, false)
```

> **Piège.** Ne **pas** remettre `locDemandeCourante` à vide dans `OnVisible` :
> `galDemandesEnCours.OnSelect` la renseigne **avant** `Navigate`, donc avant
> le `OnVisible` de `scrMesDemandes` — le détail serait effacé à l'arrivée.
> On réinitialise le filtre et la visibilité, jamais la sélection.

**Contrôle de sortie.** Jean : sa demande validée apparaît sous « Validées »,
l'historique montre les trois lignes (Soumise, Validation N1, Validation RH).
Créer une demande, l'annuler depuis cet écran : statut Annulée, et le solde
de Jean regagne les jours réservés.

### F.2 `scrSoldes` — vue RH et ajustement (~40 min)

Insérer un écran vierge `scrSoldes`. Sur `scrAccueil`, `btnSoldes.OnSelect` =
`Navigate(scrSoldes, ScreenTransition.Fade)` (sa `Visible` vaut déjà
`varEstRH`, porte B). Ajouter au `App.OnStart` existant :

```powerapps
ClearCollect(colAnnees, { Value: 2025 }, { Value: 2026 }, { Value: 2027 })
```

| Contrôle | Type | Propriété | Valeur |
|---|---|---|---|
| `btnRetourSoldes` | Bouton | OnSelect | `Back()` |
| `lblTitreSoldes` | Étiquette | Text | `"Soldes — exercice " & drpAnnee.Selected.Value` |
| `drpAnnee` | Liste déroulante | Items | `colAnnees` |
| | | Default | `LookUp(colAnnees, Value = varAnneeCourante)` |
| `drpService` | Liste déroulante | Items | `ForAll(Distinct(Employes, Service), { Value: Result })` |
| `txtRecherche` | Zone de texte | | |
| `galSoldes` | Galerie verticale | Items | projection, spécification §3 |
| `lblEmploye` | Étiquette | Text | `ThisItem.NomComplet` |
| `lblServiceEmploye` | Étiquette | Text | `ThisItem.Service` |
| `lblAcquis` / `lblPris` / `lblEnAttente` / `lblDisponible` | Étiquettes | Text | `Text(ThisItem.Acquis, "0.0")` etc. ; disponible : spécification §3 |
| `barDisponible` | Rectangle | Width | spécification §3 |
| `conAjustement` | Conteneur vertical | Visible | `!IsBlank(galSoldes.Selected.Email)` |
| `lblAjustEmploye` | Étiquette | Text | `galSoldes.Selected.NomComplet` |
| `numNouveauxDroits` | **Number (moderne)** | Default | `galSoldes.Selected.Acquis` |
| `lblEcart` | Étiquette | Text / Color | spécification §4 |
| `txtMotifAjustement` | Zone de texte | Mode | Multiligne |
| `btnEnregistrerAjustement` | Bouton | DisplayMode / OnSelect | spécification §4 |

`numNouveauxDroits` doit être le contrôle **Number moderne** (Insérer →
Contrôles modernes) : sa propriété `Value` est numérique. Avec un `TextInput`
classique, `Value` est du texte et toutes les comparaisons de la
spécification §4 échouent silencieusement.

```powerapps
// scrSoldes.OnVisible — garde de rôle (2ᵉ barrière, après le bouton masqué)
If(
    !varEstRH,
    Notify("Cet écran est réservé aux ressources humaines.", NotificationType.Error);
    Back()
);

// galSoldes.OnSelect
Reset(txtMotifAjustement);
Reset(numNouveauxDroits)
```

**Contrôle de sortie.** Nadia : 9 lignes pour 2026, Leila affichée à 2 jours
(orange). Ajuster Jean 30 → 28 : écart −2,0, enregistré avec motif. Tenter
15 alors que Jean a 14 pris + 0 attente après la démo : le bouton reste
désactivé (garde `pris + attente`) — c'est le comportement attendu, pas un bug.

### F.3 `FLX-03 Relance et escalade` (~45 min)

Prérequis : appliquer d'abord la retouche de l'étape 14 de `FLX-02`
(`NbRelances` = 0 et `DerniereRelance` = `utcNow()` sur une validation).
Créer un flux **Planifié** (récurrence, tous les jours à 08:00), le nommer
`FLX-03 Relance et escalade`. Spécification :
[`../powerautomate/specs/FLX-03-relance.md`](../powerautomate/specs/FLX-03-relance.md).

| # | Action | Réglage |
|---|---|---|
| 1 | **Lister des lignes** `Parametre` | `crdd2_cle eq 'DelaiRelanceHeures'` → `ParamDelai` |
| 2 | **Composer** `Delai` | `int(coalesce(first(outputs('ParamDelai')?['body/value'])?['crdd2_valeur'], 48))` |
| 3 | **Lister des lignes** `Parametre` | `crdd2_cle eq 'NbRelancesMax'` → `ParamMax` |
| 4 | **Composer** `NbMax` | `int(coalesce(first(outputs('ParamMax')?['body/value'])?['crdd2_valeur'], 2))` |
| 5 | **Lister des lignes** `DemandeConge` | `crdd2_statut eq 2 or crdd2_statut eq 3`, max 500 → `EnAttente` |
| 6 | Initialiser `varRelances` / `varEscalades` / `varIgnorees` | entiers, 0 |

Dans **Appliquer à chacun** `EnAttente` :

| # | Action | Réglage |
|---|---|---|
| 7 | **Obtenir une ligne par ID** `DemandeConge` | ID = `item()?['crdd2_demandecongeid']` (nom à vérifier, §B.7) → `DemandeRelue` |
| 8 | **Composer** `Reference` | `coalesce(outputs('DemandeRelue')?['body']?['crdd2_derniererelance'], outputs('DemandeRelue')?['body']?['createdon'])` |
| 9 | **Composer** `Anciennete` | `div(sub(ticks(utcNow()), ticks(outputs('Reference'))), 36000000000)` |
| 10 | **Composer** `NbRel` | `int(coalesce(outputs('DemandeRelue')?['body']?['crdd2_nbrelances'], 0))` |
| 11 | **Composer** `ValideurCourant` | `if(equals(outputs('DemandeRelue')?['body']?['crdd2_statut'], 2), outputs('DemandeRelue')?['body']?['crdd2_valideurn1'], 'RH')` |
| 12 | **Condition** `DelaiDepasse` | `greaterOrEquals(outputs('Anciennete'), outputs('Delai'))` |

Branche **oui** → **Condition** `EncoreDesRelances` :
`less(outputs('NbRel'), outputs('NbMax'))`.

- **Oui (relance)** :
  1. **Mettre à jour une ligne** `DemandeConge` (ID de l'étape 7) :
     `NbRelances` = `add(outputs('NbRel'), 1)`, `DerniereRelance` = `utcNow()`.
  2. **Ajouter une ligne** `HistoriqueValidation` : demande = ID de l'étape 7,
     `Etape` = `if(equals(outputs('DemandeRelue')?['body']?['crdd2_statut'], 2), 1, 2)`,
     `Decideur` = `outputs('ValideurCourant')`, `Decision` = Relance (4),
     `DateDecision` = `utcNow()`,
     `Commentaire` = `concat('Relance ', add(outputs('NbRel'), 1), '/', outputs('NbMax'))`.
  3. **Incrémenter une variable** `varRelances` (+1).
  4. *Courriel : action désactivée en démonstration (pas de boîte `@demo.local`).
     La relance est tracée par l'étape 2 ; réactiver l'envoi le jour où les
     comptes en ont une.*
- **Non (escalade)** :
  1. **Ajouter une ligne** `HistoriqueValidation` : mêmes champs, `Commentaire` =
     `concat('Escalade RH après ', outputs('NbMax'), ' relance(s) sans décision. Valideur : ', outputs('ValideurCourant'))`.
  2. **Incrémenter une variable** `varEscalades`.

Branche **non** de `DelaiDepasse` : **Incrémenter une variable** `varIgnorees`.

Après la boucle :

| # | Action | Réglage |
|---|---|---|
| 13 | **Composer** `CompteRendu` | `concat('Relances : ', variables('varRelances'), ' · Escalades : ', variables('varEscalades'), ' · Ignorées : ', variables('varIgnorees'), ' · délai ', outputs('Delai'), ' h · max ', outputs('NbMax'))` |

**Contrôle de sortie (démo du flux).** Passer `DelaiRelanceHeures` à `0` dans
`Parametre`, exécuter le flux manuellement (*Exécuter*), relire la demande
Soumise de Jean : `NbRelances` = 1, une ligne Relance dans l'historique.
Exécuter encore : 2. Une troisième fois : escalade, aucune relance de plus.
Remettre le délai à 48. C'est exactement la manipulation prévue par la
spécification (§5) — trois exécutions manuelles tiennent lieu de six jours.

### F.4 `FLX-04 Synchronisation des soldes` (~35 min)

Flux **Planifié** (tous les jours à 06:00), nom `FLX-04 Synchronisation`.
Spécification : [`../powerautomate/specs/FLX-04-synchronisation.md`](../powerautomate/specs/FLX-04-synchronisation.md).
Mission 1 (droits depuis Business Central) : en démonstration, la source lue
est Dataverse elle-même — l'action HTTP vers `/api/erpigl5/conges/v1.0/droits`
n'est branchée que le jour où un environnement BC existe (voir §7 de la spec).
La mission 2 (réparation du réservé) tourne réellement.

| # | Action | Réglage |
|---|---|---|
| 1 | **Composer** `AnneeCourante` | `int(formatDateTime(utcNow(), 'yyyy'))` |
| 2 | **Lister des lignes** `SoldeConge` | `crdd2_annee eq @{outputs('AnneeCourante')}` → `Soldes` |
| 3 | Initialiser `varCorrigees` / `varOK` / `varSomme` | entiers 0 ; `varSomme` flottant 0.0 |

Dans **Appliquer à chacun** `Soldes` :

| # | Action | Réglage |
|---|---|---|
| 4 | **Composer** `SoldeId` / `SoldeEmploye` / `SoldeAnnee` / `Constate` | `item()?['crdd2_soldecongeid']` (nom à vérifier) / `item()?['crdd2_employe']` / `item()?['crdd2_annee']` / `item()?['crdd2_joursenattente']` |
| 5 | **Définir une variable** `varSomme` | 0 (remise à zéro à chaque solde) |
| 6 | **Lister des lignes** `DemandeConge` | `crdd2_demandeur eq '<SoldeEmploye>' and (crdd2_statut eq 2 or crdd2_statut eq 3)` → `Actives` |
| 7 | **Filtrer un tableau** `AnneeOk` | de `Actives` → `equals(int(left(formatDateTime(item()?['crdd2_datedebut'], 'yyyy-MM-dd'), 4)), outputs('SoldeAnnee'))` |
| 8 | **Appliquer à chacun** `AnneeOk` | **Incrémenter une variable** `varSomme` par `item()?['crdd2_nbjours']` |
| 9 | **Condition** `Ecart` | `not(equals(outputs('Constate'), variables('varSomme')))` |

Étape 7 : l'année de rattachement est celle de `DateDebut` (une demande posée
en décembre pour janvier compte sur l'exercice suivant) — voir spec §5, y
compris le piège des parenthèses dans le filtre de l'étape 6.

Branche **oui** :
1. **Mettre à jour une ligne** `SoldeConge` (ID = `outputs('SoldeId')`) :
   `JoursEnAttente` = `variables('varSomme')`.
2. **Incrémenter une variable** `varCorrigees`.
3. **Composer** `EcartJournal` =
   `concat('ECART ', outputs('SoldeEmploye'), ' ', outputs('SoldeAnnee'), ' attendu ', variables('varSomme'), ' constaté ', outputs('Constate'), ' (corrigé)')`.

Branche **non** : **Incrémenter une variable** `varOK`.

Après la boucle : **Composer** `CompteRendu` =
`concat('Corrigées : ', variables('varCorrigees'), ' · Conforme : ', variables('varOK'))`.

**Contrôle de sortie (T-27).** Modifier à la main `JoursEnAttente` de Jean
(valeur 99) dans Dataverse, exécuter le flux manuellement : la valeur est
rétablie à la somme réelle des demandes en cours, `varCorrigees` = 1. Exécuter
une seconde fois : 0 correction. Le flux est idempotent par construction
(spec §8).

### F.5 Cloisonnement par rôles Dataverse (~30 min, administrateur requis)

À faire **après** la démonstration : il exige un administrateur de
l'environnement et des comptes réels — les comptes `@demo.local` ne peuvent
pas porter de rôle de sécurité.

1. Centre d'administration Power Platform → l'environnement → **Paramètres** →
   **Sécurité** → **Rôles de sécurité** → *Nouveau*.
2. Trois rôles, privilèges de **table** (le niveau organisation / unité /
   utilisateur se règle par privilège) :

| Rôle Dataverse | DemandeConge | SoldeConge | HistoriqueValidation | Employe / Parametre / JourFerie |
|---|---|---|---|---|
| Congés — Employé | Créer, Lire (propriétaire), Modifier (propriétaire) | Lire (propriétaire) | Lire (propriétaire) | Lire (organisation) |
| Congés — Manager | Lire (organisation) | Lire (organisation) | Lire (organisation) | Lire (organisation) |
| Congés — RH | Tous | Tous (+ Créer) | Créer, Lire | Tous |

3. Affecter chaque rôle aux utilisateurs réels correspondants
   (**Sécurité → Utilisateurs**).

> **Limite à connaître avant de promettre.** Le niveau « propriétaire » de
> Dataverse porte sur le champ *Propriétaire* de la ligne — or `DemandeConge`
> identifie le demandeur par un **texte** (`Demandeur`), pas par une recherche
> vers l'utilisateur. Avec un seul compte réel créateur, toutes les lignes
> appartiennent au même propriétaire : le cloisonnement par ligne ne peut pas
> s'appuyer dessus. C'est pour cette raison qu'il est différé (voir « Ce qui
> n'est pas démontré ») et que l'application filtre déjà par `Demandeur =
> varEmailActif`. Le rendre étanche exigerait soit une colonne de recherche
> vers l'utilisateur système, soit des équipes avec des vues partagées —
> chantier séparé, scénarios T-28 à T-31 du plan de recette.

À la place du cloisonnement fin, la porte F livre donc : filtrage applicatif
par identité (portes B et F.1), garde de rôle à l'ouverture de `scrSoldes`
(F.2), et vérification d'autorité **côté flux** (`FLX-02`, porte D) — qui,
celle-là, fonctionne même en mode démonstration.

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
