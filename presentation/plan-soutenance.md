# Plan de soutenance — Gestion des congés et absences

Support de présentation : produire les diapositives depuis ce plan (PowerPoint,
Canva, ou diapositives Markdown exportées). Durée cible : **8 minutes** de
démonstration + questions. Le script chronométré est dans
[`docs/09-guide-de-construction.md`](../docs/09-guide-de-construction.md)
§« Script de démonstration ».

## Diapositives

| # | Diapositive | Contenu |
|---|---|---|
| 1 | Titre | Gestion des congés et absences — Amir Abidi, projet individuel ERP |
| 2 | Le problème | Demandes par courriel, soldes reconstitués à la main, aucun contrôle de couverture → capture/exemple avant-après |
| 3 | Ce que livre le projet | Processus complet (6 états), 3 rôles, 7 règles de validation — la grille de l'énoncé cochée une à une |
| 4 | Architecture | Schéma du `README.md` §2 : Power Apps → flux → Dataverse ; AL en mode cible |
| 5 | Modèle de données | Les 7 tables ; insister sur `JoursEnAttente` (colonne dérivée) et le journal en ajout seul |
| 6 | Les 7 règles | Tableau RG-01…RG-07 ; surligner RG-05 (couverture) et RG-04 (suppléance) |
| 7 | **Démo — dépôt** | Jean dépose 21→25 déc. : « 4 jours, Noël exclu » |
| 8 | **Démo — refus** | Leila (RG-02, 2 jours restants) puis Fatima (RG-05, 33 %) |
| 9 | **Démo — circuit** | Sophie valide (N1), Nadia valide (RH) ; solde 20 → 16, historique complet |
| 10 | **Démo — mode démonstration** | Le sélecteur étiqueté : identité simulée, droits inchangés, vérification côté flux |
| 11 | Automatisation | `FLX-03` (relance 48 h / escalade) et `FLX-04` (réconciliation) ; compte rendu des flux |
| 12 | Mode cible | Extension AL Business Central (ADR-001) : mêmes règles, autre plateforme ; `FLX-04` comme pont |
| 13 | Limites assumées | AL non compilée (pas d'environnement BC), cloisonnement fin différé, courriels sans boîtes |
| 14 | Conclusion | Processus complet et tracé ; perspectives (cloisonnement, boîtes, compilation AL) |

## Ordre de la démonstration (rappel)

1. Accueil en tant que Jean → solde 20.
2. Dépôt 21 → 25 décembre → 4 jours (25 férié), soumission acceptée.
3. Leila, mêmes dates → refus RG-02 avec les deux nombres.
4. Fatima, 21 → 23 décembre → refus RG-05 (2 absents/3, 33 % < 50 %).
5. Sophie valide au niveau 1 ; Nadia valide au niveau 2 → solde 16.
6. Retour Jean : demande validée + historique ; retour sur le mode
   démonstration étiqueté.

## Questions probables du jury

- **« Le mode démonstration, ce n'est pas tricher ? »**
  Non : il change l'identité *présentée*, jamais les droits. Le bandeau est
  permanent, les boutons restent filtrés par rôle, et `FLX-02` revérifie
  l'appelant côté serveur. Sans lui, un seul compte réel empêcherait de
  montrer les vues Manager et RH.
- **« Pourquoi deux calculs des jours (écran et flux) ? »**
  L'écran prévient (aperçu qui guide la saisie), le flux décide (autorité).
  Les deux implémentent RG-01 ; si l'aperçu diverge, le flux a raison et le
  message affiché dit pourquoi.
- **« Et si deux validateurs cliquent en même temps ? »**
  `FLX-02` relit l'état avant d'écrire et refuse la transition illégale
  (RG-06) ; l'écriture du solde est précédée d'un garde-fou de cohérence.
  Scénario T-22.
- **« Pourquoi `JoursEnAttente` plutôt que de le calculer à la lecture ? »**
  Pour que RG-02 soit un test simple et rapide à chaque soumission, et pour
  que `FLX-04` ait quelque chose à réconcilier. C'est une colonne dérivée
  maintenue par les flux, recalculée quotidiennement.
- **« L'extension AL fonctionne ? »**
  Elle est écrite et relue, jamais compilée : aucun environnement Business
  Central n'est provisionnable depuis ce tenant (motif de marché, ADR-001).
  Je la présente comme le mode cible, pas comme du code exécuté.
- **« Sécurité : Jean peut-il voir les demandes des autres ? »**
  L'application filtre sur `Demandeur = varEmailActif`. Le cloisonnement
  fin par rôles Dataverse (T-28 à T-31) est différé et documenté : il exige
  des comptes réels, et le niveau « propriétaire » ne filtre pas un
  demandeur stocké en texte (guide §F.5).
- **« Que se passe-t-il si un flux plante au milieu ? »**
  Chaque refus de règle renvoie un objet métier sans écrire ; les écritures
  sont ordonnées (statut puis solde puis journal) et `FLX-04` répare tout
  écart entre `JoursEnAttente` et les demandes actives (T-26, T-27).
