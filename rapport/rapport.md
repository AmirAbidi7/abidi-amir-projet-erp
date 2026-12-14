# Gestion des congés et absences — Rapport de projet

**Projet individuel — module ERP**
Auteur : Amir Abidi
Dépôt : `abidi-amir-projet-erp` (organisation `ERP-IGL5`)

> **Source de ce document.** Ce rapport est rédigé en Markdown ; il s'exporte en
> PDF avec `pandoc rapport.md -o rapport.pdf` (ou par copier-coller dans Word).
> Les sections qui dépendent de l'exécution réelle des tests sont marquées
> `[RECETTE]` et doivent être remplies **après** passage des scénarios — ne
> jamais les remplir par anticipation.

---

## 1. Introduction et contexte

Une entreprise reçoit chaque semaine des demandes de congé par courriel ou
verbalement : le manager ne sait pas toujours qui est absent, les RH
reconstituent les soldes à la main dans un tableur, et rien n'empêche un
employé de poser trois demandes sur les mêmes jours de droits. Le projet
automatise ce processus de bout en bout sur la pile Microsoft 365 Power
Platform : dépôt de la demande, contrôles automatiques, circuit de validation
à deux niveaux (manager puis RH), mise à jour des soldes et journalisation
complète.

Le sujet impose trois propriétés, toutes vérifiables dans la réalisation :

- **un processus de gestion complet**, de la saisie au solde débité, avec un
  cycle de vie à six états ;
- **au moins deux rôles** — le projet en compte trois : Employé, Manager, RH ;
- **une logique de validation** — sept règles métier (RG-01 à RG-07), dont
  deux exigent un véritable calcul : la couverture minimale du service et la
  suppléance du manager absent.

## 2. Expression du besoin

Voir [`docs/01-cahier-des-charges.md`](../docs/01-cahier-des-charges.md) pour
le périmètre, les acteurs et les exigences fonctionnelles (EF) et non
fonctionnelles (ENF) numérotées, et
[`docs/02-cas-utilisation.md`](../docs/02-cas-utilisation.md) pour les dix cas
d'utilisation. Le processus métier est modélisé en BPMN dans
[`docs/03-processus-bpmn.md`](../docs/03-processus-bpmn.md) : quatre couloirs
(Employé, Manager, RH, Système), le cycle de vie complet de la demande et les
délais de relance.

## 3. Modèle de données

Sept tables Dataverse ([`docs/04-modele-donnees.md`](../docs/04-modele-donnees.md)) :

| Table | Rôle |
|---|---|
| `DemandeConge` | La demande et son cycle de vie (6 états) |
| `SoldeConge` | Droits par employé et par exercice (acquis / pris / en attente) |
| `Employe` | Référentiel : service, manager, suppléant |
| `Utilisateur` | Rôle applicatif de chaque compte |
| `Parametre` | Seuils modifiables sans redéploiement (couverture, délais) |
| `JourFerie` | Calendrier d'exclusion du calcul en jours ouvrés |
| `HistoriqueValidation` | Journal en ajout seul de chaque décision |

Deux choix de conception méritent d'être signalés :

- **`JoursEnAttente` est une colonne dérivée, jamais saisie.** Sa valeur
  correcte est la somme des demandes en cours ; elle est maintenue par les
  flux à chaque transition et recalculée par `FLX-04` en cas de divergence.
  C'est elle qui empêche de dépenser deux fois le même droit (RG-02).
- **Le validateur N1 est stocké en texte** (adresse électronique ou la valeur
  `RH`), décision documentée dans
  [`ADR-003`](../docs/decisions/ADR-003-valideur-stocke-en-texte.md) : elle
  permet la suppléance nominative sans contrainte de recherche.

## 4. Règles de gestion

Le cœur du projet ([`docs/05-regles-de-gestion.md`](../docs/05-regles-de-gestion.md)) :

| Règle | Énoncé | Où elle s'applique |
|---|---|---|
| RG-01 | Jours ouvrés uniquement (week-end et fériés exclus, demi-journées) | Aperçu Power Fx + `FLX-01` (autorité) |
| RG-02 | Solde disponible suffisant (acquis − pris − en attente) | `FLX-01` |
| RG-03 | Aucun chevauchement avec une demande active | `FLX-01` |
| RG-04 | Validateur = manager, ou suppléant si absent, ou RH ; jamais soi-même | `FLX-01` |
| RG-05 | Couverture minimale du service respectée chaque jour | `FLX-01` (boucle par jour) |
| RG-06 | Transitions d'état autorisées, auteur légitime, motif obligatoire en refus | `FLX-02` |
| RG-07 | Pas de rétroactivité (maladie : tolérance 5 jours, justificatif) | `FLX-01` |

Le principe directeur : **l'écran prévient, le flux décide.** L'application
calcule un aperçu pour guider l'employé, mais chaque règle est revérifiée
côté serveur au moment de l'écriture ; un contournement de l'interface ne
peut donc pas produire une demande invalide.

## 5. Architecture

- **Dataverse** porte le cycle de vie des demandes ([ADR-002](../docs/decisions/ADR-002-dataverse-comme-source-de-donnees.md)).
- **Application canvas Power Apps** (`CongesAbidi`), cinq écrans
  ([`powerapps/`](../powerapps/README.md)) : accueil (solde et demandes en
  cours), nouvelle demande (calcul en direct), mes demandes (historique et
  annulation), validation (file par niveau), soldes (vue et ajustement RH).
- **Quatre flux Power Automate** ([`powerautomate/`](../powerautomate/README.md)) :
  `FLX-01` soumission événementielle, `FLX-02` circuit de validation,
  `FLX-03` relance planifiée avec escalade, `FLX-04` synchronisation
  quotidienne des soldes.
- **Extension AL Business Central** (`/al`) : les mêmes règles réimplémentées
  en mode cible (tables, pages, codeunit, état, page d'API OData), avec
  `FLX-04` comme pont de synchronisation. Voir §7.

## 6. Réalisation

La construction suit [`docs/09-guide-de-construction.md`](../docs/09-guide-de-construction.md)
(portes A à F) : tables et jeu de données, application écran par écran, puis
les flux dans l'ordre du chemin critique. `[RECETTE]` Environnement de
construction : tenant Power Platform (essai), contexte de licence et dates
d'expiration effectives.

### 6.1 Le mode démonstration

`[RECETTE]` Les comptes du jeu de données sont fictifs (`@demo.local`) et ne
peuvent pas ouvrir de session. L'application comporte donc un sélecteur
**MODE DÉMONSTRATION** étiqueté qui remplace l'identité présentée
(`varEmailActif`). Deux propriétés garantissent que ce n'est pas un
affaiblissement du système : les contrôles de rôle restent calculés à partir
de l'identité simulée exactement comme d'une identité réelle, et les flux
reçoivent la même valeur et vérifient l'autorité côté serveur (`FLX-02`
compare l'appelant à `ValideurN1` ou au rôle RH dans `Utilisateur`). Sans ce
mode, un seul compte réel existerait et les vues Manager/RH seraient
indémontrables.

## 7. Mode cible Business Central

L'énoncé impose un dossier `/nav` ; Dynamics NAV n'étant plus accessible
(produit remplacé par Business Central, aucun environnement provisionnable
depuis le tenant — voir
[`ADR-001`](../docs/decisions/ADR-001-remplacement-de-nav.md)), les objets
métier sont écrits en **AL** dans [`/al`](../al/README.md) : 6 tables, table
étendue `Employee`, 4 enums, 3 pages (dont la page d'API
`/api/erpigl5/conges/v1.0/droits`), 1 codeunit portant RG-01 à RG-07, 1 état
et 3 jeux d'autorisations.

`[RECETTE]` L'extension n'a **pas été compilée** : aucun environnement
Business Central n'était accessible. Elle est présentée comme le mode cible
(blocage documenté, pas un oubli) ; la bascule depuis le mode opérationnel
tient en une action de `FLX-04` (lire l'API au lieu de Dataverse).

## 8. Recette

Le plan complet (31 scénarios) est dans
[`docs/06-plan-de-recette.md`](../docs/06-plan-de-recette.md).

`[RECETTE]` Résultats d'exécution — à remplir après passage réel, scénario
par scénario (ne pas cocher ce qui n'a pas tourné) :

| Groupe | Scénarios | Résultat |
|---|---|---|
| Parcours nominal | T-01 à T-04 | [À exécuter] |
| Contrôles RG-02, RG-03, RG-05, RG-07, RG-01 | T-05 à T-15 | [À exécuter] |
| Suppléance RG-04 | T-16 à T-18 | [À exécuter] |
| Transitions RG-06 | T-19 à T-22 | [À exécuter] |
| Automatisation (`FLX-03`, `FLX-04`, erreurs) | T-23 à T-27 | [À exécuter] |
| Sécurité / cloisonnement | T-28 à T-31 | [Non exécuté — voir §9] |

`[RECETTE]` Écarts constatés pendant la construction (à compléter au fil de
l'eau ; exemples honnêtes : noms de colonnes relevés dans Studio, comportements
de connecteur découverts à l'exécution).

## 9. Limites connues

À énoncer soi-même en soutenance :

1. **Cloisonnement fin par rôles de sécurité Dataverse (T-28 à T-31)** :
   non configuré. Il exige des comptes réels ; de plus, le niveau
   « propriétaire » ne peut pas filtrer sur un demandeur stocké en texte.
   Le filtrage applicatif et la vérification côté flux couvrent le besoin
   en démonstration ([`docs/09`](../docs/09-guide-de-construction.md) §F.5).
2. **Extension AL non compilée** (§7) : faute d'environnement BC.
3. **Notifications par courriel** : les comptes `@demo.local` n'ont pas de
   boîte ; les relances sont tracées dans `HistoriqueValidation` et le compte
   rendu du flux. Une action à réactiver quand des boîtes existent.
4. **Types de congé maladie** : le justificatif est exigé (RG-07) mais son
   contrôle de contenu (validité du document) reste humain.

## 10. Conclusion

`[RECETTE]` À conclure après la démonstration : processus complet,
décisions tracées, soldes cohérents par construction plutôt que par
correction — et les limites ci-dessus assumées comme des choix documentés
(ADR-001 à 003) plutôt que des oublis.

## Annexes

- Documentation fonctionnelle et technique : [`docs/`](../docs)
- Spécifications d'écrans : [`powerapps/screens/`](../powerapps/screens)
- Spécifications de flux : [`powerautomate/specs/`](../powerautomate/specs)
- Extension AL : [`/al`](../al/README.md)
- Ressources externes citées : voir §8 du [`README.md`](../README.md) racine.
- Suivi : issues GitHub et tableau Kanban du dépôt (milestones M1 à M5).
