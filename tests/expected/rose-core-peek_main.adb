with Rose.Command_Line.Launch;
with Rose.Core.Peek;
with Rose.Core.Peek_Metadata;
with Rose.Interfaces.Stream_Writer.Client;
pragma Unreferenced (Rose.Core.Peek_Metadata);

procedure Rose.Core.Peek_Main is
   Call     : Rose.Command_Line.Launch.Launch_Call;
   Time_Log : Rose.Interfaces.Stream_Writer.Client.Stream_Writer_Client;
begin
   Rose.Command_Line.Launch.Declare_Cap (Call, "Standard_Error", 0);
   Rose.Command_Line.Launch.Declare_Cap (Call, "Time_Log", 1);
   Rose.Command_Line.Launch.Receive (Call);
   Rose.Command_Line.Launch.Use_Role (Call, "Standard_Error", 0);
   Rose.Command_Line.Launch.Use_Role (Call, "Time_Log", 1);
   Rose.Interfaces.Stream_Writer.Client.Open
     (Time_Log,
      Rose.Command_Line.Launch.Cap_Argument (Call, 1));
   Rose.Command_Line.Launch.Set_Command_Line ("Rose.Core.Peek");
   Rose.Core.Peek (Time_Log => Time_Log);
   Rose.Command_Line.Launch.Complete (Call);
end Rose.Core.Peek_Main;
