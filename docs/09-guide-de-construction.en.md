# 09 — Construction & demonstration guide (English version)

English twin of [`09-guide-de-construction.md`](09-guide-de-construction.md).
Code blocks and formulas are identical to the French original; prose is
translated. French strings that appear **on screen in the app** (button
labels, messages) are kept in French — the built app and the demo script use
them — with an English gloss on first use.

## 0. How to use this guide

The work is split into **gates**. A passed gate is a stable state: you can
stop there, show what works, and resume later.

| Gate | Contents | Time | At the end you can… |
|---|---|---|---|
| **A** | Dataverse: 4 tables, 5 columns, dataset | 45 min | see the data in the portal |
| **B** | Application: foundation + 4 screens (mes demandes included) | 100 min | navigate, submit a request, switch role |
| **C** | `FLX-01 Soumission` | 40 min | submit, see rule refusals |
| **D** | `FLX-02 Circuit` | 30 min | validate N1 then RH, watch the balance move |
| **E** | Express acceptance test | 20 min | demonstrate the full process |
| **F** | Remaining scope (F.1 to F.5) | ~3 h | history, balances, reminders, sync, partitioning |

**Golden rule:** never stop in the middle of a gate. A finished gate beats
two half-finished ones. If time runs out, stop at the end of D: it is
already the complete process, three roles and five of the seven rules.

---

## Gate A — Dataverse

### A.1 Check the environment and the prefix

1. Open <https://make.powerapps.com>, select the environment that already
   contains `DemandeConge`.
2. **Tables** → open `DemandeConge` → **Settings**: note the logical **name**
   (for example `crdd2_demandeconge`). The prefix (`crdd2_`) is used in the
   flows' OData filters. If yours differs, replace everywhere.
   In this tenant the prefix is confirmed: `crdd2_`.

### A.2 The four tables to create

Detailed procedure: [`07-creation-des-tables.md`](07-creation-des-tables.md).
Exact names — the **plural** is the name used in Power Fx:

| Table (display) | Name | Plural | Primary column |
|---|---|---|---|
| Employé | `Employe` | `Employes` | `Email` (text) |
| Jour férié | `JourFerie` | `JourFeries` | `Libelle` (text) |
| Utilisateur | `Utilisateur` | `Utilisateurs` | `Email` (text) |
| Historique validation | `HistoriqueValidation` | `HistoriqueValidations` | `Nom` (leave) |

Columns, in order:

- `Employe`: `Matricule`, `Nom`, `Prenom`, `Service`, `ManagerEmail`,
  `SuppleantEmail` (optional), `DateEntree` (date), `Actif` (yes/no, default yes; in this tenant: choice `TRUE`=1/`FALSE`=2 — OData filters use `crdd2_actif eq 1`).
- `JourFerie`: `Date` (date).
- `Utilisateur`: `Role` (choice: `Employe`=1, `Manager`=2, `RH`=3).
- `HistoriqueValidation`: `DemandeCongeId` (lookup → `DemandeConge`,
  **rename** the field as such), `Etape` (integer), `Decideur` (text),
  `Decision` (choice: `Validee`=1, `Refusee`=2, `Annulee`=3, `Relance`=4,
  `Erreur`=5, `Soumise`=6), `DateDecision` (date/time, default = now),
  `Commentaire` (multi-line text).

### A.3 The five columns to add

| Table | Column | Type | Default |
|---|---|---|---|
| `DemandeConge` | `DemiDebut` | Yes/No | No |
| `DemandeConge` | `DemiFin` | Yes/No | No |
| `DemandeConge` | `NbRelances` | Whole number | 0 |
| `DemandeConge` | `DerniereRelance` | Date and time | — |
| `SoldeConge` | `MotifAjustement` | Multi-line text | — |

The first two are not decorative: `FLX-01` recomputes `NbJours` and must
know the half-days, otherwise the screen preview and the stored value
diverge. Their logical names are `crdd2_demidebut` and `crdd2_demifin` —
that is what the flow expressions use.

### A.4 Check the choice values

`DemandeConge` → `Statut` must be, in this order:
`Brouillon`=1, `Soumise`=2, `ValideeN1`=3, `ValideeRH`=4, `Refusee`=5,
`Annulee`=6. Same for `TypeConge`: `Annuel`=1, `Maladie`=2, `Sans solde`=3,
`Récupération`=4.

The flows filter on these integers. A different order raises **no error**:
the queue is simply empty.

### A.5 Demonstration dataset

Nine employees — headcount matters for RG-05, so all nine rows are needed,
not only the accounts used on screen.

| Email | Matricule | Nom | Prenom | Service | ManagerEmail | SuppleantEmail | DateEntree | Actif |
|---|---|---|---|---|---|---|---|---|
| jean.dupont@demo.local | M001 | Dupont | Jean | Informatique | sophie.martin@demo.local | | 2021-09-01 | Yes |
| leila.haddad@demo.local | M002 | Haddad | Leila | Informatique | sophie.martin@demo.local | | 2022-03-14 | Yes |
| karim.benali@demo.local | M003 | Benali | Karim | Informatique | sophie.martin@demo.local | | 2020-01-06 | Yes |
| sophie.martin@demo.local | M004 | Martin | Sophie | Informatique | amine.ziani@demo.local | karim.benali@demo.local | 2019-05-02 | Yes |
| marc.leroy@demo.local | M005 | Leroy | Marc | Comptabilité | amine.ziani@demo.local | | 2023-02-01 | Yes |
| fatima.belkacem@demo.local | M006 | Belkacem | Fatima | Comptabilité | amine.ziani@demo.local | | 2021-11-15 | Yes |
| youcef.amrani@demo.local | M007 | Amrani | Youcef | Comptabilité | amine.ziani@demo.local | | 2024-01-08 | Yes |
| amine.ziani@demo.local | M008 | Ziani | Amine | Direction | *(empty)* | | 2018-04-02 | Yes |
| nadia.cherif@demo.local | M009 | Cherif | Nadia | RH | amine.ziani@demo.local | | 2019-09-30 | Yes |

Application roles:

| Email | Role |
|---|---|
| jean.dupont@demo.local | Employe |
| leila.haddad@demo.local | Employe |
| karim.benali@demo.local | Employe |
| sophie.martin@demo.local | Manager |
| amine.ziani@demo.local | Manager |
| nadia.cherif@demo.local | RH |

Balances, year **2026**. Values differ from
[`06-plan-de-recette.md`](06-plan-de-recette.md) on one point: Karim has
`JoursEnAttente = 0`, because his pre-loaded request does not exist in this
minimal dataset — a pending balance with no request behind it is an
inconsistency the jury can spot.

| Employe | Annee | JoursAcquis | JoursPris | JoursEnAttente | Reading |
|---|---|---|---|---|---|
| jean.dupont@demo.local | 2026 | 30 | 10 | 0 | 20 available |
| leila.haddad@demo.local | 2026 | 30 | 28 | 0 | **2 available** → RG-02 |
| karim.benali@demo.local | 2026 | 30 | 20 | 0 | 10 available |
| sophie.martin@demo.local | 2026 | 30 | 15 | 0 | 15 available |
| marc.leroy@demo.local | 2026 | 30 | 5 | 0 | 25 available |
| fatima.belkacem@demo.local | 2026 | 30 | 0 | 0 | 30 available |
| youcef.amrani@demo.local | 2026 | 25 | 0 | 0 | 25 available |
| amine.ziani@demo.local | 2026 | 30 | 12 | 0 | 18 available |
| nadia.cherif@demo.local | 2026 | 30 | 8 | 0 | 22 available |

Parameters:

| Cle | Valeur | Description |
|---|---|---|
| CouvertureMinPourcent | 50 | Seuil RG-05 (RG-05 threshold) |
| DelaiRelanceHeures | 48 | FLX-03 |
| NbRelancesMax | 2 | FLX-03 |
| JoursAcquisAnnuelsDefaut | 30 | Initialisation (initialisation) |
| JoursParSemaine | 5 | RG-01 |

Public holidays (current year is 2026):

| Libelle | Date |
|---|---|
| Jour de l'an | 2026-01-01 |
| Fête du travail | 2026-05-01 |
| Noël | 2026-12-25 |

**One single pre-loaded request.** Marc, validated leave Monday 21 to
Wednesday 23, is the base for RG-05: it is what makes the second
Comptabilité absence refused.

| Demandeur | Type | Debut | Fin | NbJours | Statut | ValideurN1 | Motif |
|---|---|---|---|---|---|---|---|
| marc.leroy@demo.local | Annuel | 2026-12-21 | 2026-12-23 | 3 | ValideeRH | amine.ziani@demo.local | Jeu de données |

> **Dates.** The dataset above assumes a demonstration on **Tuesday 15
> December 2026**. If the date changes, shift all requests to "the Monday
> of the following week": that is the only constraint, and it comes from
> RG-07 (no requests in the past).

### A.6 Gate exit check

- [ ] 7 tables visible in **Data** of Power Apps Studio.
- [ ] `Statut` and `TypeConge` with the correct numeric values.
- [ ] 9 employees, 9 balances, 5 parameters, 3 holidays, 1 request.
- [ ] Marc's request is **Validated RH** — not "Validated N1".

---

## Gate B — Canvas application

### B.1 Creation

1. <https://make.powerapps.com> → **Create** → **Blank app** →
   **Tablet** (landscape format, more readable in demonstration).
2. Name: `CongesAbidi`. Format: landscape, size 1366 × 768.
3. **Data** → **Add data** → search for and tick the 7 tables.
4. Rename the four screens: `scrAccueil`, `scrNouvelleDemande`,
   `scrValidation`, `scrMesDemandes` (right-click → Rename). Rename them
   before writing the `Navigate(...)` calls to avoid cascading name errors.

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

### B.3 The identity button

On `scrAccueil`, insert a **Button**, rename it `btnInit`, place it at the
top-left, width and height **1**, `Visible` = true, `Fill` transparent.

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

### B.4 `scrAccueil` — controls and properties

| Control | Type | Property | Value |
|---|---|---|---|
| `lblTitre` | Label | Text | `"Mes congés"` · Size 28 · Bold |
| `lblUtilisateur` | Label | Text | `If(IsBlank(varEmpCourant), varEmailActif, varEmpCourant.Prenom & " " & varEmpCourant.Nom)` |
| `lblRole` | Label | Text | `varRole` |
| `lblSoldeLibelle` | Label | Text | `"Solde disponible"` |
| `lblSoldeValeur` | Label | Text | `If(IsBlank(varSoldeCourant), "—", Text(varSoldeDisponible, "0.0") & " j")` |
| | | Color | `If(IsBlank(varSoldeCourant), ColorValue("#8A8A8A"), varSoldeDisponible <= 0, ColorValue("#C0392B"), ColorValue("#1B7A3E"))` |
| `lblSoldeDetail` | Label | Text | `If(IsBlank(varSoldeCourant), "Aucun droit initialisé pour " & varAnneeCourante & " — contactez les RH", "Acquis " & Text(varSoldeCourant.JoursAcquis, "0.0") & " · Pris " & Text(varSoldeCourant.JoursPris, "0.0") & " · En attente " & Text(varSoldeCourant.JoursEnAttente, "0.0"))` |
| `btnNouvelleDemande` | Button | Text | `"Nouvelle demande"` |
| | | Visible | `!IsBlank(varEmpCourant)` |
| | | OnSelect | `Navigate(scrNouvelleDemande, ScreenTransition.Fade)` |
| `btnValidation` | Button | Text | `"À valider"` |
| | | Visible | `varEstManager` |
| | | OnSelect | `Navigate(scrValidation, ScreenTransition.Fade)` |
| `galDemandesEnCours` | Vertical gallery | Items | see below |
| | | Height | 300 |
| `lblDemandeType` (inside gallery) | Label | Text | `ThisItem.TypeConge` |
| `lblDemandeDates` | Label | Text | `Text(ThisItem.DateDebut, "dd/mm/yyyy") & " → " & Text(ThisItem.DateFin, "dd/mm/yyyy") & " · " & Text(ThisItem.NbJours, "0.0") & " j"` |
| `lblDemandeStatut` | Label | Text | `Switch(ThisItem.Statut, "Brouillon", "Brouillon", "Soumise", "En attente du manager", "ValideeN1", "En attente des RH", ThisItem.Statut)` |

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

**Demo mode** — a banner and a selector, at the top of the screen:

| Control | Type | Property | Value |
|---|---|---|---|
| `conModeDemo` | Horizontal container | Visible | `varEmailSimule <> ""` |
| | | Fill | `ColorValue("#FFF4CE")` |
| `lblModeDemo` | Label | Text | `"MODE DÉMONSTRATION — vous agissez en tant que " & varEmpCourant.Prenom & " " & varEmpCourant.Nom & " · " & varRole` |
| `drpModeDemo` | Drop down | Items | `colComptesDemo` |
| | | Default | `LookUp(colComptesDemo, Email = varEmailSimule)` |
| | | ItemDisplayText (modern dropdowns) | `ThisItem.Libelle` — required: the modern control defaults to `ThisItem.Value1`, which named collection columns don't have, rendering blank entries |
| | | OnChange | `Set(varEmailSimule, Self.Selected.Email)` + full init block (§B.3) inlined — do NOT use Select(btnInit) here (verified unreliable in this tenant) |
| `btnQuitterDemo` | Button | Text | `"Revenir à mon compte"` |
| | | OnSelect | `Set(varEmailSimule, "")` + full init block (§B.3) inlined |

> The banner stays displayed permanently while the mode is active: that is
> what makes the concession honest. A jury accepts a labelled demo mode; it
> does not accept a silently falsified identity.

### B.5 `scrNouvelleDemande`

| Control | Type | Property | Value |
|---|---|---|---|
| `btnRetourDemande` | Icon/Button | OnSelect | `Back()` |
| `drpTypeConge` | Drop down | Items | `["Annuel", "Maladie", "Sans solde", "Récupération"]` |
| `dpDateDebut` | Date picker | | |
| `dpDateFin` | Date picker | | |
| `chkDemiDebut` | Checkbox | Text | `"Demi-journée au début"` |
| `chkDemiFin` | Checkbox | Text | `"Demi-journée à la fin"` |
| `txtMotif` | Text input | Mode | Multiline |
| `attJustificatif` | **Attachments** (modern) | Items | `Blank()` |
| | | MaxAttachments | `1` |
| | | Visible | `drpTypeConge.Selected.Value = "Maladie"` |
| `lblNbJours` | Label | Text | RG-01 formula below |
| `lblSoldeProjete` | Label | Text | `With({projete: varSoldeDisponible - Value(lblNbJours.Text)}, If(IsBlank(varSoldeCourant), "Aucun droit pour " & varAnneeCourante, "Reste après validation : " & Text(projete, "0.0") & " j"))` |
| | | Color | `If(Value(lblNbJours.Text) > varSoldeDisponible, ColorValue("#C0392B"), ColorValue("#1B7A3E"))` |
| `lblErreur` | Label | Visible | `false` (initial value) |
| | | Color | `ColorValue("#C0392B")` |
| `btnSoumettre` | Button | Text | `"Soumettre"` |
| | | DisplayMode | see below |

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

`btnSoumettre.OnSelect`: copy from
[`screens/02-nouvelle-demande.md`](../powerapps/screens/02-nouvelle-demande.md)
§5. Two points not to miss:

- `Demandeur: varEmailActif` — never `User().Email`.
- The justification is written `{ FileName: …, Value: … }`, not the raw
  attachment.

### B.6 `scrValidation`

| Control | Type | Property | Value |
|---|---|---|---|
| `btnRetourValidation` | Button | OnSelect | `Back()` |
| `lblTitreValidation` | Label | Text | `"À valider"` |
| `galFile` | Vertical gallery | Items | see below |
| `lblDemandeur` | Label | Text | `ThisItem.Demandeur` |
| `lblPeriode` | Label | Text | `Text(ThisItem.DateDebut, "dd/mm/yyyy") & " → " & Text(ThisItem.DateFin, "dd/mm/yyyy") & " · " & Text(ThisItem.NbJours, "0.0") & " j"` |
| `lblNiveau` | Label | Text | `If(ThisItem.Statut = "Soumise", "Niveau 1 · Manager", "Niveau 2 · RH")` |
| `lblContexteSolde` | Label | Text | specification §3 |
| `txtCommentaire` | Text input | Mode | Multiline |
| `btnValider` | Button | DisplayMode | `If(IsBlank(galFile.Selected.DemandeCongeId) || locEnCours, DisplayMode.Disabled, DisplayMode.Edit)` |
| `btnRefuser` | Button | DisplayMode | same |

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

Both `OnSelect` call `'FLX-02 Circuit'.Run(id, action, varEmailActif, commentaire)`
— the full signature is in
[`screens/04-validation.md`](../powerapps/screens/04-validation.md) §4.

### B.6bis Layout — where to place the controls

Indicative positions (1366 × 768 tablet canvas): visual exactness is not
graded, but following these coordinates avoids illegible screens during the
demonstration. Properties: `X`, `Y`, `Width`, `Height` in the Properties pane.

**`scrAccueil`**

| Control | X | Y | W | H |
|---|---|---|---|---|
| `btnInit` | 0 | 0 | 1 | 1 |
| `lblTitre` | 40 | 16 | 600 | 48 |
| `lblUtilisateur` | 860 | 12 | 460 | 32 (right-aligned) |
| `lblRole` | 1180 | 50 | 140 | 28 (right-aligned) |
| `conModeDemo` (horizontal container, fill `#FFF4CE`) | 40 | 88 | 1286 | 60 |
| └ `lblModeDemo` (inside the container) | | | |
| balance background rectangle (`Fill #F3F2F1`) | 40 | 168 | 620 | 180 |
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
| └ `lblDemandeType` (template) | 24 | 12 | 260 | 32 |
| └ `lblDemandeDates` (template) | 300 | 12 | 560 | 32 |
| └ `lblDemandeStatut` (template) | 880 | 12 | 380 | 32 |

**`scrNouvelleDemande`** — left column (entry) `X=80, W=640`:
`btnRetourDemande` (40, 20, 140, 44); `lblTitreDemande` (200, 20, 600, 48);
type label (80, 108, 640, 28); `drpTypeConge` (80, 140, 640, 48);
start label (80, 206, 640, 28); `dpDateDebut` (80, 238, 640, 48);
`chkDemiDebut` (80, 292, 640, 36); end label (80, 342, 640, 28);
`dpDateFin` (80, 374, 640, 48); `chkDemiFin` (80, 428, 640, 36);
reason label (80, 478, 640, 28); `txtMotif` (80, 510, 640, 110).
Right column `X=780, W=500`: "Jours ouvrés" label (780, 140, 500, 28);
`lblNbJours` (780, 172, 500, 56, Size 36 Bold); `lblSoldeProjete` (780, 238, 500, 40);
`attJustificatif` (780, 300, 500, 120); `lblErreur` (780, 440, 500, 90);
`btnSoumettre` (780, 620, 500, 64).

**`scrValidation`** — `btnRetourValidation` (40, 20, 140, 44); `lblTitreValidation` (200, 20, 600, 48);
`galFile` (40, 100, 700, 640), 112-high template: `lblDemandeur` (24, 8, 652, 28, Bold),
`lblPeriode` (24, 40, 652, 28), `lblNiveau` (24, 72, 652, 28).
Right panel: background rectangle (780, 100, 546, 420, `Fill #F3F2F1`);
`lblContexteSolde` (804, 124, 498, 96); comment label (804, 236, 498, 28);
`txtCommentaire` (804, 268, 498, 140); `btnValider` (780, 544, 266, 60);
`btnRefuser` (1060, 544, 266, 60); `lblCompteur` (804, 624, 498, 32).

**`scrMesDemandes`** — `btnRetourMesDemandes` (40, 20, 140, 44); `lblTitreMesDemandes` (200, 20, 600, 48);
`segStatut` vertical radio (40, 92, 240, 148); `galDemandes` (310, 92, 1016, 330),
72-high template: `lblType` (24, 8, 300, 28), `lblDates` (340, 8, 420, 28),
`lblNbJours` (780, 8, 120, 28), `lblStatut` (820, 40, 420, 28).
`conDetail` (310, 442, 1016, 290): `lblDetailPeriode` (24, 12, 968, 28);
`lblDetailMotif` (24, 46, 968, 28); `lblDetailCommentaire` (24, 80, 968, 44);
`galHistorique` (24, 132, 680, 140); `btnAnnuler` (728, 132, 264, 56).

### B.6ter `scrMesDemandes` — 4th screen (required, Gate B)

This screen was filed under Gate F; the rehearsal (Gate E, check 5)
requires Jean to see his validated request and its history — so it moves
into Gate B. Build after `scrValidation`; full formulas in
[`screens/03-mes-demandes.md`](../powerapps/screens/03-mes-demandes.md);
here, the essentials to copy:

```powerapps
// scrMesDemandes.OnVisible
Set(locFiltreStatut, "Toutes");
Set(varDetailVisible, false)
// Do NOT blank locDemandeCourante here: galDemandesEnCours.OnSelect sets
// it before Navigate — it would be wiped on arrival.

// segStatut — Radio, Items: ["Toutes", "En cours", "Validées", "Refusées"]
// OnChange
Set(locFiltreStatut, segStatut.Selected.Value)

// galDemandes.OnSelect
Set(locDemandeCourante, ThisItem);
Set(varDetailVisible, true)
```

- `galDemandes.Items`, `galHistorique.Items`, `lblDetailCommentaire`,
  `btnAnnuler.Visible`/`OnSelect`: copy from specification 03 (§2–§4),
  already corrected (`varEmailActif`, 4-argument `FLX-02` call).
- `conDetail.Visible = varDetailVisible`.
- On `scrAccueil`, now wire `btnMesDemandes.OnSelect` =
  `Navigate(scrMesDemandes, ScreenTransition.Fade)` and
  `galDemandesEnCours.OnSelect` = `Set(locDemandeCourante, ThisItem);
  Navigate(scrMesDemandes, ScreenTransition.Fade)` (the screen finally exists).

### B.7 Four names to check in the suggestions

The formulas in this repo write `locDemande.DemandeCongeId`, `ValideurN1`,
`HistoriqueValidations`. These names come from the model; the portal may
present them differently. Once, at the start:

| To check | Where | If different |
|---|---|---|
| Request ID field | type `locDemande.` and read the list | take the suggested one; the ID is often named after the table |
| History lookup | `HistoriqueValidation` table, `DemandeCongeId` column | rename it (see doc 07) |
| Table names | **Data** pane | fix the table's plural, not the five screens |
| `ValideurN1` | `DemandeConge` column | rename the column |

Never type a column name blindly: Power Apps accepts a non-existent name
until runtime, and the error then appears at the worst moment.

### B.8 Gate exit check

- [ ] The application starts on `scrAccueil` with no red error.
- [ ] The simulated user's name shows, the balance too.
- [ ] Choosing "Sophie Martin" makes the **À valider** button appear;
      choosing "Jean Dupont" makes it disappear.
- [ ] `lblNbJours` shows 4 for 21 → 25 December 2026 (Christmas excluded).
- [ ] On `scrMesDemandes`, Marc's pre-loaded request does not appear
      (different requester); as Marc, it shows under "Validées" with its
      history.

---

## Gate C — `FLX-01 Soumission`

Create the flow: <https://make.powerautomate.com> → **Create** → **Instant
cloud flow** → trigger **Power Apps (V2)** → one **Text** input.
Name the flow `FLX-01 Soumission`.

The logical names below assume the `crdd2_` prefix. Verify once, then
replace if needed. **Insert trigger tokens with the dynamic content
picker**: internal keys (`text`, `text_1`) are not stable.

| # | Action | Setting |
|---|---|---|
| 1 | Initialize variable `varMessage` | String, `""` |
| 2 | Initialize variable `varRegle` | String, `""` |
| 3 | Initialize variable `varSucces` | Boolean, `false` |
| 4 | **Get a row by ID** `DemandeConge` | ID = `demandeId` token → rename `Demande` |
| 5 | **List rows** `Employe` | filter below, max rows 1 → `Employe` |
| 6 | Compose `EmployeCourant` | `first(outputs('Employe')?['body/value'])` |
| 7 | Compose `Debut` / `Fin` | `outputs('Demande')?['body']?['crdd2_datedebut']` (same for `crdd2_datefin`) |
| 8 | Compose `DateMin` | `if(equals(outputs('Demande')?['body']?['crdd2_typeconge'], 2), formatDateTime(addDays(utcNow(), -5), 'yyyy-MM-dd'), formatDateTime(utcNow(), 'yyyy-MM-dd'))` |
| 9 | **Condition** `RG-07 date` | `less(formatDateTime(outputs('Debut'), 'yyyy-MM-dd'), outputs('DateMin'))` → yes: `varMessage` = message, `varRegle` = `RG-07` |
| 10 | **Condition** `RG-07 justificatif` | `and(equals(outputs('Demande')?['body']?['crdd2_typeconge'], 2), empty(outputs('Demande')?['body']?['crdd2_justificatif']))` → yes: same |
| 11 | **List rows** `JourFerie` | no filter → `Feries` |
| 12 | **Select** `FeriesTexte` | from `Feries` → `formatDateTime(item()?['crdd2_date'], 'yyyy-MM-dd')` |
| 13 | Compose `Jours` | `range(0, add(div(sub(ticks(outputs('Fin')), ticks(outputs('Debut'))), 864000000000), 1))` |
| 14 | **Select** `JoursOuvres` | from `Jours` → `if(and(greaterOrEquals(dayOfWeek(addDays(outputs('Debut'), item())), 1), lessOrEquals(dayOfWeek(addDays(outputs('Debut'), item())), 5)), formatDateTime(addDays(outputs('Debut'), item()), 'yyyy-MM-dd'), null)` |
| 15 | **Filter array** `JoursRetenus` | from `JoursOuvres` → `and(not(equals(item(), null)), not(contains(body('FeriesTexte'), item())))` |
| 16 | Compose `NbJours` | `max(0.5, sub(length(body('JoursRetenus')), add(if(equals(outputs('Demande')?['body']?['crdd2_demidebut'], true), 0.5, 0), if(equals(outputs('Demande')?['body']?['crdd2_demifin'], true), 0.5, 0))))` |
| 17 | **Condition** `RG-01 positif` | `lessOrEquals(outputs('NbJours'), 0)` → yes: `varMessage` = "La période ne contient aucun jour ouvré.", `varRegle` = `RG-01` |
| 18 | **List rows** `Actives` | RG-03 filter below, 100 rows |
| 19 | **Condition** `RG-03 chevauchement` | `greater(length(outputs('Actives')?['body/value']), 0)` → yes: message citing `crdd2_datedebut` / `crdd2_datefin` of the first element, `varRegle` = `RG-03` |
| 20 | **List rows** `Soldes` | `crdd2_employe eq '<requester>' and crdd2_annee eq <year>` → `Soldes` |
| 21 | Compose `Disponible` | `if(empty(outputs('Soldes')?['body/value']), 0, sub(sub(first(outputs('Soldes')?['body/value'])?['crdd2_joursacquis'], first(outputs('Soldes')?['body/value'])?['crdd2_jourpris']), first(outputs('Soldes')?['body/value'])?['crdd2_joursenattente']))` |
| 22 | **Condition** `RG-02` | `or(empty(outputs('Soldes')?['body/value']), greater(outputs('NbJours'), outputs('Disponible')))` → yes: message (two variants: no entitlement / insufficient, with `formatNumber(...)`), `varRegle` = `RG-02` |
| 23 | **List rows** `Parametres` | `crdd2_cle eq 'CouvertureMinPourcent'` |
| 24 | Compose `Seuil` | `first(outputs('Parametres')?['body/value'])?['crdd2_valeur']` |
| 25 | **List rows** `Employes` (effectif) | `crdd2_service eq '<service>' and crdd2_actif eq 1` → `Effectif` |
| 26 | Compose `EffectifNb` | `length(outputs('Effectif')?['body/value'])` |
| 27 | **Select** `EmailsService` | from `Effectif` → `concat('crdd2_demandeur eq ''', item()?['crdd2_email'], '''')` |
| 28 | Compose `ClauseEmails` | `concat('(', join(body('EmailsService'), ' or '), ')')` |
| 29 | **Apply to each** `Jours` | → conditions, read and test below |

Inside the loop, three nested conditions, then the read and the test:

```text
Condition « message vide »      : empty(variables('varMessage'))
  Condition « jour ouvré »      : and(greaterOrEquals(dayOfWeek(addDays(outputs('Debut'), item())),1),
                                       lessOrEquals(dayOfWeek(addDays(outputs('Debut'), item())),5))
    Condition « pas férié »     : not(contains(body('FeriesTexte'),
                                       formatDateTime(addDays(outputs('Debut'), item()), 'yyyy-MM-dd')))
      List rows `Absents`       : crdd2_statut eq 4
                                    and crdd2_datedebut le '<day>'
                                    and crdd2_datefin ge '<day>'
                                    and <ClauseEmails>
      Condition « couverture »  : less(
                                     div(mul(sub(outputs('EffectifNb'), add(length(outputs('Absents')?['body/value']), 1)), 100),
                                         outputs('EffectifNb')),
                                     outputs('Seuil'))
```

The `<day>` injected into the filter is
`formatDateTime(addDays(outputs('Debut'), item()), 'yyyy-MM-dd')`.
On insufficient coverage, set `varMessage` with the day, the absent count,
the headcount and the rate, and `varRegle` = `RG-05`. The "empty message"
condition at the loop head guarantees only the **first** violated rule is
reported.

After the loop:

| # | Action | Setting |
|---|---|---|
| 30 | **List rows** `AbsenceManager` | `crdd2_demandeur eq '<manager>' and crdd2_statut eq 4 and crdd2_datedebut le '<end>' and crdd2_datefin ge '<start>'` |
| 31 | Compose `Valideur` | `if(empty(outputs('EmployeCourant')?['crdd2_manageremail']), 'RH', if(greater(length(outputs('AbsenceManager')?['body/value']), 0), if(empty(outputs('EmployeCourant')?['crdd2_suppleantemail']), 'RH', outputs('EmployeCourant')?['crdd2_suppleantemail']), outputs('EmployeCourant')?['crdd2_manageremail']))` |
| 32 | Compose `ValideurFinal` | `if(equals(outputs('Valideur'), outputs('Demande')?['body']?['crdd2_demandeur']), 'RH', outputs('Valideur'))` |
| 33 | **Condition** `Aucune erreur` | `empty(variables('varMessage'))` |

**Yes** branch (write order matters):

> On a choice column, the Dataverse connector expects the **integer
> value**. Safest: pick the option in the action's drop-down (it writes the
> integer), don't type the label. For a computed value, switch the field
> to expression mode.

1. **Update a row** `DemandeConge`: `Statut` = Soumise,
   `ValideurN1` = `outputs('ValideurFinal')`, `NbJours` = `outputs('NbJours')`.
2. **Update a row** `SoldeConge`: `JoursEnAttente` =
   `add(first(outputs('Soldes')?['body/value'])?['crdd2_joursenattente'], outputs('NbJours'))`.
3. **Add a row** `HistoriqueValidation`: linked request via the picker,
   `Etape` = 0, `Decideur` = requester, `Decision` = Soumise,
   `DateDecision` = `utcNow()`, `Commentaire` = `"Soumission"`.
4. **Set variable** `varSucces` = `true`, `varMessage` =
   `concat('Demande soumise. Valideur : ', outputs('ValideurFinal'))`.

**No** branch: nothing to do, `varMessage` is already set.

Finally:

| # | Action | Setting |
|---|---|---|
| 34 | **Respond to Power Apps or flow** | Body: `succes` = `variables('varSucces')`, `message` = `variables('varMessage')`, `regle` = `variables('varRegle')` |

OData filters to copy:

```text
// Requester's Employe row
crdd2_email eq '<requester>'

// RG-03 — active overlapping requests
crdd2_demandeur eq '<requester>'
and crdd2_demandecongeid ne <request id>
and (crdd2_statut eq 2 or crdd2_statut eq 3 or crdd2_statut eq 4)
and crdd2_datedebut le '<end>'
and crdd2_datefin ge '<start>'
```

The primary key name (`crdd2_demandecongeid`) is read in `DemandeConge` →
**Columns** → the `DemandeConge` column. If the filter is refused, remove
the `ne` clause: the overlap test then also covers the request itself,
which is still `Brouillon` and therefore excluded by the status filter.

### C.1 Gate exit check

`btnSoumettre` → `'FLX-01 Soumission'.Run(locDemande.DemandeCongeId)`.
Test four cases, in this order:

| Case | Expected |
|---|---|
| Jean, 21 → 25 December | success, `NbJours` = 4, `ValideurN1` = sophie, `JoursEnAttente` = 4 |
| Jean, start date yesterday | refusal RG-07 (even if the request overlaps) |
| Leila, 21 → 25 December | refusal RG-02, "2 disponible(s)" |
| Fatima, 21 → 23 December | refusal RG-05, "2 absents sur 3 (33 %)" |

---

## Gate D — `FLX-02 Circuit`

Same trigger, **four** text inputs: `demandeId`, `action`, `appelant`,
`commentaire`. Name the flow `FLX-02 Circuit`.

| # | Action | Setting |
|---|---|---|
| 1 | Initialize `varSucces` / `varMessage` | `false` / `""` |
| 2 | Compose `P_action` | `action` token (dynamic content picker) |
| 3 | Compose `P_appelant` | `appelant` token |
| 4 | Compose `P_commentaire` | `commentaire` token |
| 5 | **Get a row by ID** `DemandeConge` | `demandeId` token → `Demande` |
| 6 | Compose `Statut` | `outputs('Demande')?['body']?['crdd2_statut']` |
| 7 | Compose `TransitionOk` | see below |
| 8 | **List rows** `Utilisateur` | `crdd2_email eq '@{outputs('P_appelant')}'` → `Utilisateur` |
| 9 | Compose `RoleAppelant` | `if(empty(outputs('Utilisateur')?['body/value']), 0, first(outputs('Utilisateur')?['body/value'])?['crdd2_role'])` |
| 10 | Compose `Autorise` | see below |
| 11 | Compose `RefusSansMotif` | `and(startsWith(outputs('P_action'), 'Refus'), empty(trim(outputs('P_commentaire'))))` |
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

**No** branch — one message, chosen in this order:

```text
if(not(outputs('TransitionOk')),
   concat('Action ', outputs('P_action'), ' impossible : la demande est à l''état ',
          outputs('Demande')?['body']?['crdd2_statut@OData.Community.Display.V1.FormattedValue'], '.'),
   if(not(outputs('Autorise')),
      'Vous n''êtes pas le valideur désigné de cette demande.',
      'Un motif est obligatoire pour refuser.'))
```

**Yes** branch. Same rule as in `FLX-01`: choice columns (`Statut`,
`Decision`) expect the integer value; pick it in the action's drop-down or
switch the field to expression mode.

| # | Action | Setting |
|---|---|---|
| 13 | Compose `NouveauStatut` | `if(equals(outputs('P_action'), 'ValidationN1'), 3, if(equals(outputs('P_action'), 'ValidationRH'), 4, if(startsWith(outputs('P_action'), 'Refus'), 5, 6)))` |
| 14 | **Update a row** `DemandeConge` | `Statut` = `outputs('NouveauStatut')`, `Commentaire` = `outputs('P_commentaire')`. If `FLX-03` is installed (Gate F.3): on `ValidationN1`/`ValidationRH`, also set `NbRelances` = 0 and `DerniereRelance` = `utcNow()` — the new level's reminder delay starts at the decision |
| 15 | **List rows** `Soldes` | `crdd2_employe eq '<requester>' and crdd2_annee eq <year of DateDebut>` |
| 16 | Compose `DeltaAttente` | `if(or(equals(outputs('P_action'), 'ValidationRH'), startsWith(outputs('P_action'), 'Refus')), neg(outputs('Demande')?['body']?['crdd2_nbjours']), if(and(equals(outputs('P_action'), 'Annulation'), equals(outputs('Statut'), 2)), neg(outputs('Demande')?['body']?['crdd2_nbjours']), 0))` |
| 17 | Compose `DeltaPris` | `if(equals(outputs('P_action'), 'ValidationRH'), outputs('Demande')?['body']?['crdd2_nbjours'], 0)` |
| 18 | **Update a row** `SoldeConge` | `JoursEnAttente` = `add(first(outputs('Soldes')?['body/value'])?['crdd2_joursenattente'], outputs('DeltaAttente'))`, `JoursPris` = `add(first(outputs('Soldes')?['body/value'])?['crdd2_jourpris'], outputs('DeltaPris'))` |
| 19 | **Add a row** `HistoriqueValidation` | `Etape` = `if(equals(outputs('P_action'), 'ValidationN1'), 1, if(equals(outputs('P_action'), 'ValidationRH'), 2, if(equals(outputs('P_action'), 'Annulation'), 0, 1)))`, `Decision` = `if(startsWith(outputs('P_action'), 'Refus'), Refusee, if(equals(outputs('P_action'), 'Annulation'), Annulee, Validee))`, `Decideur` = `outputs('P_appelant')` |
| 20 | **Respond to Power Apps or flow** | `succes` = true, `message` = `concat('Décision enregistrée : ', outputs('P_action'))`, `demande` = step 14 output |

> **Guardrail.** Before step 18, add a condition
> `greaterOrEquals(first(outputs('Soldes')?['body/value'])?['crdd2_joursenattente'], neg(outputs('DeltaAttente')))`.
> If false, request and balance have diverged: do not write, and return
> "Solde incohérent, prévenez les RH." A refusal beats a negative balance.

### D.1 Gate exit check

| Case | Expected |
|---|---|
| Sophie validates Jean's request | `ValideeN1`, history step 1 |
| Nadia (RH) validates | `ValideeRH`, `JoursPris` 10 → 14, `JoursEnAttente` 4 → 0 |
| Nadia tries to validate a still-`Soumise` request | refusal "Action impossible…" |
| Jean cancels a `Brouillon` request | `Annulee`, balance unchanged |
| Sophie refuses without a comment | refusal, comment mandatory |

---

## Gate E — Express acceptance test and rehearsal

Seven checks, in this order, stopwatch in hand. If one breaks, fix it
**before** rehearsing the next.

1. Home as Jean: balance 20, no requests.
2. Jean submits 21 → 25 December: "Demande soumise", balance 16.
3. Sophie: the request appears at level 1; validate.
4. Nadia: the request appears at level 2; validate.
5. Jean: the request is "Validée RH", history shows both steps.
6. Leila submits 21 → 25: refusal RG-02 with both numbers.
7. Fatima submits 21 → 23: refusal RG-05 with the day and the rate.

---

## Gate F — After the demonstration

Five independent workstreams, in this order.

### F.1 `scrMesDemandes` — history and cancellation (~35 min)

> Built from Gate B (§B.6ter) for the rehearsal; this section remains the
> detailed reference if a point must be revisited afterwards.

Insert a blank screen, rename it `scrMesDemandes`. On `scrAccueil`, check
the `btnMesDemandes` button (`Text` = "Mes demandes", `OnSelect` =
`Navigate(scrMesDemandes, ScreenTransition.Fade)`) and only now — the
screen exists — wire `galDemandesEnCours.OnSelect`
(`Set(locDemandeCourante, ThisItem); Navigate(scrMesDemandes, ScreenTransition.Fade)`):
before the screen exists, that formula is a permanent red error.

| Control | Type | Property | Value |
|---|---|---|---|
| `btnRetourMesDemandes` | Button | OnSelect | `Back()` |
| `segStatut` | **Radio** | Items | `["Toutes", "En cours", "Validées", "Refusées"]` |
| | | Default | `"Toutes"` |
| | | OnChange | `Set(locFiltreStatut, segStatut.Selected.Value)` |
| `galDemandes` | Vertical gallery | Items | formula below |
| `lblType` (gallery) | Label | Text | `ThisItem.TypeConge` |
| `lblDates` | Label | Text | `Text(ThisItem.DateDebut, "dd/mm/yyyy") & " → " & Text(ThisItem.DateFin, "dd/mm/yyyy")` |
| `lblNbJours` | Label | Text | `Text(ThisItem.NbJours, "0.0") & " j"` |
| `lblStatut` | Label | Text | `ThisItem.Statut` |
| `conDetail` | Vertical container | Visible | `varDetailVisible` |
| `lblDetailMotif` | Label | Text | `locDemandeCourante.Motif` |
| `lblDetailPeriode` | Label | Text | same dates as `lblDates`, on `locDemandeCourant` |
| `lblDetailCommentaire` | Label | Text | specification §3 |
| `galHistorique` | Vertical gallery | Items | specification §3 |
| `lblHistDecision` (gallery) | Label | Text | `ThisItem.Decision & " · " & Text(ThisItem.DateDecision, "dd/mm/yyyy hh:mm")` |
| `btnAnnuler` | Button | Visible | `!IsBlank(locDemandeCourante) && locDemandeCourante.Statut in ["Brouillon", "Soumise"]` |
| | | OnSelect | specification §4 |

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

> **Trap.** Do **not** reset `locDemandeCourante` to blank in `OnVisible`:
> `galDemandesEnCours.OnSelect` sets it **before** `Navigate`, i.e. before
> `scrMesDemandes.OnVisible` — the detail would be erased on arrival.
> Reset the filter and visibility, never the selection.

**Exit check.** Jean: his validated request appears under "Validées", the
history shows three lines (Soumise, Validation N1, Validation RH). Create a
request, cancel it from this screen: status Annulée, and Jean's balance
regains the reserved days.

### F.2 `scrSoldes` — RH view and adjustment (~40 min)

Insert a blank screen `scrSoldes`. On `scrAccueil`, `btnSoldes.OnSelect` =
`Navigate(scrSoldes, ScreenTransition.Fade)` (its `Visible` is already
`varEstRH`, Gate B). Add to the existing `App.OnStart`:

```powerapps
ClearCollect(colAnnees, { Value: 2025 }, { Value: 2026 }, { Value: 2027 })
```

| Control | Type | Property | Value |
|---|---|---|---|
| `btnRetourSoldes` | Button | OnSelect | `Back()` |
| `lblTitreSoldes` | Label | Text | `"Soldes — exercice " & drpAnnee.Selected.Value` |
| `drpAnnee` | Drop down | Items | `colAnnees` |
| | | Default | `LookUp(colAnnees, Value = varAnneeCourante)` |
| `drpService` | Drop down | Items | `ForAll(Distinct(Employes, Service), { Value: Result })` |
| `txtRecherche` | Text input | | |
| `galSoldes` | Vertical gallery | Items | projection, specification §3 |
| `lblEmploye` | Label | Text | `ThisItem.NomComplet` |
| `lblServiceEmploye` | Label | Text | `ThisItem.Service` |
| `lblAcquis` / `lblPris` / `lblEnAttente` / `lblDisponible` | Labels | Text | `Text(ThisItem.Acquis, "0.0")` etc.; available: specification §3 |
| `barDisponible` | Rectangle | Width | specification §3 |
| `conAjustement` | Vertical container | Visible | `!IsBlank(galSoldes.Selected.Email)` |
| `lblAjustEmploye` | Label | Text | `galSoldes.Selected.NomComplet` |
| `numNouveauxDroits` | **Number (modern)** | Default | `galSoldes.Selected.Acquis` |
| `lblEcart` | Label | Text / Color | specification §4 |
| `txtMotifAjustement` | Text input | Mode | Multiline |
| `btnEnregistrerAjustement` | Button | DisplayMode / OnSelect | specification §4 |

`numNouveauxDroits` must be the **modern Number** control (Insert → Modern
controls): its `Value` property is numeric. With a classic `TextInput`,
`Value` is text and every comparison in specification §4 fails silently.

```powerapps
// scrSoldes.OnVisible — role guard (2nd barrier, after the hidden button)
If(
    !varEstRH,
    Notify("Cet écran est réservé aux ressources humaines.", NotificationType.Error);
    Back()
);

// galSoldes.OnSelect
Reset(txtMotifAjustement);
Reset(numNouveauxDroits)
```

**Exit check.** Nadia: 9 rows for 2026, Leila shown at 2 days (orange).
Adjust Jean 30 → 32 with a reason → available 18 after the demo circuit.
Try 15 while Jean has 14 taken + 0 pending after the demo: the button stays
disabled (the `pris + attente` guard) — expected behaviour, not a bug.

### F.3 `FLX-03 Relance et escalade` (~45 min)

Prerequisite: first apply the step-14 tweak to `FLX-02`
(`NbRelances` = 0 and `DerniereRelance` = `utcNow()` on a validation).
Create a **Recurrence** flow (daily at 08:00), name it
`FLX-03 Relance et escalade`. Specification:
[`../powerautomate/specs/FLX-03-relance.md`](../powerautomate/specs/FLX-03-relance.md).

| # | Action | Setting |
|---|---|---|
| 1 | **List rows** `Parametre` | `crdd2_cle eq 'DelaiRelanceHeures'` → `ParamDelai` |
| 2 | **Compose** `Delai` | `int(coalesce(first(outputs('ParamDelai')?['body/value'])?['crdd2_valeur'], 48))` |
| 3 | **List rows** `Parametre` | `crdd2_cle eq 'NbRelancesMax'` → `ParamMax` |
| 4 | **Compose** `NbMax` | `int(coalesce(first(outputs('ParamMax')?['body/value'])?['crdd2_valeur'], 2))` |
| 5 | **List rows** `DemandeConge` | `crdd2_statut eq 2 or crdd2_statut eq 3`, max 500 → `EnAttente` |
| 6 | Initialize `varRelances` / `varEscalades` / `varIgnorees` | integers, 0 |

In **Apply to each** `EnAttente`:

| # | Action | Setting |
|---|---|---|
| 7 | **Get a row by ID** `DemandeConge` | ID = `item()?['crdd2_demandecongeid']` (name to verify, §B.7) → `DemandeRelue` |
| 8 | **Compose** `Reference` | `coalesce(outputs('DemandeRelue')?['body']?['crdd2_derniererelance'], outputs('DemandeRelue')?['body']?['createdon'])` |
| 9 | **Compose** `Anciennete` | `div(sub(ticks(utcNow()), ticks(outputs('Reference'))), 36000000000)` |
| 10 | **Compose** `NbRel` | `int(coalesce(outputs('DemandeRelue')?['body']?['crdd2_nbrelances'], 0))` |
| 11 | **Compose** `ValideurCourant` | `if(equals(outputs('DemandeRelue')?['body']?['crdd2_statut'], 2), outputs('DemandeRelue')?['body']?['crdd2_valideurn1'], 'RH')` |
| 12 | **Condition** `DelaiDepasse` | `greaterOrEquals(outputs('Anciennete'), outputs('Delai'))` |

**Yes** branch → **Condition** `EncoreDesRelances`:
`less(outputs('NbRel'), outputs('NbMax'))`.

- **Yes (reminder)**:
  1. **Update a row** `DemandeConge` (ID from step 7):
     `NbRelances` = `add(outputs('NbRel'), 1)`, `DerniereRelance` = `utcNow()`.
  2. **Add a row** `HistoriqueValidation`: request = step-7 ID,
     `Etape` = `if(equals(outputs('DemandeRelue')?['body']?['crdd2_statut'], 2), 1, 2)`,
     `Decideur` = `outputs('ValideurCourant')`, `Decision` = Relance (4),
     `DateDecision` = `utcNow()`,
     `Commentaire` = `concat('Relance ', add(outputs('NbRel'), 1), '/', outputs('NbMax'))`.
  3. **Increment variable** `varRelances` (+1).
  4. *Email: action disabled in demonstration (no `@demo.local` mailbox).
     The reminder is traced by step 2; re-enable sending when accounts have
     mailboxes.*
- **No (escalation)**:
  1. **Add a row** `HistoriqueValidation`: same fields, `Commentaire` =
     `concat('Escalade RH après ', outputs('NbMax'), ' relance(s) sans décision. Valideur : ', outputs('ValideurCourant'))`.
  2. **Increment variable** `varEscalades`.

**No** branch of `DelaiDepasse`: **Increment variable** `varIgnorees`.

After the loop:

| # | Action | Setting |
|---|---|---|
| 13 | **Compose** `CompteRendu` | `concat('Relances : ', variables('varRelances'), ' · Escalades : ', variables('varEscalades'), ' · Ignorées : ', variables('varIgnorees'), ' · délai ', outputs('Delai'), ' h · max ', outputs('NbMax'))` |

**Exit check (flow demo).** Set `DelaiRelanceHeures` to `0` in
`Parametre`, run the flow manually (*Run*), re-read Jean's Soumise request:
`NbRelances` = 1, one Relance line in history. Run again: 2. A third time:
escalation, no further reminder. Restore the delay to 48. This is exactly
the manipulation in the specification (§5) — three manual runs stand in
for six days.

### F.4 `FLX-04 Synchronisation des soldes` (~35 min)

**Recurrence** flow (daily at 06:00), name `FLX-04 Synchronisation`.
Specification: [`../powerautomate/specs/FLX-04-synchronisation.md`](../powerautomate/specs/FLX-04-synchronisation.md).
Mission 1 (entitlements from Business Central): in demonstration, the
source read is Dataverse itself — the HTTP action to
`/api/erpigl5/conges/v1.0/droits` is only wired when a BC environment
exists (see spec §7). Mission 2 (repairing the reserved amount) really runs.

| # | Action | Setting |
|---|---|---|
| 1 | **Compose** `AnneeCourante` | `int(formatDateTime(utcNow(), 'yyyy'))` |
| 2 | **List rows** `SoldeConge` | `crdd2_annee eq @{outputs('AnneeCourante')}` → `Soldes` |
| 3 | Initialize `varCorrigees` / `varOK` / `varSomme` | integers 0; `varSomme` float 0.0 |

In **Apply to each** `Soldes`:

| # | Action | Setting |
|---|---|---|
| 4 | **Compose** `SoldeId` / `SoldeEmploye` / `SoldeAnnee` / `Constate` | `item()?['crdd2_soldecongeid']` (name to verify) / `item()?['crdd2_employe']` / `item()?['crdd2_annee']` / `item()?['crdd2_joursenattente']` |
| 5 | **Set variable** `varSomme` | 0 (reset per balance) |
| 6 | **List rows** `DemandeConge` | `crdd2_demandeur eq '<SoldeEmploye>' and (crdd2_statut eq 2 or crdd2_statut eq 3)` → `Actives` |
| 7 | **Filter array** `AnneeOk` | from `Actives` → `equals(int(left(formatDateTime(item()?['crdd2_datedebut'], 'yyyy-MM-dd'), 4)), outputs('SoldeAnnee'))` |
| 8 | **Apply to each** `AnneeOk` | **Increment variable** `varSomme` by `item()?['crdd2_nbjours']` |
| 9 | **Condition** `Ecart` | `not(equals(outputs('Constate'), variables('varSomme')))` |

Step 7: the attribution year is that of `DateDebut` (a request filed in
December for January counts on the next year) — see spec §5, including the
parentheses trap in step 6's filter.

**Yes** branch:
1. **Update a row** `SoldeConge` (ID = `outputs('SoldeId')`):
   `JoursEnAttente` = `variables('varSomme')`.
2. **Increment variable** `varCorrigees`.
3. **Compose** `EcartJournal` =
   `concat('ECART ', outputs('SoldeEmploye'), ' ', outputs('SoldeAnnee'), ' attendu ', variables('varSomme'), ' constaté ', outputs('Constate'), ' (corrigé)')`.

**No** branch: **Increment variable** `varOK`.

After the loop: **Compose** `CompteRendu` =
`concat('Corrigées : ', variables('varCorrigees'), ' · Conforme : ', variables('varOK'))`.

**Exit check (T-27).** Hand-edit Jean's `JoursEnAttente` (value 99) in
Dataverse, run the flow manually: the value is restored to the real sum of
in-flight requests, `varCorrigees` = 1. Run a second time: 0 corrections.
The flow is idempotent by construction (spec §8).

### F.5 Partitioning by Dataverse security roles (~30 min, administrator required)

To do **after** the demonstration: it requires an environment administrator
and real accounts — `@demo.local` accounts cannot carry a security role.

1. Power Platform admin center → the environment → **Settings** →
   **Security** → **Security roles** → *New*.
2. Three roles, **table** privileges (organization / business-unit /
   user level is set per privilege):

| Dataverse role | DemandeConge | SoldeConge | HistoriqueValidation | Employe / Parametre / JourFerie |
|---|---|---|---|---|
| Congés — Employé | Create, Read (owner), Write (owner) | Read (owner) | Read (owner) | Read (organization) |
| Congés — Manager | Read (organization) | Read (organization) | Read (organization) | Read (organization) |
| Congés — RH | All | All (+ Create) | Create, Read | All |

3. Assign each role to the corresponding real users
   (**Security → Users**).

> **Limit to know before promising anything.** Dataverse's "owner" level
> rests on the row's *Owner* field — but `DemandeConge` identifies the
> requester by **text** (`Demandeur`), not by a user lookup. With a single
> real creator account, every row shares the same owner: line-level
> partitioning cannot rest on it. That is why it is deferred (see "What is
> not demonstrated") and why the app already filters by
> `Demandeur = varEmailActif`. Making it watertight would require either a
> lookup column to the system user, or teams with shared views — a separate
> workstream, scenarios T-28 to T-31 of the acceptance plan.

Instead of fine partitioning, Gate F therefore delivers: application-level
filtering by identity (Gates B and F.1), a role guard on opening
`scrSoldes` (F.2), and authority verification **flow-side** (`FLX-02`,
Gate D) — which, that one, works even in demo mode.

---

## Demonstration script (8 minutes)

| Time | Action | What to say |
|---|---|---|
| 0:00 | Open the app on Jean's home | "One application, three roles, a single data model." |
| 0:40 | Show the **MODE DÉMONSTRATION** selector | "The dataset accounts are fictitious: this selector changes the presented identity, never the rights. Verification stays server-side." |
| 1:00 | Jean submits 21 → 25 December | "Four days, not five: Christmas is a public holiday. The preview and the flow run the same calculation." |
| 2:00 | Switch to Leila, submit the same dates | "Refusal: only two days of balance. The message gives both numbers." |
| 2:40 | Switch to Fatima, submit 21 → 23 | "Refusal: two absentees out of three in Comptabilité, 33% for a 50% minimum." |
| 3:20 | Switch to Sophie | "Level 1 only sees requests addressed to her by name — that is what makes substitution work." |
| 4:00 | Validate | "Status becomes Validée N1, history is written." |
| 4:30 | Switch to Nadia | "Level 2 sees nothing before level 1: the circuit cannot be short-circuited." |
| 5:00 | Validate | "Days leave pending and become taken: 14 taken, balance 16." |
| 5:40 | Back to Jean | "The employee sees his validated request and the full history." |
| 6:20 | Open `FLX-01` run history | "Every refusal is motivated by a named rule, not a generic message." |
| 7:00 | Open the Dataverse model | "Seven tables, constrained choices, an append-only journal." |
| 7:40 | Conclusion | "The process is complete; fine partitioning, scheduled reminders and the Business Central mode remain." |

## What is not demonstrated, and why

Say it yourself before being asked:

- **Dataverse role partitioning (T-28 to T-31).** It requires several real
  accounts and configured teams. The model and scenarios are written; the
  demonstration uses an explicit mode instead.
- **Scheduled reminders and synchronisation (FLX-03, FLX-04).** Specified
  and testable, built after the critical path.
- **AL extension.** Written, never compiled: no Business Central
  environment is reachable from this tenant (see ADR-001). It is presented
  as the target mode, not as executed code.
- **Email notifications.** Fictitious accounts have no mailbox;
  notifications are written to the execution journal, and a single action
  is to be re-enabled the day a mailbox exists.

These four points are **choices**, not oversights. The difference shows in
how they are announced.
