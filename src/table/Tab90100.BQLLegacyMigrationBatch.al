table 90100 "BQL Legacy Migr. Batch"
{
    Caption = 'Legacy Migration Batch';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "No."; Code[20])
        {
            Caption = 'No.';
        }
        field(2; Description; Text[100])
        {
            Caption = 'Description';
        }
        field(3; "Source Company"; Text[100])
        {
            Caption = 'Source Company';
        }
        field(4; "Source System"; Text[100])
        {
            Caption = 'Source System';
        }
        field(5; Status; Option)
        {
            Caption = 'Status';
            OptionCaption = 'Open,Importing,Pending Review,Reviewed,Promoted,Closed';
            OptionMembers = Open,Importing,"Pending Review",Reviewed,Promoted,Closed;
        }
        field(6; "Created At"; DateTime)
        {
            Caption = 'Created At';
            Editable = false;
        }
        field(7; "Created By"; Code[50])
        {
            Caption = 'Created By';
            Editable = false;
        }
        field(8; "Imported Records"; Integer)
        {
            CalcFormula = count("BQL Legacy Migr. Staging" where("Batch No." = field("No.")));
            Caption = 'Imported Records';
            Editable = false;
            FieldClass = FlowField;
        }
        field(9; "Accepted Records"; Integer)
        {
            CalcFormula = count("BQL Legacy Migr. Staging" where("Batch No." = field("No."), Status = const(Accepted)));
            Caption = 'Accepted Records';
            Editable = false;
            FieldClass = FlowField;
        }
        field(10; "Rejected Records"; Integer)
        {
            CalcFormula = count("BQL Legacy Migr. Staging" where("Batch No." = field("No."), Status = const(Rejected)));
            Caption = 'Rejected Records';
            Editable = false;
            FieldClass = FlowField;
        }
    }

    keys
    {
        key(PK; "No.")
        {
            Clustered = true;
        }
    }

    trigger OnInsert()
    begin
        if "Created At" = 0DT then
            "Created At" := CurrentDateTime();

        if "Created By" = '' then
            "Created By" := CopyStr(UserId(), 1, MaxStrLen("Created By"));
    end;
}
