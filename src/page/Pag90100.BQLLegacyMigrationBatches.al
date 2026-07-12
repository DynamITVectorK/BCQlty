page 90100 "BQL Legacy Migr. Batches"
{
    ApplicationArea = All;
    Caption = 'Legacy Migration Batches';
    PageType = List;
    SourceTable = "BQL Legacy Migr. Batch";
    UsageCategory = Administration;

    layout
    {
        area(content)
        {
            repeater(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field("Source System"; Rec."Source System") { ApplicationArea = All; }
                field("Source Company"; Rec."Source Company") { ApplicationArea = All; }
                field(Status; Rec.Status) { ApplicationArea = All; }
                field("Imported Records"; Rec."Imported Records") { ApplicationArea = All; }
                field("Accepted Records"; Rec."Accepted Records") { ApplicationArea = All; }
                field("Rejected Records"; Rec."Rejected Records") { ApplicationArea = All; }
                field("Created At"; Rec."Created At") { ApplicationArea = All; }
                field("Created By"; Rec."Created By") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(processing)
        {
            action(OpenStaging)
            {
                ApplicationArea = All;
                Caption = 'Open Staging';
                Image = Entries;

                trigger OnAction()
                var
                    Staging: Record "BQL Legacy Migr. Staging";
                begin
                    Staging.SetRange("Batch No.", Rec."No.");
                    Page.Run(Page::"BQL Legacy Migr. Staging", Staging);
                end;
            }
            action(PromoteAccepted)
            {
                ApplicationArea = All;
                Caption = 'Promote Accepted';
                Image = PostBatch;

                trigger OnAction()
                var
                    MigrationMgt: Codeunit "BQL Legacy Migration Mgt.";
                begin
                    MigrationMgt.PromoteAccepted(Rec."No.");
                    CurrPage.Update(false);
                end;
            }
        }
    }
}
