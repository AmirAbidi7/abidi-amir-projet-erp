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

## Gestion du rôle

Le rôle est déterminé au démarrage de l'application :

```powerapps
// OnStart
Set(
    varUtilisateur,
    LookUp(Utilisateurs, Email = User().Email)
);
Set(
    varRole,
    If(
        IsBlank(varUtilisateur), "Inconnu",
        varUtilisateur.Role.Value
    )
);
Set(varEstRH, varRole = "RH");
Set(varEstManager, varRole = "Manager" || varEstRH);
Set(
    varEmploye,
    LookUp(Employes, Email = User().Email)
);
```

L'affichage conditionnel découle de ces trois variables. Aucun écran ne teste
`User().Email` directement : la règle est centralisée.

## Formules clés

### Calcul des jours ouvrés (aperçu, RG-01)

Calculé en Power Fx pour l'affichage immédiat ; le flux de soumission refait le
calcul et fait foi.

```powerapps
// lblNbJours.Text
With(
    {
        deb: conDateDebut.SelectedDate,
        fin: conDateFin.SelectedDate
    },
    With(
        {
            total: CountRows(
                Filter(
                    Sequence(DateDiff(deb, fin) + 1),
                    With(
                        { j: DateAdd(deb, Value - 1, Days) },
                        Weekday(j, Monday) <= 5
                        && Not(j in colJoursFeries)
                    )
                )
            )
        },
        total - If(chkDemiDebut.Value, 0.5, 0) - If(chkDemiFin.Value, 0.5, 0)
    )
)
```

### Solde projeté (aperçu, RG-02)

```powerapps
// lblSoldeProjeté.Text
With(
    {
        solde: LookUp(
            SoldesConges,
            Employe = varEmploye.Email && Annee = Year(conDateDebut.SelectedDate)
        )
    },
    With(
        { disponible: solde.JoursAcquis - solde.JoursPris - solde.JoursEnAttente },
        disponible - Value(lblNbJours.Text)
    )
)
```

La couleur de l'étiquette bascule en rouge dès que le projeté devient négatif —
l'utilisateur voit l'erreur avant de cliquer, et le flux la refuse de toute façon.

### Visibilité des boutons (RG-06)

```powerapps
// btnSoumettre.DisplayMode
If(
    locDemandeCourante.Statut.Value <> "Brouillon"
    || IsBlank(conDateDebut.SelectedDate)
    || IsBlank(conDateFin.SelectedDate)
    || Value(lblSoldeProjeté.Text) < 0,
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

L'application est versionnée sous forme de **sources décompressées**
(`pac canvas unpack`), pas sous forme de `.msapp` binaire : le diff Git reste
lisible et le code Power Fx est consultable directement.

```
powerapps/
├── source/
│   ├── Src/            Écrans (.fx.yaml)
│   ├── CanvasManifest.json
│   └── Entropy/        (ignoré)
└── solution/
    └── solution-conges.zip
```
