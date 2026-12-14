# ADR-001 — Remplacement de Dynamics NAV par une architecture Dynamics 365 + Dataverse

- **Statut :** accepté
- **Date :** 2026-12-14
- **Décideur :** Amir Abidi
- **Contexte du cours :** module ERP, projet individuel

## Contexte

La partie A du cahier des charges impose « Dynamics NAV » : paramétrage,
au moins trois objets personnalisés, gestion des rôles, exposition via Web
Services et un état.

Trois contraintes rendent cette exigence inapplicable telle quelle :

1. **Disponibilité.** Dynamics NAV n'est plus vendu pour de nouveaux
   déploiements et n'a plus de version depuis NAV 2018 (décembre 2017). Le
   support standard est clos depuis le 10 janvier 2023 ; le support étendu
   s'arrête le 11 janvier 2028.
2. **Plateforme.** Tous les composants de NAV (client Windows, environnement de
   développement C/SIDE, NAV Server, composants SQL Server) sont documentés par
   Microsoft comme fonctionnant uniquement sous Windows. L'environnement de
   travail du projet est Linux.
3. **Accès à Business Central.** Business Central est le successeur de NAV, mais
   l'essai self-service est refusé sur le tenant utilisé : *« Dynamics 365
   Business Central is not available in this market »*. Le pays d'enregistrement
   du tenant relève d'une localisation partenaire, pour laquelle Microsoft ne
   propose pas d'essai self-service — un partenaire CSP doit provisionner
   l'environnement. Aucun partenaire n'est rattaché au compte étudiant.

Le professeur responsable du module a par ailleurs indiqué en cours que NAV
n'était « pas réellement nécessaire » et que l'attendu portait sur
**Dynamics 365 + Dataverse**.

## Décision

Le projet est réalisé sur une architecture **Dynamics 365 Sales + Dataverse +
Power Platform**, et les objets métier demandés à la partie A sont écrits en
**AL Language** (Business Central), dans le dossier `/al`, prêts à être publiés
dès qu'un environnement Business Central est disponible.

## Justification

- **Couverture fonctionnelle.** L'application est réellement exécutable : les
  tables, l'application canvas, les flux et la sécurité sont déployés sur un
  environnement Dynamics 365 actif. Un projet NAV « sur étagère » n'aurait
  produit aucun artefact démontrable.
- **Couverture de la partie A.** Les objets AL (table, page, codeunit, état,
  page d'API, jeux d'autorisations) reprennent exactement les mêmes règles
  métier que l'implémentation Dataverse. Le code est compilable et publiable
  sans réécriture si un environnement Business Central est fourni.
- **Fidélité à l'esprit de l'énoncé.** L'énoncé demande un processus de gestion
  complet, au moins deux rôles et une logique de validation — pas un produit
  précis.
- **Intégration.** Une API OData exposée par Business Central se consomme
  nativement depuis Power Automate, ce qui satisfait l'exigence « exposition de
  données via Web Services » dans le mode cible.

## Alternatives examinées

| Alternative | Motif du rejet |
|---|---|
| NAV 2018 sur machine virtuelle Windows | Produit en fin de vie ; aucun point d'accès public, donc aucun flux cloud ne peut l'atteindre sans passerelle locale ; introduction de Windows dans la chaîne de travail. |
| Essai Business Central en ligne | Bloqué par la règle de localisation partenaire du tenant. |
| Business Central dans un conteneur Docker | Techniquement viable et sans licence (`There is no license check in a Docker Sandbox`), mais nécessite un hôte Windows. Conservé comme **plan de repli** si la partie A est exigée littéralement. |
| SharePoint Lists | Autorisé par l'énoncé comme source complémentaire, mais n'apporte pas la sécurité au niveau ligne ni les relations attendues sur un sujet ERP. |

## Conséquences

- Le dossier `/nav` subsiste, avec un renvoi vers cet ADR.
- Les règles métier sont implémentées deux fois : en Power Fx / Power Automate
  (mode opérationnel) et en AL (mode cible). Les deux implémentations doivent
  rester cohérentes ; elles sont décrites dans `docs/05-regles-de-gestion.md`.
- La validation de la partie A par l'enseignant reste une action ouverte
  (voir issue correspondante).
