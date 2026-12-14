# Écran `scrSoldes` — vue d'ensemble et ajustement (RH)

**Rôle :** RH uniquement.
**Issue :** #13.
**Objectif :** voir d'un coup d'œil qui a combien de jours, repérer les soldes
anormaux, et corriger les droits acquis avec une trace.

---

## 1. Arborescence des contrôles

```
scrSoldes (Screen)
├── conEnTete
│   ├── btnRetour
│   ├── lblTitre               "Soldes — exercice 2026"
│   └── drpAnnee               choix de l'exercice
├── conRecherche
│   ├── txtRecherche           filtre nom / email / service
│   └── drpService             filtre par service
├── galSoldes (Gallery, vertical)
│   ├── lblEmploye             "Dupont Jean"
│   ├── lblServiceEmploye      "Informatique"
│   ├── lblAcquis
│   ├── lblPris
│   ├── lblEnAttente
│   ├── lblDisponible
│   └── barDisponible          jauge proportionnelle
└── conAjustement (VerticalContainer, visible si sélection)
    ├── lblAjustEmploye
    ├── numNouveauxDroits      Input nombre
    ├── txtMotifAjustement     TextInput obligatoire
    ├── lblEcart               "écart : +2,0 j"
    └── btnEnregistrerAjustement
```

## 2. Accès

### `scrSoldes.OnVisible`

```powerapps
If(
    !varEstRH,
    Notify("Cet écran est réservé aux ressources humaines.", NotificationType.Error);
    Back()
)
```

Masquer le bouton sur `scrAccueil` ne protège rien : un utilisateur qui connaît le
nom de l'écran peut y naviguer par l'URL de l'application. La vérification à
l'ouverture est la deuxième barrière ; les rôles de sécurité Dataverse sont la
troisième (scénario T-30 et T-31 du plan de recette).

## 3. Liste des soldes

### `galSoldes.Items`

```powerapps
With(
    {
        employesFiltres: Filter(
            Employes,
            Actif
            && (IsBlank(txtRecherche.Text)
                || txtRecherche.Text in Nom
                || txtRecherche.Text in Prenom
                || txtRecherche.Text in Email)
            && (IsBlank(drpService.Selected.Value)
                || Service = drpService.Selected.Value)
        )
    },
    ForAll(
        employesFiltres As e,
        With(
            { s: LookUp(SoldesConges, Employe = e.Email && Annee = drpAnnee.Selected.Value) },
            {
                Email:      e.Email,
                NomComplet: e.Prenom & " " & e.Nom,
                Service:    e.Service,
                Acquis:     s.JoursAcquis,
                Pris:       s.JoursPris,
                EnAttente:  s.JoursEnAttente,
                Disponible: s.JoursAcquis - s.JoursPris - s.JoursEnAttente
            }
        )
    )
)
```

La galerie travaille sur une **projection** et non sur la table `SoldeConge`
directement. Trois raisons :

- elle affiche aussi les employés **sans ligne de solde** (valeur vide → 0), qui
  sont justement ceux à corriger en priorité ;
- le disponible est calculé une fois, pas dans cinq étiquettes ;
- le nom affiché vient de `Employe`, seule source du prénom et du nom.

> **Syntaxe `As`.** `ForAll(... As e, ...)` est la forme moderne qui évite
> l'ambiguïté `ThisRecord` quand des champs de même nom coexistent dans deux
> tables. Si l'environnement utilise une version antérieure, remplacer par
> `ForAll(employesFiltres, With({ e: ThisRecord }, ...))`.

### `lblDisponible.Text` et couleur

```powerapps
Text(ThisItem.Disponible, "0.0") & " j"
```

```powerapps
If(
    ThisItem.Disponible <= 0, ColorValue("#C0392B"),
    ThisItem.Disponible < 5,  ColorValue("#B7791F"),
    ColorValue("#1B7A3E")
)
```

Trois seuils, pas deux : un solde de 2 jours n'est pas une erreur, mais c'est un
signal. Le RH le voit sans avoir à comparer des chiffres.

### `barDisponible.Width`

```powerapps
Parent.Width
* Max(0, ThisItem.Disponible)
/ Max(1, galSoldes.Selected.Acquis)
```

`Max(1, ...)` évite la division par zéro sur un employé dont les droits ne sont
pas encore initialisés.

### `lblAlerte.Text` (bandeau d'en-tête)

```powerapps
With(
    { n: CountRows(Filter(SoldesConges, Annee = drpAnnee.Selected.Value)) },
    With(
        { attendus: CountRows(Filter(Employes, Actif)) },
        If(
            n < attendus,
            Text(attendus - n) & " employé(s) sans droits initialisés pour "
            & drpAnnee.Selected.Value,
            ""
        )
    )
)
```

C'est le contrôle qui compte : un employé sans ligne de solde ne peut rien
demander, et le comprendra comme un bug de l'application.

## 4. Ajustement

### `numNouveauxDroits` — bornes

```powerapps
// Default
galSoldes.Selected.Acquis

// OnChange
Set(varAjustementEnCours, true)
```

Le champ propose la valeur actuelle : le RH modifie un écart, il ne ressaisit pas
un absolu à l'aveugle.

### `lblEcart.Text`

```powerapps
With(
    { ecart: numNouveauxDroits.Value - galSoldes.Selected.Acquis },
    If(
        ecart = 0, "aucun changement",
        "écart : " & If(ecart > 0, "+", "") & Text(ecart, "0.0") & " j"
    )
)
```

```powerapps
// lblEcart.Color
If(numNouveauxDroits.Value > galSoldes.Selected.Acquis, ColorValue("#1B7A3E"), ColorValue("#C0392B"))
```

### `btnEnregistrerAjustement.DisplayMode`

```powerapps
If(
    IsBlank(galSoldes.Selected.Email)
    || numNouveauxDroits.Value < 0
    || numNouveauxDroits.Value = galSoldes.Selected.Acquis
    || IsBlank(Trim(txtMotifAjustement.Text))
    || numNouveauxDroits.Value < galSoldes.Selected.Pris + galSoldes.Selected.EnAttente,
    DisplayMode.Disabled,
    DisplayMode.Edit
)
```

La dernière clause est la plus importante : **on ne peut pas accorder moins de
jours que ceux déjà consommés ou réservés.** Sans elle, un RH pourrait ramener
un solde à 10 alors que 12 jours sont déjà pris — et le disponible deviendrait
négatif sans que rien ne le signale.

### `btnEnregistrerAjustement.OnSelect`

```powerapps
If(
    !Confirm(
        "Fixer les droits de " & galSoldes.Selected.NomComplet
        & " à " & Text(numNouveauxDroits.Value, "0.0") & " jours ?",
        ConfirmDialogStyle.Question
    ),
    Exit()
);

With(
    { ligne: LookUp(SoldesConges, Employe = galSoldes.Selected.Email && Annee = drpAnnee.Selected.Value) },
    If(
        IsBlank(ligne),
        Patch(
            SoldesConges,
            Defaults(SoldesConges),
            {
                Employe:        galSoldes.Selected.Email,
                Annee:          drpAnnee.Selected.Value,
                JoursAcquis:    numNouveauxDroits.Value,
                JoursPris:      0,
                JoursEnAttente: 0,
                MotifAjustement: txtMotifAjustement.Text
            }
        ),
        Patch(
            SoldesConges,
            ligne,
            {
                JoursAcquis:     numNouveauxDroits.Value,
                MotifAjustement: txtMotifAjustement.Text
            }
        )
    )
);

Notify(
    "Droits de " & galSoldes.Selected.NomComplet & " mis à jour.",
    NotificationType.Success
);
Reset(txtMotifAjustement);
Set(varAjustementEnCours, false);
Refresh(SoldesConges)
```

`MotifAjustement` est une colonne à ajouter à `SoldeConge` (voir §6). Sans elle,
l'ajustement est possible mais inexplicable six mois plus tard — et l'exigence
EF-11 dit « avec motif obligatoire ».

## 5. Traçabilité

EF-14 exige que chaque décision soit journalisée. Pour les soldes, aucune ligne
`HistoriqueValidation` n'est écrite : cette table est liée à une demande, et un
ajustement de droits n'est pas une demande.

La trace est donc portée par **l'audit Dataverse** :

1. `SoldeConge` → *Paramètres avancés* → **Audit activé**.
2. Colonnes `JoursAcquis` et `MotifAjustement` → **Audit** coché.
3. La table d'audit enregistre ancienne valeur, nouvelle valeur, utilisateur et
   horodatage.

C'est une décision assumée, à signaler dans le rapport : elle remplace une table
de journal dédiée par une fonctionnalité native, ce qui évite d'inventer une
huitième table pour un besoin que la plateforme couvre.

## 6. Colonne à ajouter au modèle de données

| Colonne | Table | Type | Contraintes |
|---|---|---|---|
| `MotifAjustement` | `SoldeConge` | Texte multiligne | facultatif en base, obligatoire à la saisie |

À reporter dans `docs/04-modele-donnees.md` §2.3 et dans le journal des
modifications du modèle.

## 7. Points de vigilance

- `drpAnnee.Selected.Value` doit être initialisé dans `Screen.OnVisible`
  (`Set(varAnneeCourante, Year(Today()))`) sinon la galerie est vide au premier
  affichage.
- `ThisItem` n'existe que **dans** la galerie. `conAjustement` étant un frère de
  `galSoldes`, toutes ses formules passent par `galSoldes.Selected` — l'inverse
  produit un écran vide sans message d'erreur.
- Ne jamais écrire `JoursPris` ni `JoursEnAttente` depuis cet écran : ces deux
  colonnes sont pilotées exclusivement par les flux. Les corriger à la main
  désynchroniserait les soldes des demandes réelles.
- L'export de la solution doit inclure l'activation de l'audit, sinon la trace
  disparaît à la réimportation.
