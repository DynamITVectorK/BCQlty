page 90101 "BQL Legacy Migr. Staging"
{
    ApplicationArea = All;
    Caption = 'Legacy Migration Staging';
    PageType = Worksheet;
    SourceTable = "BQL Legacy Migr. Staging";
    UsageCategory = Administration;

    layout
    {
        area(content)
        {
            repeater(General)
            {
                field("Batch No."; Rec."Batch No.") { ApplicationArea = All; }
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field("Source Table ID"; Rec."Source Table ID") { ApplicationArea = All; }
                field("Source Table Name"; Rec."Source Table Name") { ApplicationArea = All; }
                field("Source Primary Key"; Rec."Source Primary Key") { ApplicationArea = All; }
                field("Target Table ID"; Rec."Target Table ID") { ApplicationArea = All; }
                field("Target Table Name"; Rec."Target Table Name") { ApplicationArea = All; }
                field(Status; Rec.Status) { ApplicationArea = All; }
                field("Payload Preview"; Rec."Payload Preview") { ApplicationArea = All; }
                field("Review Notes"; Rec."Review Notes") { ApplicationArea = All; }
                field("Error Message"; Rec."Error Message") { ApplicationArea = All; }
                field("Imported At"; Rec."Imported At") { ApplicationArea = All; }
                field("Imported By"; Rec."Imported By") { ApplicationArea = All; }
                field("Promoted At"; Rec."Promoted At") { ApplicationArea = All; }
                field("Promoted By"; Rec."Promoted By") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(processing)
        {
            action(Accept)
            {
                ApplicationArea = All;
                Caption = 'Accept';
                Image = Approve;

                trigger OnAction()
                var
                    MigrationMgt: Codeunit "BQL Legacy Migration Mgt.";
                begin
                    MigrationMgt.AcceptEntry(Rec, Rec."Review Notes");
                    CurrPage.Update(false);
                end;
            }
            action(Reject)
            {
                ApplicationArea = All;
                Caption = 'Reject';
                Image = Reject;

                trigger OnAction()
                var
                    MigrationMgt: Codeunit "BQL Legacy Migration Mgt.";
                begin
                    MigrationMgt.RejectEntry(Rec, Rec."Review Notes");
                    CurrPage.Update(false);
                end;
            }
        }
    }
}
