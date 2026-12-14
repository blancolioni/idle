with Rose.Command_Line.Launch;
with Rose.Core.Head;
with Rose.Core.Head_Metadata;
with Rose.Interfaces.Objects;
pragma Unreferenced (Rose.Core.Head_Metadata);

procedure Rose.Core.Head_Main is
   Call : Rose.Command_Line.Launch.Launch_Call;
begin
   begin
      Rose.Command_Line.Launch.Declare_Cap (Call, "Standard_Input", 0);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Standard_Output", 1);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Standard_Error", 2);
      Rose.Command_Line.Launch.Declare_Natural (Call, "Lines", 0, 10);
      Rose.Command_Line.Launch.Declare_Natural (Call, "Skip", 1, 0);
      Rose.Command_Line.Launch.Declare_Boolean (Call, "Quiet", 2, False);
      Rose.Command_Line.Launch.Declare_String
        (Call,
         "Header",
         1,
         "==> ""input"" <==");
      Rose.Command_Line.Launch.Declare_String (Call, "Prefix", 2);
      Rose.Command_Line.Launch.Declare_String (Call, "Suffix", 3, "");
      Rose.Command_Line.Launch.Declare_List (Call, "Names", 4, 3);
      Rose.Command_Line.Launch.Receive (Call);
      Rose.Command_Line.Launch.Use_Role (Call, "Standard_Input", 0);
      Rose.Command_Line.Launch.Use_Role (Call, "Standard_Output", 1);
      Rose.Command_Line.Launch.Use_Role (Call, "Standard_Error", 2);
      Rose.Command_Line.Launch.Set_Command_Line
        ("Rose.Core.Head",
         Rose.Command_Line.Launch.String_List_Argument (Call, 4, 3));
      Rose.Core.Head
        (Lines =>
           Positive (Rose.Command_Line.Launch.Natural_Argument (Call, 0)),
         Skip => Rose.Command_Line.Launch.Natural_Argument (Call, 1),
         Quiet => Rose.Command_Line.Launch.Boolean_Argument (Call, 2),
         Header => Rose.Command_Line.Launch.String_Argument (Call, 1),
         Prefix => Rose.Command_Line.Launch.String_Argument (Call, 2),
         Suffix => Rose.Command_Line.Launch.String_Argument (Call, 3),
         Names => Rose.Command_Line.Launch.String_List_Argument (Call, 4, 3));
      Rose.Command_Line.Launch.Complete (Call);
   exception
      when Rose.Interfaces.Objects.Interrupted =>
         Rose.Command_Line.Launch.Fail (Call, "interrupted");
   end;
end Rose.Core.Head_Main;
