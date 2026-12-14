enum 50101 "Statut Demande"
{
    Caption = 'Statut de la demande';
    Extensible = true;

    value(0; Brouillon)
    {
        Caption = 'Brouillon';
    }
    value(1; Soumise)
    {
        Caption = 'Soumise';
    }
    value(2; ValideeN1)
    {
        Caption = 'Validée N1';
    }
    value(3; ValideeRH)
    {
        Caption = 'Validée RH';
    }
    value(4; Refusee)
    {
        Caption = 'Refusée';
    }
    value(5; Annulee)
    {
        Caption = 'Annulée';
    }
}
