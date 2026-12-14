permissionset 50101 "Congés - Saisie"
{
    Access = Internal;
    Assignable = true;
    Caption = 'Congés - Saisie';

    Permissions =
        tabledata "Droit à congé" = R,
        tabledata "Demande de congé" = RIMD,
        tabledata "Historique validation" = RI,
        tabledata "Jour férié" = R,
        tabledata "Paramètre congé" = R,
        tabledata "Utilisateur congé" = R,
        tabledata Employee = R,
        table "Demande de congé" = X,
        table "Droit à congé" = X,
        table "Historique validation" = X,
        table "Utilisateur congé" = X,
        codeunit "Gestion congés" = X,
        page "Demandes de congé" = X;
}
