# 11 — Prompt pack Copilot (génération des écrans)

Objectif : laisser Copilot générer la **structure** des écrans (mise en page,
contrôles, galeries liées aux tables), puis coller les formules exactes du
[`09-guide-de-construction.md`](09-guide-de-construction.md) par-dessus.
Copilot ne produit ni le modèle d'identité (`varEmailActif`), ni les appels
aux flux — ces parties restent manuelles et sont listées en §4.

> Les prompts sont en **anglais** : Copilot produit de meilleurs résultats en
> anglais (limitation documentée pour Power Fx Copilot), et le portail
> affiche l'interface en anglais sur la plupart des tenants.

---

## 1. Avant de générer

1. Les 7 tables existent déjà avec leurs données (porte A terminée) —
   **ne pas laisser Copilot créer ses propres tables**. S'il propose un
   modèle de données généré, refuser / repartir d'une application vierge.
2. `make.powerapps.com` → **Create** → **App** → **Blank** → **Tablet**.
   Nommer l'application `CongesAbidi`.
3. **Data** (panneau de droite) → **Add data** → Dataverse → sélectionner
   les 7 tables existantes. **Relever les noms exacts affichés** dans le
   volet des données (noms pluriels) : ce sont eux que les formules du guide
   doivent utiliser — s'ils diffèrent (ex. `DemandeConges` vs
   `DemandesConges`), corriger le guide, pas les écrans générés.
4. Ouvrir le panneau **Copilot** (icône en haut à droite de Studio).

## 2. Prompt maître (à coller en premier)

```text
Build a tablet canvas app named CongesAbidi for a leave-request management
system, using ONLY the existing Dataverse tables I already connected
(DemandeConge, SoldeConge, Employe, Utilisateur, Parametre, JourFerie,
HistoriqueValidation). Do not create new tables.

Three screens, exactly named scrAccueil, scrNouvelleDemande, scrValidation.

Screen scrAccueil (home dashboard):
- Title label "Mes congés"
- Labels for the signed-in user's full name and role
- A large balance display section: "Solde disponible" with the value and a
  detail line "Acquis · Pris · En attente"
- Action buttons: "Nouvelle demande", "Mes demandes", "À valider", "Soldes"
- A vertical gallery of the current user's leave requests showing type,
  period (start to end dates) and status
- A demo-mode area at the top: a yellow banner container (only visible in
  demo mode), a dropdown to select a demo account, and a "Revenir à mon
  compte" button
- A tiny invisible 1x1 button named btnInit at the top-left corner

Screen scrNouvelleDemande:
- A dropdown for leave type, two date pickers (start/end), two checkboxes
  for half-days, a multi-line text box for the reason, an attachment
  control for a justification file (visible only for sick leave), labels
  showing the computed number of working days and the projected remaining
  balance, an error label (hidden by default), and a Submit button

Screen scrValidation:
- A vertical gallery queue of requests awaiting a decision, showing
  requester, period, number of days, waiting time and level
- A details area: requester's balance, a multi-line comment box, and
  Validate / Refuse buttons

Important design rules:
- Buttons must NEVER write the request status directly. Submit and
  Validate/Refuse buttons are placeholders that will later call Power
  Automate flows named "FLX-01 Soumission" and "FLX-02 Circuit".
- Use the exact control names from the guide: btnInit, drpModeDemo,
  btnQuitterDemo, galDemandesEnCours, dpDateDebut, dpDateFin,
  chkDemiDebut, chkDemiFin, txtMotif, attJustificatif, lblNbJours,
  lblSoldeProjete, lblErreur, btnSoumettre, galFile, txtCommentaire,
  btnValider, btnRefuser.
- Leave all formula bars empty or with simple placeholder text where a
  calculation is needed — I will paste the exact formulas afterwards.
```

## 3. Prompts de retouche (un par écran, si le rendu est incomplet)

**Accueil :**
```text
On scrAccueil, add a horizontal container at the very top (yellow fill
#FFF4CE) that is hidden by default. Inside it: a label, a dropdown named
drpModeDemo and a button named btnQuitterDemo with text "Revenir à mon
compte". Below it, keep the title, user name and role labels, the balance
section, the four action buttons, and the vertical gallery bound to the
DemandeConge table filtered by the current user.
```

**Nouvelle demande :**
```text
On scrNouvelleDemande, arrange the form vertically: leave-type dropdown,
start date picker with a "Demi-journée au début" checkbox beside it, end
date picker with a "Demi-journée à la fin" checkbox, multi-line reason
text box, attachments control named attJustificatif (modern Attachments
control, max 1 file), then two labels lblNbJours and lblSoldeProjete, a
red error label lblErreur hidden by default, and a Submit button pinned
at the bottom.
```

**Validation :**
```text
On scrValidation, left side: vertical gallery galFile bound to the
DemandeConge table. Right side: a details column with the requester's
balance label, a multi-line comment box named txtCommentaire, and two
buttons btnValider and btnRefuser side by side. Add a back button and a
title "À valider" at the top.
```

## 4. Après génération — corrections obligatoires

Copilot produit une ébauche. **Rien de ce qui suit n'est optionnel** — c'est
le passage de l'ébauche à l'application du guide (porte B) :

- [ ] Renommer les écrans : `scrAccueil`, `scrNouvelleDemande`, `scrValidation`.
- [ ] Renommer les contrôles selon le guide (`btnInit` 1×1, `drpModeDemo`, …).
- [ ] Coller `App.OnStart` (guide §B.2) — préchargement des fériés + comptes démo.
- [ ] Coller `btnInit.OnSelect` (§B.3) et `scrAccueil.OnVisible = Select(btnInit)`.
- [ ] Coller les formules de propriétés de §B.4 (`Items` des galeries,
      `Visible` des boutons, couleurs du solde, `OnChange` du sélecteur démo).
- [ ] Coller `lblNbJours.Text` (RG-01, §B.5), `btnSoumettre.DisplayMode` et
      `btnSoumettre.OnSelect` (spec `02-nouvelle-demande.md` §5) — **en vérifiant
      dans les suggestions** le nom réel du champ identifiant
      (`locDemande.` → liste) et les noms pluriels des tables (§B.7 du guide).
- [ ] Coller `galFile.Items`, `scrValidation.OnVisible` et les deux `OnSelect`
      (§B.6 + spec `04-validation.md` §4).
- [ ] Supprimer **toute** formule générée qui écrit directement un statut
      (`Patch(... Statut ...)` dans un bouton) : l'écran ne décide jamais.
- [ ] Si Copilot a créé des tables/boutons supplémentaires : supprimer les
      tables générées (ne garder que les 7 tables du projet) et les écrans
      en double.

## 5. Limites connues de cette voie

- Copilot génère une **structure**, pas la logique métier (identité démo,
  RG-01, appels FLX-01/FLX-02 à 4 arguments) : d'où la liste §4.
- Les noms de tables/colonnes générés divergent facilement du modèle ;
  d'où l'étape « relever les noms exacts » (§1.3) **avant** de coller les
  formules.
- Power Fx Copilot exige un environnement en région US et des variables
  déjà déclarées ; il ne créera pas `varEmailActif` lui-même.
- Si le résultat coûte plus cher en retouches que la construction manuelle
  du guide §B (~75 min), repartir du guide directement — c'est le chemin de
  référence, pas un échec.
