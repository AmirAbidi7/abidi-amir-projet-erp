permissionset 50102 "Congés - Validation"
{
    Access = Internal;
    Assignable = true;
    Caption = 'Congés - Validation';

    Permissions =
        tabledata "Droit à congé" = RIMD,
        tabledata "Demande de congé" = RIMD,
        tabledata "Historique validation" = RI,
        tabledata "Jour férié" = RIMD,
        tabledata "Paramètre congé" = RIMD,
        tabledata "Utilisateur congé" = RIMD,
        tabledata Employee = RIMD,
        table "Droit à congé" = X,
        table "Demande de congé" = X,
        table "Historique validation" = X,
        table "Jour férié" = X,
        table "Paramètre congé" = X,
        table "Utilisateur congé" = X,
        codeunit "Gestion congés" = X,
        page "Soldes de congés" = X,
        page "Demandes de congé" = X,
        page "Droits congés API" = X,
        report "Absences par service et par mois" = X;
}
