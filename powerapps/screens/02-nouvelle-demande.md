# Écran `scrNouvelleDemande` — saisie et contrôles en direct

**Rôle :** employé.
**Issue :** #10.
**Objectif :** l'utilisateur voit, avant de cliquer, combien de jours il demande
et ce qu'il lui restera. Le flux revérifie tout : l'écran prévient, il ne décide pas.

---

## 1. Arborescence des contrôles

```
scrNouvelleDemande (Screen)
├── conEnTete
│   ├── btnRetourDemande
│   └── lblTitreDemande              "Nouvelle demande"
├── frmDemande (VerticalContainer)
│   ├── drpTypeConge
│   ├── conDebut
│   │   ├── dpDateDebut        DatePicker
│   │   └── chkDemiDebut
│   ├── conFin
│   │   ├── dpDateFin          DatePicker
│   │   └── chkDemiFin
│   ├── txtMotif               TextInput multiligne
│   ├── attJustificatif        AttachmentControl
│   ├── lblNbJours             nombre calculé
│   └── lblSoldeProjete        reste après demande
├── conPied
│   ├── lblErreur              bandeau, masqué par défaut
│   └── btnSoumettre
```

## 2. Calcul des jours ouvrés (RG-01)

### `lblNbJours.Text`

```powerapps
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
                    Sequence(DateDiff(deb, fin) + 1),
                    DateAdd(deb, Value - 1)
                )
            },
            CountRows(
                Filter(
                    jours,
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

Détail de la logique :

1. `Sequence(DateDiff(...) + 1)` produit les indices de chaque jour de la période.
2. `ForAll(... DateAdd(...))` les convertit en dates.
3. Le `Filter` retire samedis, dimanches (`Weekday(..., Monday) <= 5`) et jours fériés.
4. Les deux cases « demi-journée » retirent 0,5 chacune.

C'est le même calcul que celui du flux et que celui du codeunit AL : trois
implémentations, une seule définition (voir `docs/05-regles-de-gestion.md`).

## 3. Solde projeté (RG-02, aperçu)

### `lblSoldeProjete.Text`

```powerapps
With(
    { projete: varSoldeDisponible - Value(lblNbJours.Text) },
    If(
        IsBlank(varSoldeCourant),
        "Aucun droit pour " & varAnneeCourante,
        "Reste après validation : " & Text(projete, "0.0") & " j"
    )
)
```

### `lblSoldeProjete.Color`

```powerapps
If(
    Value(lblNbJours.Text) > varSoldeDisponible,
    ColorValue("#C0392B"),
    ColorValue("#1B7A3E")
)
```

L'utilisateur voit l'erreur avant de cliquer. Le bouton se désactive aussi
(§5), mais ce n'est qu'un confort : le flux refuse de toute façon.

## 4. Validation de saisie

### `btnSoumettre.DisplayMode`

```powerapps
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

Chaque clause correspond à une règle : RG-02 (solde), RG-07 (justificatif
maladie), plus les contrôles de complétude. La condition `locEnvoiEnCours`
empêche le double clic pendant l'appel du flux.

## 5. Soumission

### `btnSoumettre.OnSelect`

```powerapps
Set(locEnvoiEnCours, true);
Set(varErreurVisible, false);

Set(
    locDemande,
    Patch(
        DemandeConges,
        Defaults(DemandeConges),
        {
            Demandeur: varEmailActif,
            TypeConge: Switch(drpTypeConge.Selected.Value, "Annuel", 1, "Maladie", 2, "Sans solde", 3, "Récupération", 4),
            DateDebut: dpDateDebut.SelectedDate,
            DateFin:   dpDateFin.SelectedDate,
            DemiDebut: chkDemiDebut.Value,
            DemiFin:   chkDemiFin.Value,
            NbJours:   Value(lblNbJours.Text),
            Statut:    1,
            Motif:     txtMotif.Text
        }
    )
);

// Colonne Fichier Dataverse : on passe FileName + Value, pas la pièce jointe brute.
// Contrôle Attachments moderne, Items = Blank(), MaxAttachments = 1.
If(
    !IsEmpty(attJustificatif.Attachments),
    Patch(
        DemandeConges,
        locDemande,
        {
            Justificatif: {
                FileName: First(attJustificatif.Attachments).Name,
                Value:    First(attJustificatif.Attachments).Value
            }
        }
    )
);

Set(
    locReponse,
    'FLX-01 Soumission'.Run(locDemande.DemandeCongeId)
);

Set(locEnvoiEnCours, false);

If(
    locReponse.succes,
    Notify("Demande soumise au circuit de validation.", NotificationType.Success);
    Reset(drpTypeConge);
    Reset(dpDateDebut);
    Reset(dpDateFin);
    Reset(txtMotif);
    Reset(chkDemiDebut);
    Reset(chkDemiFin);
    Navigate(scrAccueil, ScreenTransition.Fade),
    Set(lblErreur.Text, locReponse.message);
    Set(varErreurVisible, true);
    Notify(locReponse.message, NotificationType.Error, 8000)
)
```

**Séquence, et pourquoi elle est dans cet ordre :**

1. La demande est créée en `Brouillon`. Rien n'est réservé à ce stade.
2. Le flux reçoit l'identifiant et fait les contrôles serveur (RG-01 à RG-05, RG-07).
3. S'il refuse, la demande reste un `Brouillon` : l'utilisateur corrige, rien à
   nettoyer. S'il accepte, le flux passe lui-même le statut à `Soumise` et
   incrémente `JoursEnAttente` — l'application n'écrit jamais un statut métier.

Cette dernière règle est la plus importante de l'écran : **Power Apps ne change
jamais un statut**, hormis `Brouillon` à la création. Sinon, il suffirait de
manipuler l'application pour contourner le circuit.

## 6. Contrôle du justificatif (RG-07)

### `attJustificatif.Visible`

```powerapps
drpTypeConge.Selected.Value = "Maladie"
```

### `lblAide.Text`

```powerapps
Switch(
    drpTypeConge.Selected.Value,
    "Maladie", "Un justificatif est obligatoire. Un arrêt peut être déclaré jusqu'à 5 jours en arrière.",
    "Annuel",  "Demande à déposer avant la date de début.",
    "Sans solde", "Ces jours ne sont pas décomptés du solde disponible.",
    "Récupération", "Jours issus d'heures supplémentaires récupérées.",
    ""
)
```

## 7. Points de vigilance

- `Patch` avec un choix Dataverse : passer le **libellé texte** directement (`Statut: "Brouillon"`), pas un enregistrement `{ Value: ... }` — ce dernier est la syntaxe SharePoint et échoue ici.
- `Defaults(...)` et non `Blank()` pour créer une ligne : sinon les colonnes
  obligatoires ne sont pas initialisées.
- Le nom du connecteur de flux doit être exactement `FLX-01 Soumission` ; après
  import, vérifier dans le volet des données.
- Ne jamais écrire `Statut: "Soumise"` dans cet écran.
- **Les demi-journées doivent être persistées** (`DemiDebut`, `DemiFin`) : le
  flux recalcule `NbJours` à partir du même modèle. Sans ces deux colonnes,
  l'aperçu affiche 4,5 et le flux écrit 5 — l'écart le plus difficile à expliquer
  en soutenance.
- **Le justificatif est une colonne Fichier**, alimentée par le contrôle
  *Attachments* moderne (`Items = Blank()`), et non par l'ancien contrôle
  *Pièces jointes* réservé à SharePoint. Sans fichier, une demande Maladie est
  refusée par RG-07 — c'est voulu.
