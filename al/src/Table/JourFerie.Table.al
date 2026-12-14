table 50102 "Jour férié"
{
    Caption = 'Jour férié';
    DataClassification = CustomerContent;

    fields
    {
        field(1; Jour; Date)
        {
            Caption = 'Date';
        }
        field(2; Libellé; Text[50])
        {
            Caption = 'Libellé';
        }
    }

    keys
    {
        key(PK; Jour)
        {
            Clustered = true;
        }
    }
}
