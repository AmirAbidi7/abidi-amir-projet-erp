# Écran `scrMesDemandes` — historique et annulation

**Rôle :** employé.
**Issue :** #11.
**Objectif :** retrouver ses demandes, comprendre où elles en sont, et annuler
celles qui peuvent encore l'être.

---

## 1. Arborescence des contrôles

```
scrMesDemandes (Screen)
├── conEnTete
│   ├── btnRetour
│   └── lblTitre               "Mes demandes"
├── conFiltres (groupe de boutons)
│   └── segStatut              Toutes · En cours · Validées · Refusées
├── galDemandes (Gallery, vertical)
│   ├── lblType
│   ├── lblDates
│   ├── lblNbJours
│   └── lblStatut
└── conDetail (VerticalContainer, visible si sélection)
    ├── lblDetailPeriode
    ├── lblDetailMotif
    ├── lblDetailCommentaire
    ├── galHistorique          lignes de HistoriqueValidation
    └── btnAnnuler             visible selon RG-06
```

## 2. Filtre

### `segStatut` — choix simple

Quatre boutons radio ou un `SegmentedControl` dont la valeur va dans
`locFiltreStatut` (`"Toutes"` par défaut, initialisé dans `Screen.OnVisible`).

### `galDemandes.Items`

```powerapps
SortByColumns(
    Filter(
        DemandesConges,
        Demandeur = varEmailActif
        && (
            locFiltreStatut = "Toutes"
            || (locFiltreStatut = "En cours"
                && Statut.Value in ["Brouillon", "Soumise", "ValideeN1"])
            || (locFiltreStatut = "Validées" && Statut.Value = "ValideeRH")
            || (locFiltreStatut = "Refusées"
                && Statut.Value in ["Refusee", "Annulee"])
        )
    ),
    "DateDebut",
    SortOrder.Descending
)
```

## 3. Détail

Au clic sur une ligne :

```powerapps
Set(locDemandeCourante, ThisItem);
Set(varDetailVisible, true)
```

`conDetail.Visible` vaut `varDetailVisible` ; on ne peut pas écrire
`Set(conDetail.Visible, true)` — une propriété de contrôle n'est pas une
variable. `varDetailVisible` est initialisé à `false` dans `OnVisible`.

### `galHistorique.Items`

```powerapps
SortByColumns(
    Filter(
        HistoriquesValidation,
        DemandeCongeId = locDemandeCourante.DemandeCongeId
    ),
    "DateDecision",
    SortOrder.Ascending
)
```

### `lblDetailCommentaire.Text`

```powerapps
Switch(
    locDemandeCourante.Statut.Value,
    "Brouillon", "Non soumise — vous pouvez la modifier ou l'annuler.",
    "Soumise",   "En attente de validation par votre manager.",
    "ValideeN1", "Validée par votre manager — en attente des RH.",
    "ValideeRH", "Validée définitivement. Les jours ont été décomptés.",
    "Refusee",   "Refusée : " & locDemandeCourante.Commentaire,
    "Annulee",   "Annulée.",
    ""
)
```

## 4. Annulation (RG-06)

L'annulation n'est pas une écriture directe : elle libère `JoursEnAttente` et
notifie le valideur. Elle passe donc par le flux.

### `btnAnnuler.Visible`

```powerapps
!IsBlank(locDemandeCourante)
&& locDemandeCourante.Statut.Value in ["Brouillon", "Soumise"]
```

### `btnAnnuler.OnSelect`

```powerapps
If(
    !(locDemandeCourante.Statut.Value in ["Brouillon", "Soumise"]),
    Notify("Cette demande ne peut plus être annulée.", NotificationType.Warning);
    Exit(),
    If(
        !Confirm(
            "Annuler définitivement cette demande de "
            & locDemandeCourante.NbJours & " jour(s) ?",
            ConfirmDialogStyle.Question
        ),
        Exit()
    );

    Set(
        locReponse,
        'FLX-02 Circuit'.Run(
            locDemandeCourante.DemandeCongeId,
            "Annulation",
            varEmailActif,
            ""
        )
    );

    If(
        locReponse.succes,
        Notify("Demande annulée.", NotificationType.Success);
        Set(locDemandeCourante, locReponse.demande);
        Refresh(DemandesConges),
        Notify(locReponse.message, NotificationType.Error, 8000)
    )
)
```

Le `If` de tête est une redondance assumée : le bouton est déjà masqué hors des
deux états autorisés, mais si l'utilisateur avait l'écran ouvert pendant qu'un
validateur agissait, l'état local serait périmé. Le flux revérifie de toute façon.

## 5. Points de vigilance

- `Refresh(DemandesConges)` après chaque action, sinon la galerie garde l'ancien statut.
- Ne jamais filtrer sur `Statut = "Soumise"` avec `=` sur une colonne de choix
  sans `.Value` : la comparaison ne porte pas sur le texte.
- Le détail doit rester lisible sur téléphone : `conDetail` passe en plein écran
  plutôt qu'en volet latéral quand `Screen.Width < 600`.
