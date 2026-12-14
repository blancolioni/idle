with Rose.Command_Line.Launch;
with Rose.Core.Show;
with Rose.Core.Show_Metadata;
with Rose.Interfaces.File.Client;
with Rose.Interfaces.Objects;
with Rose.Interfaces.Stream_Reader.Client;
with Rose.Interfaces.Stream_Writer.Client;
with Rose.System_Calls;
pragma Unreferenced (Rose.Core.Show_Metadata);

procedure Rose.Core.Show_Main is
   Call    : Rose.Command_Line.Launch.Launch_Call;
   Logging : Rose.Interfaces.Stream_Writer.Client.Stream_Writer_Client;
   Source  : Rose.Interfaces.File.Client.File_Client;
   Count   : Natural;
   Input   : Rose.Interfaces.Stream_Reader.Client.Stream_Reader_Client;
   Before  : Rose.Interfaces.Stream_Reader.Client.Stream_Reader_Client;
begin
   begin
      Rose.Command_Line.Launch.Declare_Cap (Call, "Standard_Output", 0);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Logging", 1);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Delete_Cap", 2);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Source", 3, True);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Input", 4);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Before", 5, True);
      Rose.Command_Line.Launch.Receive (Call);
      Rose.Command_Line.Launch.Use_Role (Call, "Standard_Output", 0);
      Rose.Command_Line.Launch.Use_Role (Call, "Logging", 1);
      Rose.Interfaces.Stream_Writer.Client.Open
        (Logging,
         Rose.Command_Line.Launch.Cap_Argument (Call, 1));
      Rose.Command_Line.Launch.Use_Role (Call, "Delete_Cap", 2);
      Rose.Interfaces.File.Client.Open
        (Source,
         Rose.Command_Line.Launch.Cap_Argument (Call, 3));
      Rose.Interfaces.Stream_Reader.Client.Open_Cap_Set
        (Input,
         Rose.Command_Line.Launch.Cap_Argument (Call, 4));
      Rose.Interfaces.Stream_Reader.Client.Open_Cap_Set
        (Before,
         Rose.Command_Line.Launch.Cap_Argument (Call, 5));
      Rose.System_Calls.Use_Capabilities
        (Delete_Cap => Rose.Command_Line.Launch.Cap_Argument (Call, 2));
      Rose.Command_Line.Launch.Set_Command_Line ("Rose.Core.Show");
      Rose.Core.Show
        (Logging => Logging,
         Source => Source,
         Count => Count,
         Input => Input,
         Before => Before);
      Rose.Command_Line.Launch.Natural_Result (Call, 1, Count);
      Rose.Command_Line.Launch.Complete (Call);
   exception
      when Rose.Interfaces.Objects.Interrupted =>
         Rose.Command_Line.Launch.Fail (Call, "interrupted");
   end;
end Rose.Core.Show_Main;
