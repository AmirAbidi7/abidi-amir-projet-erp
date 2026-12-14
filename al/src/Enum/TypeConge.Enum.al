enum 50100 "Type Congé"
{
    Caption = 'Type de congé';
    Extensible = true;

    value(0; Annuel)
    {
        Caption = 'Congé annuel';
    }
    value(1; Maladie)
    {
        Caption = 'Maladie';
    }
    value(2; SansSolde)
    {
        Caption = 'Sans solde';
    }
    value(3; Recuperation)
    {
        Caption = 'Récupération';
    }
}
