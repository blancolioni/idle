with Rose.Command_Line.Launch;
with Rose.Core.Echo;
with Rose.Core.Echo_Metadata;
with Rose.Interfaces.Objects;
pragma Unreferenced (Rose.Core.Echo_Metadata);

procedure Rose.Core.Echo_Main is
   Call : Rose.Command_Line.Launch.Launch_Call;
begin
   begin
      Rose.Command_Line.Launch.Declare_Cap (Call, "Standard_Output", 0);
      Rose.Command_Line.Launch.Declare_Boolean (Call, "New_Line", 0, True);
      Rose.Command_Line.Launch.Declare_List (Call, "Arguments", 1, 1);
      Rose.Command_Line.Launch.Receive (Call);
      Rose.Command_Line.Launch.Use_Role (Call, "Standard_Output", 0);
      Rose.Command_Line.Launch.Set_Command_Line
        ("Rose.Core.Echo",
         Rose.Command_Line.Launch.String_List_Argument (Call, 1, 1));
      Rose.Core.Echo
        (New_Line => Rose.Command_Line.Launch.Boolean_Argument (Call, 0),
         Arguments =>
           Rose.Command_Line.Launch.String_List_Argument (Call, 1, 1));
      Rose.Command_Line.Launch.Complete (Call);
   exception
      when Rose.Interfaces.Objects.Interrupted =>
         Rose.Command_Line.Launch.Fail (Call, "interrupted");
   end;
end Rose.Core.Echo_Main;
