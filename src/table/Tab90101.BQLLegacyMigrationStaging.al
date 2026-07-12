table 90101 "BQL Legacy Migr. Staging"
{
    Caption = 'Legacy Migration Staging';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Batch No."; Code[20])
        {
            Caption = 'Batch No.';
            TableRelation = "BQL Legacy Migr. Batch"."No.";
        }
        field(2; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
        }
        field(3; "Source Table ID"; Integer)
        {
            Caption = 'Source Table ID';
        }
        field(4; "Source Table Name"; Text[100])
        {
            Caption = 'Source Table Name';
        }
        field(5; "Source Primary Key"; Text[250])
        {
            Caption = 'Source Primary Key';
        }
        field(6; "Target Table ID"; Integer)
        {
            Caption = 'Target Table ID';
        }
        field(7; "Target Table Name"; Text[100])
        {
            Caption = 'Target Table Name';
        }
        field(8; Status; Option)
        {
            Caption = 'Status';
            OptionCaption = 'New,Validated,Accepted,Rejected,Promoted,Error';
            OptionMembers = New,Validated,Accepted,Rejected,Promoted,Error;
        }
        field(9; "Payload JSON"; Blob)
        {
            Caption = 'Payload JSON';
        }
        field(10; "Review Notes"; Text[2048])
        {
            Caption = 'Review Notes';
        }
        field(11; "Error Message"; Text[2048])
        {
            Caption = 'Error Message';
            Editable = false;
        }
        field(12; "Imported At"; DateTime)
        {
            Caption = 'Imported At';
            Editable = false;
        }
        field(13; "Imported By"; Code[50])
        {
            Caption = 'Imported By';
            Editable = false;
        }
        field(14; "Promoted At"; DateTime)
        {
            Caption = 'Promoted At';
            Editable = false;
        }
        field(15; "Promoted By"; Code[50])
        {
            Caption = 'Promoted By';
            Editable = false;
        }
        field(16; "Payload Preview"; Text[250])
        {
            Caption = 'Payload Preview';
            Editable = false;
        }
        field(17; "Payload Transfer Text"; Text[2048])
        {
            Caption = 'Payload Transfer Text';

            trigger OnValidate()
            begin
                SetPayload("Payload Transfer Text");
            end;
        }
    }

    keys
    {
        key(PK; "Batch No.", "Entry No.")
        {
            Clustered = true;
        }
        key(Source; "Source Table ID", "Source Primary Key")
        {
        }
        key(Status; Status)
        {
        }
    }

    trigger OnInsert()
    begin
        if "Entry No." = 0 then
            "Entry No." := GetNextEntryNo();

        if "Imported At" = 0DT then
            "Imported At" := CurrentDateTime();

        if "Imported By" = '' then
            "Imported By" := CopyStr(UserId(), 1, MaxStrLen("Imported By"));
    end;

    local procedure GetNextEntryNo(): Integer
    var
        Staging: Record "BQL Legacy Migr. Staging";
    begin
        Staging.SetRange("Batch No.", "Batch No.");
        if Staging.FindLast() then
            exit(Staging."Entry No." + 1);

        exit(1);
    end;

    procedure SetPayload(Payload: Text)
    var
        OutStream: OutStream;
    begin
        Clear("Payload JSON");
        "Payload JSON".CreateOutStream(OutStream, TextEncoding::UTF8);
        OutStream.WriteText(Payload);
        "Payload Preview" := CopyStr(Payload, 1, MaxStrLen("Payload Preview"));
        "Payload Transfer Text" := CopyStr(Payload, 1, MaxStrLen("Payload Transfer Text"));
    end;

    procedure GetPayload() Payload: Text
    var
        InStream: InStream;
    begin
        CalcFields("Payload JSON");
        if not "Payload JSON".HasValue() then
            exit('');

        "Payload JSON".CreateInStream(InStream, TextEncoding::UTF8);
        InStream.ReadText(Payload);
    end;
}
