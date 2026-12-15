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
        HistoriqueValidations,
        DemandeCongeId = locDemandeCourante.DemandeCongeId
    ),
    "DateDecision",
    SortOrder.Ascending
)
```

### `lblDetailCommentaire.Text`

```powerapps
Switch(
    locDemandeCourante.Statut,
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
&& locDemandeCourante.Statut in ["Brouillon", "Soumise"]
```

### `btnAnnuler.OnSelect`

```powerapps
If(
    !(locDemandeCourante.Statut in ["Brouillon", "Soumise"]),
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
        Refresh(DemandeConges),
        Notify(locReponse.message, NotificationType.Error, 8000)
    )
)
```

Le `If` de tête est une redondance assumée : le bouton est déjà masqué hors des
deux états autorisés, mais si l'utilisateur avait l'écran ouvert pendant qu'un
validateur agissait, l'état local serait périmé. Le flux revérifie de toute façon.

## 5. Points de vigilance

- `Refresh(DemandeConges)` après chaque action, sinon la galerie garde l'ancien statut.
- Filtrer directement sur le libellé (`Statut = "Soumise"`) : les choix
  Dataverse renvoient leur texte dans Power Fx, sans `.Value` (syntaxe
  SharePoint, rejetée ici).
- Le détail doit rester lisible sur téléphone : `conDetail` passe en plein écran
  plutôt qu'en volet latéral quand `Screen.Width < 600`.
