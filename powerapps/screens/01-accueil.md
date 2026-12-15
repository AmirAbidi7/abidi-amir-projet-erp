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
│   ├── lblUtilisateur      nom de l'employé actif
│   └── lblRole             badge de rôle (Employé / Manager / RH)
├── conModeDemo (GroupContainer, horizontal)
│   ├── lblModeDemo         "MODE DÉMONSTRATION — vous agissez en tant que …"
│   ├── drpModeDemo         sélecteur de compte
│   └── btnQuitterDemo      "Revenir à mon compte"
├── btnInit                 1 × 1 px, transparent — recalcule l'identité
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

## 2. Identité de l'utilisateur actif

Toute l'application lit **une seule valeur** : `varEmailActif`. Aucun écran
n'appelle `User().Email` directement — sauf pour l'initialiser, dans `btnInit` :

```powerapps
Set(varEmailActif, If(varEmailSimule = "", User().Email, varEmailSimule))
```

- En **production**, `varEmailSimule` est vide : l'identité est celle du compte
  connecté, et le mode démonstration n'apparaît pas.
- En **démonstration**, les comptes du jeu de données sont fictifs
  (`@demo.local`) et ne peuvent pas ouvrir de session : `varEmailSimule` prend
  le relais, piloté par un sélecteur visible et étiqueté.

C'est une concession de démonstration, pas un mécanisme de production. Elle est
isolée dans une seule variable, affichée en permanence à l'écran quand elle est
active, et **les flux reçoivent la même valeur** : la vérification d'autorité de
`FLX-02` reste donc côté serveur. Sans ce mode, un seul compte réel existerait et
les vues Manager et RH ne pourraient jamais s'afficher.

## 3. Initialisation

### `App.OnStart`

```powerapps
ClearCollect(colFeries, JourFeries);

ClearCollect(
    colComptesDemo,
    { Libelle: "Compte réel — " & User().Email,              Email: "" },
    { Libelle: "Jean Dupont — Employé (Informatique)",       Email: "jean.dupont@demo.local" },
    { Libelle: "Leila Haddad — Employée (Informatique)",     Email: "leila.haddad@demo.local" },
    { Libelle: "Sophie Martin — Manager (Informatique)",     Email: "sophie.martin@demo.local" },
    { Libelle: "Karim Benali — Suppléant (Informatique)",    Email: "karim.benali@demo.local" },
    { Libelle: "Fatima Belkacem — Employée (Comptabilité)",  Email: "fatima.belkacem@demo.local" },
    { Libelle: "Amine Ziani — Direction (sans manager)",     Email: "amine.ziani@demo.local" },
    { Libelle: "Nadia Cherif — RH",                          Email: "nadia.cherif@demo.local" }
);

Set(varEmailSimule, "");
Set(varAnneeCourante, Year(Today()));
```

Les jours fériés sont préchargés une fois pour que le calcul de `NbJours` ne
fasse pas un appel Dataverse par jour. Le volume est d'une dizaine de lignes :
le préchargement est légitime.

### `btnInit.OnSelect` — recalcul de l'identité

Un seul endroit calcule qui est l'utilisateur, son rôle et son solde. Le bouton
est un contrôle 1 × 1 px transparent, posé sur cet écran.

```powerapps
Set(varEmailActif, If(varEmailSimule = "", User().Email, varEmailSimule));

Set(varUsrCourant, LookUp(Utilisateurs, Email = varEmailActif));
Set(varEmpCourant, LookUp(Employes, Email = varEmailActif));
Set(
    varSoldeCourant,
    LookUp(
        SoldeConges,
        Employe = varEmailActif && Annee = varAnneeCourante
    )
);

Set(varSoldeDisponible,
    If(
        IsBlank(varSoldeCourant),
        0,
        varSoldeCourant.JoursAcquis
        - varSoldeCourant.JoursPris
        - varSoldeCourant.JoursEnAttente
    )
);

Set(varRole, If(IsBlank(varUsrCourant), "Inconnu", varUsrCourant.Role));
Set(varEstRH, varRole = "RH");
Set(varEstManager, varRole = "Manager" || varEstRH);
```

### `scrAccueil.OnVisible`

```powerapps
Select(btnInit)
```

Recharger l'identité à chaque retour sur l'accueil rafraîchit aussi le solde
après une validation : l'utilisateur voit immédiatement l'effet de la décision.

### `drpModeDemo`

```powerapps
// Items
colComptesDemo

// Default
LookUp(colComptesDemo, Email = varEmailSimule)

// OnChange
Set(varEmailSimule, drpModeDemo.Selected.Email);
Select(btnInit)
```

### `lblModeDemo.Text` et `conModeDemo.Visible`

```powerapps
// Visible — le bandeau n'existe que si une identité est simulée
varEmailSimule <> ""

// Text
"MODE DÉMONSTRATION — vous agissez en tant que "
& varEmpCourant.Prenom & " " & varEmpCourant.Nom
& " · " & varRole
```

### `btnQuitterDemo.OnSelect`

```powerapps
Set(varEmailSimule, "");
Select(btnInit)
```

### `btnSoldes` et `btnValidation` restent filtrés par le rôle

Le mode démonstration change **qui** agit, jamais **ce que le rôle autorise** :
un compte Employé simulé ne voit pas les boutons Manager. C'est ce qui rend la
démonstration convaincante plutôt que magique.

## 4. Formulas d'affichage

### `lblUtilisateur.Text`

```powerapps
If(
    IsBlank(varEmpCourant),
    varEmailActif,
    varEmpCourant.Prenom & " " & varEmpCourant.Nom
)
```

### `lblRole.Text`

```powerapps
varRole
```

### `lblSoldeValeur.Text`

```powerapps
If(
    IsBlank(varSoldeCourant),
    "—",
    Text(varSoldeDisponible, "0.0") & " j"
)
```

### `lblSoldeValeur.Color`

```powerapps
If(
    IsBlank(varSoldeCourant), ColorValue("#8A8A8A"),
    varSoldeDisponible <= 0, ColorValue("#C0392B"),
    ColorValue("#1B7A3E")
)
```

### `lblSoldeDetail.Text`

```powerapps
If(
    IsBlank(varSoldeCourant),
    "Aucun droit initialisé pour " & varAnneeCourante & " — contactez les RH",
    "Acquis " & Text(varSoldeCourant.JoursAcquis, "0.0")
    & " · Pris " & Text(varSoldeCourant.JoursPris, "0.0")
    & " · En attente " & Text(varSoldeCourant.JoursEnAttente, "0.0")
)
```

### Visibilité des boutons

```powerapps
// btnValidation.Visible
varEstManager

// btnSoldes.Visible
varEstRH

// btnNouvelleDemande.Visible
!IsBlank(varEmpCourant)
```

Masquer ne suffit pas : l'écran `scrSoldes` vérifie aussi le rôle à son
ouverture, et les rôles Dataverse refusent la lecture au niveau de la donnée.
Trois barrières, parce que masquer un bouton n'est pas une autorisation.

### `galDemandesEnCours.Items`

```powerapps
SortByColumns(
    Filter(
        DemandeConges,
        Demandeur = varEmailActif
        && Statut in ["Brouillon", "Soumise", "ValideeN1"]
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
    ThisItem.Statut,
    "Brouillon", "Brouillon",
    "Soumise",   "En attente du manager",
    "ValideeN1", "En attente des RH",
    ThisItem.Statut
)
```

```powerapps
Switch(
    ThisItem.Statut,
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

## 5. Points de vigilance

- `varSoldeCourant` peut être vide : tout affichage doit passer par
  `If(IsBlank(...))`.
- Les colonnes de choix Dataverse (`Statut`, `Role`…) renvoient **directement leur libellé** dans Power Fx : on compare la colonne à un texte (`Statut = "Soumise"`). L'ancien réflexe SharePoint `.Value` est une erreur ici (« 'Value' isn't recognized »).
- Le nom `DemandeConges` est le **nom pluriel** de la table. S'il diffère dans
  ton environnement, corriger ici et dans les quatre autres écrans.
- Ne pas déplacer l'identité dans `App.Formulas` : une formule nommée ne peut pas
  être réécrite, et le mode démonstration doit pouvoir changer d'identité.
- `Select(btnInit)` doit rester la seule voie de recalcul ; dupliquer les huit
  `Set` dans chaque écran est la garantie qu'un seul sera oublié.
