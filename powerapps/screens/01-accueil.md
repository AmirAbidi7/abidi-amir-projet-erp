# Écran `scrAccueil` — tableau de bord

**Rôle :** tous.
**Issue :** #9.
**Objectif :** en un écran, l'utilisateur sait combien de jours il lui reste, ce
qui est en attente, et quoi faire ensuite.

---

## 1. Arborescence des contrôles

```
scrAccueil (Screen)
├── conEnTete (Rectangle / Container)
│   ├── lblTitre            "Mes congés"
│   ├── lblUtilisateur      nom de l'employé connecté
│   └── lblRole             badge de rôle (Employé / Manager / RH)
├── conSolde (GroupContainer, vertical)
│   ├── lblSoldeLibelle     "Solde disponible"
│   ├── lblSoldeValeur      valeur en grand
│   └── lblSoldeDetail      "acquis · pris · en attente"
├── conActions (GroupContainer, horizontal, wrap)
│   ├── btnNouvelleDemande
│   ├── btnMesDemandes
│   ├── btnValidation
│   └── btnSoldes
└── galDemandesEnCours (Gallery, vertical)
    ├── lblDemandeType
    ├── lblDemandeDates
    └── lblDemandeStatut
```

## 2. Formules globales

À placer dans **`App.Formulas`** (formules nommées : recalculées automatiquement
quand leurs dépendances changent, pas de `Set` à maintenir).

```powerapps
// --- Identité et rôle -------------------------------------------------
usrCourant = LookUp(Utilisateurs, Email = User().Email);

estRH = !IsBlank(usrCourant) && usrCourant.Role.Value = "RH";

estManager = estRH || (!IsBlank(usrCourant) && usrCourant.Role.Value = "Manager");

empCourant = LookUp(Employes, Email = User().Email);

// --- Exercice et solde ------------------------------------------------
anneeCourante = Year(Today());

soldeCourant = LookUp(
    SoldesConges,
    Employe = User().Email && Annee = anneeCourante
);

soldeDisponible =
    soldeCourant.JoursAcquis - soldeCourant.JoursPris - soldeCourant.JoursEnAttente;

// --- Paramètres -------------------------------------------------------
paramCouvertureMin = LookUp(Parametres, Cle = "CouvertureMinPourcent").Valeur;
```

> **Pourquoi des formules nommées et non `OnStart` ?** Une variable `Set` doit
> être rafraîchie à la main après chaque changement ; une formule nommée se
> recalcule seule. C'est la différence entre une application qui se désynchronise
> et une qui ne peut pas.

## 3. Formules des contrôles

### `lblUtilisateur.Text`

```powerapps
If(
    IsBlank(empCourant),
    User().Email,
    empCourant.Prenom & " " & empCourant.Nom
)
```

### `lblRole.Text`

```powerapps
If(
    estRH, "RH",
    estManager, "Manager",
    IsBlank(usrCourant), "Non habilité",
    "Employé"
)
```

### `lblSoldeValeur.Text`

```powerapps
If(
    IsBlank(soldeCourant),
    "—",
    Text(soldeDisponible, "0.0") & " j"
)
```

### `lblSoldeValeur.Color`

```powerapps
If(
    IsBlank(soldeCourant), ColorValue("#8A8A8A"),
    soldeDisponible <= 0, ColorValue("#C0392B"),
    ColorValue("#1B7A3E")
)
```

### `lblSoldeDetail.Text`

```powerapps
If(
    IsBlank(soldeCourant),
    "Aucun droit initialisé pour " & anneeCourante & " — contactez les RH",
    "Acquis " & Text(soldeCourant.JoursAcquis, "0.0")
    & " · Pris " & Text(soldeCourant.JoursPris, "0.0")
    & " · En attente " & Text(soldeCourant.JoursEnAttente, "0.0")
)
```

### Visibilité des boutons

```powerapps
// btnValidation.Visible
estManager

// btnSoldes.Visible
estRH

// btnNouvelleDemande.Visible
!IsBlank(empCourant)
```

Masquer ne suffit pas : l'écran `scrSoldes` vérifie aussi le rôle à son
ouverture, et les rôles Dataverse refusent la lecture au niveau de la donnée.
Trois barrières, parce que masquer un bouton n'est pas une autorisation.

### `galDemandesEnCours.Items`

```powerapps
SortByColumns(
    Filter(
        DemandesConges,
        Demandeur = User().Email
        && Statut.Value in ["Brouillon", "Soumise", "ValideeN1"]
    ),
    "DateDebut",
    SortOrder.Ascending
)
```

Afficher les trois états actifs, et non seulement « Soumise » : une demande
validée N1 doit rester visible, sinon l'employé croit qu'elle a disparu.

### `lblDemandeStatut.Text` et couleur

```powerapps
Switch(
    ThisItem.Statut.Value,
    "Brouillon", "Brouillon",
    "Soumise",   "En attente du manager",
    "ValideeN1", "En attente des RH",
    ThisItem.Statut.Value
)
```

```powerapps
Switch(
    ThisItem.Statut.Value,
    "Brouillon", ColorValue("#8A8A8A"),
    "Soumise",   ColorValue("#B7791F"),
    "ValideeN1", ColorValue("#2B6CB0"),
    ColorValue("#8A8A8A")
)
```

### `galDemandesEnCours.OnSelect`

```powerapps
Set(locDemandeCourante, ThisItem);
Navigate(scrMesDemandes, ScreenTransition.Fade)
```

## 4. Initialisation (`App.OnStart`)

Une seule chose à précharger : les jours fériés, pour que le calcul de `NbJours`
ne fasse pas un appel Dataverse par jour.

```powerapps
ClearCollect(colFeries, JoursFeries);
```

> Si les jours fériés changent, relancer `ClearCollect` depuis l'écran RH. Le
> volume est d'une dizaine de lignes : le préchargement est légitime.

## 5. Points de vigilance

- `soldeCourant` peut être vide : tout affichage doit passer par `If(IsBlank(...))`.
- La colonne `Statut` est un choix : toujours `.Value`, jamais la colonne seule.
- Le nom `DemandesConges` est le **nom pluriel** de la table. S'il diffère dans
  ton environnement, corriger ici et dans les quatre autres écrans.
