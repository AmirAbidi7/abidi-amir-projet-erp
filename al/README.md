# /al — Extension AL (Business Central)

Le cahier des charges demande — partie A — au moins trois objets personnalisés,
la gestion des rôles, une exposition via Web Services et un état.

Ce dossier contient ces objets, écrits en **AL Language** pour Business Central,
successeur officiel de Dynamics NAV. Le code reprend à l'identique les règles
métier implémentées côté Power Platform, ce qui permet aux deux modes de
cohabiter.

## Objets

| Type | Nom | Rôle |
|---|---|---|
| Table | `"Droit à congé"` | Soldes par employé et par exercice, avec calcul du disponible |
| Table | `"Demande de congé"` | Cycle de vie de la demande |
| TableExtension | `"Employee"` | Ajout du service et du manager |
| Page | `"Soldes de congés"` | Consultation et ajustement des soldes |
| Page | `"Demandes de congé"` | Liste et fiche |
| Page | `"API Demandes de congé"` | Page d'API OData (`/api/...`) |
| Codeunit | `"Gestion congés"` | RG-01 à RG-07 : calcul, contrôles, validation |
| Report | `"Absences par service et par mois"` | État métier (mise en page Word) |
| PermissionSet | `"Congés - Lecture"`, `"Congés - Saisie"`, `"Congés - Validation"` | Rôles |

## Prérequis

- Un environnement Business Central (sandbox ou conteneur Docker).
- VS Code avec l'extension **AL Language**.
- `app.json` renseigné avec les identifiants de l'application.

## Compilation

```bash
# Depuis ce dossier
altool build
```

Le projet ne dépend d'aucun composant propriétaire et se compile sans modification
sur Linux comme sur Windows (à partir de la runtime 18.0, les chemins de mise en
page acceptent `/`).

## Statut

Le code est écrit et versionné ; il n'est pas encore publié, faute
d'environnement Business Central accessible depuis le tenant utilisé (voir
[ADR-001](../docs/decisions/ADR-001-remplacement-de-nav.md)).
