table 50103 "Paramètre congé"
{
    Caption = 'Paramètre congé';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Primary Key"; Code[10])
        {
            InitValue = 'CONGES';
        }
        field(2; "Couverture min %"; Decimal)
        {
            Caption = 'Couverture minimale du service (%)';
            InitValue = 50;
            MinValue = 0;
            MaxValue = 100;
        }
        field(3; "Délai relance (h)"; Integer)
        {
            Caption = 'Délai avant relance (heures)';
            InitValue = 48;
            MinValue = 1;
        }
        field(4; "Nb relances max"; Integer)
        {
            Caption = 'Nombre de relances avant escalade';
            InitValue = 2;
            MinValue = 0;
        }
        field(5; "Jours acquis défaut"; Decimal)
        {
            Caption = 'Droits annuels par défaut';
            InitValue = 30;
            MinValue = 0;
        }
    }

    keys
    {
        key(PK; "Primary Key")
        {
        }
    }

    /// <summary>
    /// Lit l'unique ligne de paramétrage, la crée au besoin.
    /// Évite l'erreur « la table est vide » au premier lancement.
    /// </summary>
    procedure Charger()
    begin
        Reset();
        if not Get() then begin
            Init();
            Insert();
        end;
    end;
}
