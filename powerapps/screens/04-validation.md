# Écran `scrValidation` — file d'attente et décision

**Rôle :** manager (niveau 1) et RH (niveau 2).
**Issue :** #12.
**Objectif :** décider vite, avec le contexte nécessaire — combien de jours reste
au demandeur, qui est déjà absent dans le service, depuis combien de temps la
demande attend.

---

## 1. Arborescence des contrôles

```
scrValidation (Screen)
├── conEnTete
│   ├── btnRetourValidation
│   ├── lblTitreValidation                 "À valider"
│   └── lblCompteur              "3 demandes en attente"
├── galFile (Gallery, vertical)
│   ├── lblDemandeur
│   ├── lblPeriode
│   ├── lblNbJours
│   ├── lblAnciennete            "depuis 26 h"
│   └── lblNiveau                "Niveau 1 · Manager" ou "Niveau 2 · RH"
└── conDecision (VerticalContainer)
    ├── lblContexteSolde         solde du demandeur
    ├── galAbsencesService       absences déjà validées sur la période
    ├── txtCommentaire
    ├── btnValider
    └── btnRefuser
```

## 2. Quelle file pour quel rôle ?

### `galFile.Items`

```powerapps
Sort(
    Switch(
        true,
        varEstRH,
            Filter(
                DemandeConges,
                Statut = "ValideeN1"
                // ValideurN1 = "RH" quand le demandeur n'a pas de manager
                // (RG-04) : ces demandes entrent directement dans la file RH.
                || (Statut = "Soumise" && ValideurN1 = "RH")
            ),
        varEstManager,
            Filter(
                DemandeConges,
                Statut = "Soumise"
                && ValideurN1 = varEmailActif
            ),
        Filter(DemandeConges, false)   // ni RH ni manager : file vide
    ),
    DateDebut,
    SortOrder.Ascending
)
```

Deux points importants :

- **Le filtre N+1 porte sur `ValideurN1`, pas sur le service.** C'est ce qui
  fait fonctionner la suppléance (RG-04) : quand Karim remplace Sophie, la
  demande lui est adressée nominativement, sans changer la structure.
- **Les RH ne voient que `ValideeN1`.** Le niveau 2 ne doit pas pouvoir court-circuiter
  le niveau 1. C'est RG-06 appliqué à la lecture, pas seulement au bouton.

### `lblAnciennete.Text`

```powerapps
With(
    { h: RoundDown((Ticks(Now()) - Ticks(ThisItem.CreatedOn)) / 36000000000, 0) },
    If(h < 1, "à l'instant", "depuis " & h & " h")
)
```

Le compteur d'heures est là pour rendre la relance compréhensible : à 48 h,
`FLX-03` envoie la première relance. Voir l'ancienneté, c'est voir le mécanisme.

## 3. Contexte de décision

### `lblContexteSolde.Text`

```powerapps
With(
    {
        s: LookUp(
            SoldeConges,
            Employe = galFile.Selected.Demandeur
            && Annee = Year(galFile.Selected.DateDebut)
        )
    },
    If(
        IsBlank(galFile.Selected),
        "Sélectionnez une demande.",
        If(
            IsBlank(s),
            "Aucun solde initialisé pour ce demandeur.",
            "Solde du demandeur : "
            & Text(s.JoursAcquis - s.JoursPris - s.JoursEnAttente, "0.0")
            & " j — cette demande en consomme " & galFile.Selected.NbJours
        )
    )
)
```

### `galAbsencesService.Items`

Les absences déjà validées du même service, sur la période demandée. C'est
l'information qui manque le plus souvent à un manager.

```powerapps
With(
    { d: galFile.Selected },
    With(
        { e: LookUp(Employes, Email = d.Demandeur) },
        Filter(
            DemandeConges,
            Statut = "ValideeRH"
            && Demandeur <> d.Demandeur
            && DateDebut <= d.DateFin
            && d.DateDebut <= DateFin
            && Demandeur in Filter(Employes, Service = e.Service).Email
        )
    )
)
```

## 4. Décision

### `btnValider.OnSelect`

```powerapps
Set(locEnCours, true);
Set(
    locReponse,
    'FLX-02 Circuit'.Run(
        galFile.Selected.DemandeCongeId,
        If(varEstRH, "ValidationRH", "ValidationN1"),
        varEmailActif,
        txtCommentaire.Text
    )
);
Set(locEnCours, false);
If(
    locReponse.succes,
    Notify("Décision enregistrée.", NotificationType.Success);
    Reset(txtCommentaire);
    Refresh(DemandeConges),
    Notify(locReponse.message, NotificationType.Error, 8000)
)
```

### `btnRefuser.OnSelect`

```powerapps
If(
    IsBlank(Trim(txtCommentaire.Text)),
    Notify("Un motif est obligatoire pour refuser.", NotificationType.Warning, 6000),
    Set(locEnCours, true);
    Set(
        locReponse,
        'FLX-02 Circuit'.Run(
            galFile.Selected.DemandeCongeId,
            If(varEstRH, "RefusRH", "RefusN1"),
            varEmailActif,
            txtCommentaire.Text
        )
    );
    Set(locEnCours, false);
    If(
        locReponse.succes,
        Notify("Demande refusée.", NotificationType.Success);
        Reset(txtCommentaire);
        Refresh(DemandeConges),
        Notify(locReponse.message, NotificationType.Error, 8000)
    )
)
```

### `btnValider.DisplayMode` et `btnRefuser.DisplayMode`

```powerapps
If(
    IsBlank(galFile.Selected.DemandeCongeId) || locEnCours,
    DisplayMode.Disabled,
    DisplayMode.Edit
)
```

`locEnCours` est initialisé à `false` dans `scrValidation.OnVisible`. Sans lui,
un double clic envoie deux appels : le premier change l'état, le second reçoit
un refus propre — mais l'utilisateur voit une erreur alors que tout s'est bien
passé.

### `txtCommentaire` et `OnVisible`

```powerapps
// scrValidation.OnVisible
Set(locEnCours, false);
Reset(txtCommentaire)
```

## 5. Pourquoi la décision passe par un flux

L'écran ne modifie aucun statut. Il transmet une **intention** (`"ValidationN1"`,
`"RefusRH"`, …), **l'identité de l'appelant** (`varEmailActif`, y compris en mode
démonstration) et le commentaire ; c'est `FLX-02` qui :

1. relit l'état courant de la demande ;
2. vérifie que la transition est autorisée (RG-06) ;
3. écrit l'historique ;
4. ajuste `JoursEnAttente` et `JoursPris` ;
5. notifie les intéressés.

Trois raisons, dans l'ordre d'importance :

- **Cohérence.** Deux validateurs peuvent cliquer en même temps. La relecture
  dans le flux est la seule qui protège.
- **Traçabilité.** Sans le flux, il faudrait écrire `HistoriqueValidation` depuis
  l'écran et prier pour que l'appel n'échoue pas à mi-chemin.
- **Défendabilité.** Le jour où un jury demande « comment empêchez-vous un
  manager de valider deux fois ? », la réponse est dans le flux, pas dans un
  `DisplayMode`.

> Note : le connecteur **Approbations** de Power Automate a été écarté pour la
> démonstration — les comptes du jeu de données sont fictifs et ne possèdent pas
> de boîte aux lettres, donc aucun lien d'approbation ne pourrait être ouvert.
> Le circuit reste complet : il est piloté par l'application, et la décision est
> tracée en base. Voir `powerautomate/specs/FLX-02-validation.md`.

## 6. Points de vigilance

- `galFile.Selected` doit être contrôlé avant tout appel : sur une file vide, il
  est `Blank`.
- Le commentaire est obligatoire au refus, facultatif à la validation — c'est
  une règle métier, pas une préférence d'interface.
- `Refresh` après décision, sinon la ligne reste affichée et le validateur peut
  la traiter deux fois.
