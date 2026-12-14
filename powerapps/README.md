# /powerapps — Application canvas

## Écrans

| Écran | Nom technique | Accessible à | Rôle |
|---|---|---|---|
| Accueil | `scrAccueil` | Tous | Solde disponible, demandes en cours, actions rapides |
| Nouvelle demande | `scrNouvelleDemande` | Employé | Saisie, calcul des jours, contrôles en direct |
| Mes demandes | `scrMesDemandes` | Employé | Liste, détail, annulation |
| Validation | `scrValidation` | Manager, RH | File d'attente, approbation / refus |
| Soldes | `scrSoldes` | RH | Ajustement des droits, vue d'ensemble |

Un sixième écran, `scrParametres`, est réservé aux RH (seuils et délais). Il est
livré si le temps le permet ; les paramètres restent modifiables dans Dataverse
en attendant.

## Spécifications détaillées

Chaque écran est décrit dans son fichier : arborescence des contrôles, formules
Power Fx complètes, points de vigilance.

| Écran | Fichier |
|---|---|
| Accueil | [`screens/01-accueil.md`](screens/01-accueil.md) |
| Nouvelle demande | [`screens/02-nouvelle-demande.md`](screens/02-nouvelle-demande.md) |
| Mes demandes | [`screens/03-mes-demandes.md`](screens/03-mes-demandes.md) |
| Validation | [`screens/04-validation.md`](screens/04-validation.md) |
| Soldes | [`screens/05-soldes.md`](screens/05-soldes.md) |

L'ordre de construction et les formules à copier sont dans
[`docs/09-guide-de-construction.md`](../docs/09-guide-de-construction.md).

## Conventions de nommage

| Préfixe | Usage | Exemple |
|---|---|---|
| `scr` | Écran | `scrValidation` |
| `con` | Contrôle de saisie | `conDateDebut` |
| `gal` | Galerie | `galDemandes` |
| `btn` | Bouton | `btnSoumettre` |
| `lbl` | Étiquette | `lblSoldeDisponible` |
| `drp` | Liste déroulante | `drpTypeConge` |
| `frm` | Formulaire d'édition | `frmNouvelleDemande` |
| `var` | Variable globale | `varRole` |
| `loc` | Variable de contexte d'écran | `locDemandeCourante` |
| `col` | Collection en mémoire | `colJoursOuvres` |

Aucune variable de contexte ne doit porter un nom générique (`locX`, `varTemp`).

## Structure d'un écran

Chaque écran suit le même squelette, pour rester lisible et testable :

```
scr<Nom>
├── conEnTete          (barre de titre, rôle affiché, solde si applicable)
├── conContenu         (galerie ou formulaire)
└── conActions         (boutons, visibilité calculée par le rôle et le statut)
```

## Gestion du rôle et mode démonstration

L'identité est calculée en un seul endroit (`btnInit.OnSelect`, sur
`scrAccueil`), à partir d'une seule variable :

```powerapps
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
Set(varEstManager, varRole = "Manager" || varEstRH);
```

Aucun écran ne teste `User().Email` directement : la règle est centralisée, et
le **mode démonstration** n'est qu'une valeur possible de `varEmailSimule`.
Quand il est actif, un bandeau permanent affiche l'identité simulée ; les
contrôles de rôle, eux, ne changent pas. Détail : [`screens/01-accueil.md`](screens/01-accueil.md) §2.

## Formules clés

### Calcul des jours ouvrés (aperçu, RG-01)

Calculé en Power Fx pour l'affichage immédiat ; le flux de soumission refait le
calcul et fait foi.

```powerapps
// lblNbJours.Text
With(
    {
        deb: dpDateDebut.SelectedDate,
        fin: dpDateFin.SelectedDate
    },
    If(
        IsBlank(deb) || IsBlank(fin) || fin < deb,
        0,
        With(
            {
                jours: ForAll(
                    Sequence(DateDiff(deb, fin, Days) + 1),
                    DateAdd(deb, Value - 1, Days)
                )
            },
            CountRows(
                Filter(
                    jours,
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

### Solde projeté (aperçu, RG-02)

```powerapps
// lblSoldeProjete.Text
With(
    { projete: varSoldeDisponible - Value(lblNbJours.Text) },
    If(
        IsBlank(varSoldeCourant),
        "Aucun droit pour " & varAnneeCourante,
        "Reste après validation : " & Text(projete, "0.0") & " j"
    )
)
```

La couleur de l'étiquette bascule en rouge dès que le projeté devient négatif —
l'utilisateur voit l'erreur avant de cliquer, et le flux la refuse de toute façon.

### Visibilité des boutons (RG-06)

```powerapps
// btnSoumettre.DisplayMode
If(
    IsBlank(drpTypeConge.Selected.Value)
    || IsBlank(dpDateDebut.SelectedDate)
    || IsBlank(dpDateFin.SelectedDate)
    || dpDateFin.SelectedDate < dpDateDebut.SelectedDate
    || IsBlank(txtMotif.Text)
    || Value(lblNbJours.Text) <= 0
    || Value(lblNbJours.Text) > varSoldeDisponible,
    DisplayMode.Disabled,
    DisplayMode.Edit
)
```

## Sources de données

| Nom logique | Table Dataverse |
|---|---|
| `DemandesConges` | `DemandeConge` |
| `SoldesConges` | `SoldeConge` |
| `Employes` | `Employe` |
| `Utilisateurs` | `Utilisateur` |
| `Parametres` | `Parametre` |
| `JoursFeries` | `JourFerie` |
| `HistoriquesValidation` | `HistoriqueValidation` |

## Format des fichiers de ce dossier

Le dossier `source/` est **vide à ce stade** : l'application se construit dans
le portail, écran par écran, en suivant
[`docs/09-guide-de-construction.md`](../docs/09-guide-de-construction.md). Une
fois terminée, elle s'exporte en `.msapp`, puis se décompresse avec
`pac canvas unpack` dans `source/` — pas de binaire dans Git, le diff reste
lisible et le code Power Fx consultable directement.

```
powerapps/
├── source/
│   ├── Src/            Écrans (.fx.yaml)
│   ├── CanvasManifest.json
│   └── Entropy/        (ignoré)
└── solution/            (créé à l'export — voir docs/08)
    └── solution-conges.zip
```
