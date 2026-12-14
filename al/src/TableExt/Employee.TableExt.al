tableextension 50100 "Employee Congés" extends Employee
{
    fields
    {
        field(50100; "Service congés"; Code[20])
        {
            Caption = 'Service';
            DataClassification = CustomerContent;
        }
        field(50101; "Manager No."; Code[20])
        {
            Caption = 'Responsable (N+1)';
            TableRelation = Employee."No.";
            DataClassification = EndUserIdentifiableInformation;
        }
        field(50102; "Suppléant No."; Code[20])
        {
            Caption = 'Suppléant';
            TableRelation = Employee."No.";
            DataClassification = EndUserIdentifiableInformation;
        }
        field(50103; "Congés actif"; Boolean)
        {
            Caption = 'Actif';
            InitValue = true;
        }
    }
}
