enum 50102 "Rôle congé"
{
    Caption = 'Rôle applicatif';
    Extensible = true;

    value(0; Employe)
    {
        Caption = 'Employé';
    }
    value(1; Manager)
    {
        Caption = 'Manager';
    }
    value(2; RH)
    {
        Caption = 'Ressources humaines';
    }
}
