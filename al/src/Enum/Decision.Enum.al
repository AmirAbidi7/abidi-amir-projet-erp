enum 50103 "Décision"
{
    Caption = 'Décision';
    Extensible = true;

    value(0; Validee)
    {
        Caption = 'Validée';
    }
    value(1; Refusee)
    {
        Caption = 'Refusée';
    }
    value(2; Annulee)
    {
        Caption = 'Annulée';
    }
    value(3; Relance)
    {
        Caption = 'Relance';
    }
    value(4; Erreur)
    {
        Caption = 'Erreur';
    }
    value(5; Soumise)
    {
        // Parité avec Dataverse : la soumission est journalisée à l'étape 0
        // (voir FLX-01, étape « Historique »).
        Caption = 'Soumise';
    }
}
